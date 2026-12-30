class_name Militia
extends Node3D

const LEVELS := ["Закрыто","Районный розыск","Региональный розыск","Федеральный розыск"]
const COLORS := ["белый","бордовый","бежевый","синий","зелёный","коричневый"]
var pursuit := preload("res://scripts/city/pursuit.gd").new()
var game: Node
var gai := TrafficPolice.new()
var reports: Array[WitnessReport] = []
var phones: Array[Vector3] = []
const Carrier := preload("res://scripts/city/carrier.gd")
var trucks: Array[Carrier] = []
var next_id := 100
var truck_delay := 0.
var teams: Array[RoadCar] = []
var officers: Array[PatrolOfficer] = []
var files: Dictionary
var pending: Array
var level := 0
var spotted := false
const RULES := preload("res://resources/response.tres")
var radio_delay := 0.
var radio_point := Vector3.INF
var ping := 0.
var responding := false
var retry := 0.
var patrol_retry := 0.
var shirt := 0
var history: Array
var victims: Array
var last_seen := Vector3.ZERO
var description: Dictionary
var last_crime := -1
var dismissed := false

func build(owner_game: Node) -> void:
	game = owner_game
	gai.setup(self)
	files = game.citizen.record
	level = files.get("level",0)
	latest_load()
	game.session.offence.connect(crime)
	game.session.aim_threat.connect(scatter)
	game.traffic.incident.connect(crime)
	game.session.player_fired.connect(shot)
	for x: int in range(-200,201,100):
		for side: int in [-1,1]:
			for z: int in range(-225,226,50):
				var cell: Vector2i = game.district.paths.nearest(Vector3(x+side*8,0,z))
				var p := Vector3(cell.x,0,cell.y)
				phones.append(p)
				ServiceArt.phone(self,p)

func latest_load() -> void:
	history = files.get("history",[])
	victims = files.get("victims",[])
	description = files.get("description",{})
	last_seen = files.get("last",Vector3.ZERO)
	shirt = files.get("shirt",0)
	pending = files.get("pending",[])
	files.pending = pending

func shout(words: String) -> void:
	if OS.get_name()!="Windows" or DisplayServer.get_name()=="headless": return
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH): return
	var voices := DisplayServer.tts_get_voices_for_language("ru")
	if not voices.is_empty() and not DisplayServer.tts_is_speaking():
		DisplayServer.tts_speak(words,voices[0],int(game.prefs.values.volume),.89,1.09)

func shot() -> void:
	for officer: PatrolOfficer in officers:
		if officer.active() and officer.sight(game.player.position+Vector3.UP):
			officer.immediate = true
		elif officer.active() and officer.actor.position.distance_to(game.player.position)<24:
			officer.last = game.player.position
			officer.search = 0
	if last_crime!=Engine.get_physics_frames():
		crime(game.player.position,"Стрельба","")

func crime(place: Vector3, kind: String, victim: String) -> void:
	last_crime = Engine.get_physics_frames()
	var callers := 0
	var intervening := 0
	for officer: PatrolOfficer in officers:
		if officer.active() and officer.sight(place+Vector3.UP):
			officer.last = place
			if kind=="Драка" and officer.sight(game.player.position+Vector3.UP):
				officer.warning = true
				officer.seen = true
				game.record("Милиция! Прекратите драку!   H — сдаться")
	for actor: StreetActor in get_tree().get_nodes_in_group("street"):
		if actor.armed or actor.rig.fallen or actor.assignment.is_valid() or actor.employee: continue
		var distance := actor.position.distance_to(place)
		var loud := kind in ["Стрельба","Ранение","Ранение сотрудника","Наезд"]
		if distance>=36 or (distance>14 or not loud) and not sees(actor,place): continue
		if victim=="человек %d"%actor.serial: continue
		var roll := randf()
		if kind=="Драка" and intervening<RULES.interveners and distance<7:
			actor.separate = 3.
			intervening += 1
		elif roll>=RULES.panic+RULES.freeze_chance and callers<RULES.caller_limit and call_from(actor,place,kind,victim):
			callers += 1
		else: actor.panic(place,roll>=RULES.panic and roll<RULES.panic+RULES.freeze_chance)

