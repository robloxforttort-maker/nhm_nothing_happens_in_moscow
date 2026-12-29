class_name TrafficPolice
extends RefCounted

var station: Node
var units: Array[RoadCar] = []
var inspector: PatrolOfficer
var reason := ""
var cooldown := 0.
var elapsed := 0.
var checking := false
var pursuit := false
var last := Vector3.ZERO
var red_entry := false
var random_check := 6.
var prior := Vector3.ZERO
var mobile: RoadCar
var patrol_route := PackedVector3Array()

func setup(dept: Node) -> void:
	station = dept
	var game: Node = dept.game
	var post := Vector3(6.7,0,28)
	ServiceArt.block(dept,post+Vector3.UP*1.3,Vector3(.16,2.6,.16),"616467")
	ServiceArt.block(dept,post+Vector3.UP*2.51,Vector3(1.4,.58,.14),"245791")
	ServiceArt.lettering(dept,"ГАИ",post+Vector3(0,2.51,.09),.009)
	for i: int in 2:
		var start := Vector3(4.31,.425,26) if not i else Vector3(-2,.425,-42)
		var car: RoadCar = game.traffic.add_car({"position":start,"yaw":PI,"paint":0,"parked":i==0},true)
		units.append(car)
		ServiceArt.mark(car,true)
		if i==0:
			var officer := PatrolOfficer.new()
			officer.spawn(dept,car,post+Vector3(-.83,0,.36),true,10)
			dept.officers.append(officer)
		else:
			mobile = car
			patrol_route = StreetTraffic.circuit(Vector3(-50,0,-50),true)
			car.route = patrol_route
			car.index = 5
			car.desired = 8
	game.session.offence.connect(_hit)

func _hit(place: Vector3, kind: String, _who: String) -> void:
	if kind=="Наезд" and station.game.ride.seated: request("Наезд на пешехода",place)

func request(why: String, place: Vector3, force := false) -> bool:
	if inspector or cooldown>0: return false
	for officer: PatrolOfficer in station.officers:
		if not officer.gai or not officer.active(): continue
		if force or (officer.actor.position.distance_to(place)<35 and officer.actor.has_sight(place+Vector3.UP)):
			inspector = officer
			reason = why
			elapsed = 0
			last = place
			officer.unit.audio.effect("whistle",-2)
			station.game.record("ДПС • Остановитесь!  "+why)
			return true
	return false

func tick(dt: float) -> void:
	var game: Node = station.game
	var ride: Ride = game.ride
	var at := ride.car.position
	var speed := ride.car.linear_velocity.length()
	cooldown -= dt
	random_check -= dt
	if inspector and not inspector.active(): finish()
	if pursuit:
		if inspector.sight(game.player.position+Vector3.UP):
			last = game.player.position
			station.observe(last)
		if is_instance_valid(mobile) and not mobile.parked:
			if mobile.car.position.distance_to(last)<8:
				mobile.parked = true
				station.deploy(mobile)
			else:
				mobile.route = PackedVector3Array([Vector3(last.x,.425,last.z)])
				mobile.index = 0
	if not mobile.parked: mobile.tick(dt,game,game.district.signals)
	if not ride.seated:
		if inspector and not pursuit: elapsed += dt
		red_entry = false
		return
	var red: bool = game.district.signals.red(at,-ride.car.basis.z)
	if not inspector:
		if speed>16.67: request("Превышение скорости",at)
		elif red and not red_entry and speed>1: request("Проезд на красный",at)
		elif random_check<=0 and speed>1:
			random_check = 6.
			if randf()<.24: request("Проверка документов",at)
	elif not checking and not pursuit:
		elapsed += dt
		if elapsed>2 and speed>3 and at.distance_to(last)>18: flee()
	red_entry = red
	prior = at

func duty(officer: PatrolOfficer,dt: float) -> bool:
	var game: Node = station.game
	var actor := officer.actor
	if pursuit and officer==inspector: return false
	if officer!=inspector:
		var home := officer.unit.car.position+Vector3(1.53,0,2.36)
		if actor.position.distance_to(home)>1.2:
			WitnessReport.walk(actor,home,1.6,dt)
		else:
			actor.rotation.y = -2.6
			actor.rig.animate(dt,0,false)
		return true
	var at: Vector3 = game.player.position
	actor.rotation.y = atan2(actor.position.x-at.x,actor.position.z-at.z)
	if game.ride.seated and game.ride.car.linear_velocity.length()>1.:
		actor.rig.animate(dt,0,false)
		actor.rig.hands[1].rotation.x = 1.65+.44*sin(elapsed*7)
		actor.rig.elbows[1].rotation.x = 1.
		return true
	if actor.position.distance_to(at)>2.95:
		WitnessReport.walk(actor,at,2.17,dt)
	elif not checking and elapsed>=1.4:
		ask()
	return true

func ask() -> void:
	checking = true
	var game: Node = station.game
	inspector.unit.audio.effect("radio")
	game._show(game.Screen.CHECK,Control.new())
	var menu := Widgets.panel(game.page,"ДПС    /    Ваши документы",545,flee)
	Widgets.label(menu,reason,18,Widgets.ORANGE)
	Widgets.label(menu,"Инспектор ГАИ. Предъявите паспорт, пожалуйста.")
	for action: String in ["Показать паспорт","Спорить","Предложить 300 ₽","Уехать"]:
		Widgets.button(menu,action,answer.bind(action))

func answer(action: String) -> void:
	var game: Node = station.game
	var forged: bool = game.citizen.passport.forged
	if action=="Уехать":
		flee()
		return
	var wanted: bool = station.level>0 or (forged and randf()<.3)
	if action=="Предложить 300 ₽":
		if game.wallet.balance>=300 and randf()<.4:
			game.wallet.spend(300)
			game.play()
			game.record("ДПС • На этот раз свободны")
			finish()
			return
		reason = "Отказ от проверки"
	if wanted:
		if station.level==0:
			station.confirm(station.evidence(game.player.position,"Подложный документ","",true))
		inspector.warning = true
		inspector.seen = true
		inspector.visible_time = 6
		inspector.last = game.player.position
		game.play()
		game.record("ДПС • Вы задержаны!   H — сдаться")
		finish()
		return
	var fine := 0 if reason=="Проверка документов" else 150
	if action=="Спорить": fine = 0 if randf()<.34 else 250
	fine = mini(game.wallet.balance,fine)
	game.wallet.spend(fine)
	game.play()
	var notice := "ГАИ • "+reason+("  /  штраф %d ₽"%fine if fine else "  /  свободны")
	game.citizen.notice(notice)
	game.record(notice)
	finish()

func flee() -> void:
	var game: Node = station.game
	if checking: game.play()
	checking = false
	pursuit = true
	last = game.player.position
	inspector.last = last
	inspector.seen = true
	inspector.warning = true
	inspector.visible_time = 5
	station.confirm(station.evidence(last,"Неостановка по требованию ДПС","",true))
	if not mobile.parked:
		mobile.set_meta("crew",last)
		mobile.set_meta("inspect",false)
		mobile.audio.effect("siren",-10)
		mobile.desired = 18
	game.record("ДПС • Начато преследование")

func finish() -> void:
	checking = false
	pursuit = false
	inspector = null
	cooldown = 25
	if not mobile.parked:
		mobile.route = patrol_route
		mobile.index = 0
		mobile.desired = 8
		for sound: Node in mobile.audio.get_children():
			if sound is AudioStreamPlayer3D and sound.stream==MotorAudio.sounds.siren: sound.stop()