func call_from(best: StreetActor, place: Vector3, kind: String, victim: String) -> bool:
	var nearby := 0
	for active: WitnessReport in reports:
		if active.details.place.distance_to(place)<36: nearby += 1
	if nearby>=RULES.caller_limit: return false
	var booth := Vector3.INF
	var nearest := 38.
	for point: Vector3 in phones:
		if best.position.distance_to(point)>=nearest: continue
		var busy := false
		for active: WitnessReport in reports:
			if active.phone==point: busy = true
		if busy: continue
		nearest = best.position.distance_to(point)
		booth = point
	if not booth.is_finite() or best.assignment.is_valid(): return false
	var report := WitnessReport.new()
	var details := evidence(place,kind,victim,sees(best,game.player.position))
	details.witness = best.serial
	details.booth = booth
	report.begin(best,booth,details)
	reports.append(report)
	return true

func scatter(target: StreetActor) -> void:
	var gun: Weapon = game.player.weapon
	if not gun: return
	shout("У него автомат!" if gun.data.automatic else "У него пистолет!")
	for actor: StreetActor in get_tree().get_nodes_in_group("street"):
		if not actor.armed and not actor.rig.fallen and (actor==target or sees(actor,game.player.position)):
			actor.panic(game.player.position,false)

func sees(actor: StreetActor, place: Vector3) -> bool:
	var d := actor.position.direction_to(place)
	return actor.position.distance_to(place)<34 and (-actor.basis.z.dot(d)>.05 or actor.position.distance_to(place)<5) and actor.has_sight(place+Vector3.UP*1.28)

func evidence(place: Vector3, kind: String, victim: String, visual: bool) -> Dictionary:
	var ride: Ride = game.ride
	var vehicle := visual and (ride.seated or kind=="Угон")
	return {"place":place,"kind":kind,"victim":victim,"face":visual and not ride.seated,
		"shirt":shirt if visual else -1,"plate":(victim if kind=="Угон" else ride.plate) if vehicle else "",
		"paint":ride.paint if vehicle else -1,"serial":game.citizen.passport.serial}

func _physics_process(dt: float) -> void:
	if not game.session.in_play: return
	spotted = false
	pursuit.update(self,dt)
	gai.tick(dt)
	_communications(dt)
	_response(dt)
	for report: WitnessReport in reports.duplicate():
		if report.update(dt):
			pending.append(report.details)
			game.record("Вызов 02 принят. Направлен наряд.")
		if not report.running: reports.erase(report)
	retry -= dt
	if not pending.is_empty() and not responding and retry<=0:
		var place: Vector3 = pending[0].place
		var inspector := available(place)
		if inspector:
			inspector.checking = true
			inspector.last = place
			responding = true
		elif teams.size()<4:
			responding = dispatch(place,true)
		retry = 2
	patrol_retry -= dt
	if level>0 and patrol_retry<=0:
		var moving := 0
		for team: RoadCar in teams:
			if not team.parked and team.car.motor_health>0 and not team.get_meta("inspect",false): moving += 1
		if teams.size()<[0,2,3,4][level] or moving==0:
			dispatch(pursuit.sector(teams.size()),false)
		patrol_retry = 1
	for car: RoadCar in teams.duplicate():
		var searching: bool = level>0 and car.has_meta("crew") and not car.get_meta("inspect",false)
		if searching and not car.parked:
			pursuit.steer(car,teams.find(car),game)
			var near := car.car.position.distance_to(pursuit.focus)<12
			if near and (not game.ride.seated or game.ride.car.linear_velocity.length()<1.) and teams.find(car)%2==0:
				car.parked = true
		else: car.ramming = false
		car.tick(dt,game,game.district.signals)
		if car.has_meta("crew") and (car.parked or car.stuck>5 or car.damage.state>=VehicleDamage.Stage.BURNING):
			deploy(car)
		var dispensable := car.car.position.distance_to(pursuit.focus)>72 or (teams.size()>=4 and car.car.position.distance_to(game.player.position)>90)
		if level and (car.parked or car.car.motor_health<=0) and dispensable and retire(car):
			teams.erase(car)
			car.queue_free()
	if responding:
		var assigned := false
		for officer: PatrolOfficer in officers:
			if officer.active() and officer.checking: assigned = true
		for car: RoadCar in teams:
			if car.get_meta("inspect",false): assigned = true
		responding = assigned

func retire(unit: Node3D) -> bool:
	if not game.traffic.hidden(unit.car.position): return false
	for agent: PatrolOfficer in officers:
		if agent.unit!=unit or not is_instance_valid(agent.actor): continue
		if agent.checking or agent.seen or agent.actor.carried or not game.traffic.hidden(agent.actor.position): return false
	for agent: PatrolOfficer in officers.duplicate():
		if agent.unit==unit:
			if is_instance_valid(agent.actor): agent.actor.queue_free()
			officers.erase(agent)
	return true

func available(place: Vector3) -> PatrolOfficer:
	for officer: PatrolOfficer in officers:
		if officer.active() and not officer.gai and (not officer.seen or teams.size()>=4) and (officer.actor.position.distance_to(place)<45 or teams.size()>=4):
			return officer
	return null

func dispatch(place: Vector3, inspect_scene: bool) -> bool:
	if teams.size()>=mini(4,RULES.car_limit-gai.units.size()): return false
	var cross := RoadSignals.crossing(place)
	var axis := Vector3.FORWARD if absf(place.x-cross.x)<absf(place.z-cross.z) else Vector3.RIGHT
	for distance: float in [49.,68.,93.,122.]:
		for sign_value: int in [1,-1]:
			var d := axis*sign_value
			var stop := place+Vector3.UP*.425
			if d.x==0: stop.x = cross.x
			else: stop.z = cross.z
			stop.y = .425
			stop += d.cross(Vector3.UP)*2.-d*(5.+teams.size()*5)
			var start := stop-d*distance
			if maxf(absf(start.x),absf(start.z))>244 or not game.traffic.hidden(start): continue
			if not game.ride._clear_space(start,Vector3(4,.65,4),0): continue
			var vehicle: RoadCar = game.traffic.add_car({"position":start,"yaw":atan2(-d.x,-d.z),"paint":0},true)
			vehicle.delivery = true
			vehicle.desired = 15
			vehicle.route = PackedVector3Array([stop])
			vehicle.set_meta("crew",place)
			vehicle.set_meta("inspect",inspect_scene)
			teams.append(vehicle)
			ServiceArt.mark(vehicle,false)
			return true
	return false

func deploy(unit: RoadCar, traffic_stop := false) -> void:
	var where: Vector3 = unit.get_meta("crew")
	var investigate: bool = unit.get_meta("inspect")
	unit.remove_meta("crew")
	unit.remove_meta("inspect")
	unit.parked = true
	for sound: Node in unit.audio.get_children():
		if sound is AudioStreamPlayer3D and sound.stream==MotorAudio.sounds.siren: sound.stop()
	if unit.driver: unit.driver.visible = false
	unit.damage.occupant.collision_layer = 0
	if unit.damage.state>=VehicleDamage.Stage.BURNING: return
	unit.audio.effect("door")
	# Резервируем места в общем лимите под ожидаемые отделения.
	var reserved := mini(truck_limit(),RULES.landing_teams)*RULES.capacity
	for truck: Carrier in trucks: reserved -= truck.crew
	for i: int in 2:
		if headcount()+maxi(0,reserved)>=RULES.officer_limit: break
		var agent := PatrolOfficer.new()
		agent.spawn(self,unit,unit.car.position+unit.car.basis.x*(1.54 if i else -1.54),traffic_stop,serial_next())
		agent.last = where
		if traffic_stop: agent.actor.rotation.y = unit.car.rotation.y
		agent.checking = investigate and i==0 and unit.seat_health.health>0
		if i==0 and unit.seat_health.health<=0:
			agent.actor.queue_free()
			continue
		officers.append(agent)
		preload("res://scripts/vehicle/boarding.gd").leave(agent.actor,unit.art,1 if i else -1)

func inspect(officer: PatrolOfficer, dt: float) -> void:
	if pending.is_empty():
		officer.checking = false
		return
	var detail: Dictionary = pending[0]
	var actor := officer.actor
	var target: Vector3 = detail.place
	if officer.question>=2:
		target = detail.get("booth",target)
		for person: StreetActor in get_tree().get_nodes_in_group("street"):
			if person.serial==detail.get("witness",-1) and not person.rig.fallen:
				target = person.position
				break
	if actor.position.distance_to(target)>3.8:
		WitnessReport.walk(actor,target,2.75,dt)
		return
	actor.rig.animate(dt,0,false)
	if officer.question==0: game.record("Милиция осматривает место происшествия")
	if officer.question<2 and officer.question+dt>=2: game.record("Милиция собирает показания")
	officer.question += dt
	if officer.question>=4.5:
		confirm(pending.pop_front())
		officer.checking = false
		officer.question = 0
		responding = false

func confirm(detail: Dictionary) -> void:
	if level==0 and not history.is_empty() and description.get("serial","")!=detail.serial and not detail.face:
		victims.clear()
		history.clear()
	if detail.kind!="Угон" and not detail.victim.is_empty() and not victims.has(detail.victim): victims.append(detail.victim)
	level = maxi(level,3 if victims.size()>=4 else (2 if victims.size()>=2 else 1))
	last_seen = detail.place
	if detail.shirt>=0 or description.is_empty(): description = detail
	history.push_front(detail.kind)
	history.resize(mini(20,history.size()))
	update_file()
	game.citizen.notice("ОВД • "+files.summary)
	if game.addresses: game.addresses.refresh()
	game.record(LEVELS[level]+"   /   ГосПортал [G]")

func update_file() -> void:
	var marks := "Лицо не установлено"
	if description.get("face",false): marks = "Лицо опознано"
	if description.get("shirt",-1)>=0: marks += " • "+("тёмная куртка" if description.shirt==0 else "светлое пальто")
	if description.get("paint",-1)>=0: marks += " • %s седан %s 77"%[COLORS[description.paint],description.plate]
	files.merge({"level":level,"last":last_seen,"history":history,"description":description,"victims":victims,"shirt":shirt,
		"summary":"Дело № 95-17   /   %s   •   Потерпевших %d\n%s\nПоследнее место    %.0f, %.0f\n%s"%[LEVELS[level],victims.size(),marks,last_seen.x,last_seen.z,", ".join(history)]},true)

func observe(at: Vector3, visual := true) -> void:
	if visual: pursuit.unseen = 0.
	spotted = true
	last_seen = at
	files.last = at
	if not radio_point.is_finite():
		radio_point = at
		radio_delay = randf_range(RULES.radio_min,RULES.radio_max)

func _communications(dt: float) -> void:
	radio_delay -= dt
	ping -= dt
	if level and ping<=0:
		ping = RULES.tracker_interval
		if not files.get("removed",[]).has(game.ride.plate):
			observe(game.ride.car.position,false)
	if radio_point.is_finite() and radio_delay<=0:
		for officer: PatrolOfficer in officers:
			if officer.active() and not officer.seen and not officer.checking:
				if officer.last.distance_to(radio_point)>3: officer.search = 0
				officer.last = radio_point
		radio_point = Vector3.INF

func matches(officer: PatrolOfficer, distance: float) -> bool:
	if not level: return false
	if game.ride.seated:
		return level==3 or (description.get("plate","")==game.ride.plate and description.paint==game.ride.paint)
	return level==3 or (description.get("face",false) and distance<9 and description.serial==game.citizen.passport.serial) or description.get("shirt",-1)==shirt

func surrender() -> void:
	for officer: PatrolOfficer in officers:
		if officer.active() and officer.warning and officer.actor.position.distance_to(game.player.position)<16:
			arrest()
			return
	game.record("Рядом нет наряда, требующего сдаться")

func arrest() -> void:
	if not game.session.in_play: return
	var fine := mini(game.wallet.balance,250*maxi(1,level))
	game.wallet.spend(fine)
	game.player.restore_weapon(-1)
	close_case("Задержание")
	game.custody(fine)

func close_case(reason: String) -> void:
	for unit: RoadCar in teams:
		unit.ramming = false
		if not unit.get_meta("inspect",false) and unit.has_meta("crew"):
			unit.delivery = true
			unit.desired = 8
	gai.finish()
	radio_point = Vector3.INF
	level = 0
	history.push_front(reason)
	update_file()
	if game.addresses: game.addresses.refresh()
	game.citizen.notice("Дело закрыто • "+reason)
	for officer: PatrolOfficer in officers:
		officer.seen = false
		officer.attack = 0
		officer.immediate = false
		officer.challenged = false
		officer.warning = false

func post_duty(officer: PatrolOfficer,dt: float) -> bool:
	return gai.duty(officer,dt)

func headcount() -> int:
	var total := 0
	for officer: PatrolOfficer in officers:
		if is_instance_valid(officer.actor): total += 1
	return total

func serial_next() -> int:
	next_id += 1
	return next_id

func truck_limit() -> int:
	return RULES.federal if level==3 else (RULES.regional if level==2 else 0)

func _response(dt: float) -> void:
	truck_delay -= dt
	for truck: Carrier in trucks.duplicate():
		var stale := truck.parked and truck.age>9 and truck.objective.distance_to(pursuit.focus)>70
		if not truck.disabled and (trucks.size()>truck_limit() or stale or truck.blocked>6.):
			if retire(truck):
				trucks.erase(truck)
				truck.queue_free()
				continue
			if not level or trucks.size()>truck_limit():
				if not truck.parked: truck.stop()
				continue
		truck.advance(dt)
		if truck.disabled and truck.age>=RULES.replacement and game.traffic.hidden(truck.car.position):
			for officer: PatrolOfficer in officers:
				if officer.unit==truck: officer.unit = gai.units[0]
			trucks.erase(truck)
			truck.queue_free()
	if trucks.size()>=truck_limit() or truck_delay>0: return
	truck_delay = 1.
	var goal := pursuit.focus if pursuit.previous==level else last_seen
	var cross := RoadSignals.crossing(goal)
	var deployed := 0
	for existing: Carrier in trucks:
		if not existing.mobile: deployed += 1
	# На окраине разводим подкрепления по глубине доступных улиц.
	for k: int in 16:
		var slot := (k+trucks.size()%4)%4 + (k/4)*4
		var dir := Vector3.FORWARD.rotated(Vector3.UP,slot*PI*.5)
		var stop := cross-dir*(15+17*(slot/4))+dir.cross(Vector3.UP)*2.
		var occupied := false
		for other: Carrier in trucks:
			if other.destination.distance_to(stop)<8: occupied = true
		if occupied: continue
		for length: float in [54.,88.,123.,151.,187.]:
			var start := stop-dir*length
			if maxf(absf(start.x),absf(start.z))>243 or not game.traffic.hidden(start): continue
			if not game.ride._clear_space(start+Vector3.UP*1.7,Vector3(3,2.5,7),atan2(dir.x,dir.z)): continue
			var truck := Carrier.new()
			add_child(truck)
			truck.mobile = deployed>=RULES.landing_teams
			truck.build(self,start,stop,goal)
			trucks.append(truck)
			return
