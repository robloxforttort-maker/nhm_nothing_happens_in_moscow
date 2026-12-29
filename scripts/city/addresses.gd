class_name Addresses
extends Node3D

const GARAGE := Vector3(-8,0,34)
const DOOR := Vector3(10.6,0,70)
const CONTACT := Vector3(-7.7,0,56)
const JOBS := [Vector3(-7.7,0,71),Vector3(8,0,39),Vector3(8,0,59)]
const TASKS := ["Забрать газеты у киоска","Передать газеты курьеру","Получить расписку"]
const PRICE := 5000
var game: Node
var dept: Node
var fixer: StreetActor
var step := 0
var archive := ""
var inside := false
var hours := 0.
var feedback: Label
var counter: Label
var door: Vector3
var markers: Array[Label3D] = []
var flat_camera := Camera3D.new()

func build(owner_game: Node) -> void:
	game = owner_game
	dept = game.militia
	step = dept.files.get("step",0)
	archive = dept.files.get("archive","")
	door = walkable(DOOR)
	ServiceArt.block(self,GARAGE+Vector3(-1.34,1.45,0),Vector3(.3,2.9,4.5),"435350")
	for i: int in 10:
		ServiceArt.block(self,GARAGE+Vector3(-1.15,.14+.25*i,0),Vector3(.09,.21,4.3),"52615b")
	ServiceArt.lettering(self,"ГАРАЖ  •  АВТОСЕРВИС",GARAGE+Vector3(-1.13,2.65,0),.005,PI/2)
	ServiceArt.block(self,door+Vector3(1,1.2,0),Vector3(.11,2.42,1.27),"4d3930")
	ServiceArt.lettering(self,"СНЕЖНАЯ, 5   /   КВ. 17",door+Vector3(.9,2.14,0),.0026,-PI/2)
	fixer = CrowdManager.WALKER.instantiate() as StreetActor
	fixer.serial = 7001
	fixer.employee = true
	fixer.position = walkable(CONTACT)
	add_child(fixer)
	fixer.remove_from_group("staff")
	fixer.add_to_group("contacts")
	ServiceArt.lettering(fixer,"Решала",Vector3.UP*2.12,.003).billboard = BaseMaterial3D.BILLBOARD_ENABLED
	for i: int in JOBS.size():
		var sign := ServiceArt.lettering(self,TASKS[i],walkable(JOBS[i])+Vector3.UP*2,.003)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		markers.append(sign)
	refresh()
	_room()

func walkable(point: Vector3) -> Vector3:
	var cell: Vector2i = game.district.paths.nearest(point)
	return Vector3(cell.x,.08,cell.y)

func _room() -> void:
	var room := Node3D.new()
	add_child(room)
	room.position.y = -14
	room.add_child(flat_camera)
	flat_camera.position = Vector3(0,1.52,2.65)
	flat_camera.rotation.x = -.09
	flat_camera.environment = Environment.new()
	flat_camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	flat_camera.environment.ambient_light_color = Color("ffe3ca")
	flat_camera.environment.ambient_light_energy = .63
	ServiceArt.block(room,Vector3.ZERO,Vector3(8,.1,6),"603d29")
	ServiceArt.block(room,Vector3(0,1.7,-2),Vector3(8,3.5,.16),"b69c79")
	ServiceArt.block(room,Vector3(0,1.6,-1.89),Vector3(2,1.63,.08),"637d92")
	for i: int in [-1,0,1]:
		ServiceArt.block(room,Vector3(i,1.6,-1.8),Vector3(.07,1.69,.11),"e4d8be")
	for i: int in [-1,1]:
		ServiceArt.block(room,Vector3(2.48*i,1.45,-1.5),Vector3(1.65,2.85,.81),"634131")
		for y: int in 6:
			ServiceArt.block(room,Vector3(2.48*i,.46*y+.3,-1.08),Vector3(1.59,.4,.07),"815337")
	ServiceArt.block(room,Vector3(0,.42,-.7),Vector3(2.7,.85,1.1),"6b4136")
	ServiceArt.block(room,Vector3(0,.94,-1.08),Vector3(2.65,.66,.4),"855040")

func refresh() -> void:
	dept.files.step = step
	for i: int in markers.size(): markers[i].visible = i==step and dept.level==3 and dept.files.get("jobs",false)

func nearby() -> String:
	if game.player.position.distance_to(GARAGE)<4.8 and game.ride.car.position.distance_to(GARAGE)<5 and not dept.files.get("removed",[]).has(game.ride.plate):
		return "Гараж • снять маяк"
	if game.ride.seated: return ""
	var p: Vector3 = game.player.position
	if p.distance_to(door)<2.1: return "Войти в квартиру"
	if not fixer.rig.fallen and p.distance_to(fixer.position)<2.1: return "Поговорить с решалой"
	if step<3 and markers[step].visible and p.distance_to(markers[step].position-Vector3.UP*2)<2:
		return TASKS[step]
	return ""

func use() -> void:
	if nearby().is_empty(): return
	if nearby().begins_with("Гараж"):
		var removed: Array = dept.files.get("removed",[])
		removed.append(game.ride.plate)
		dept.files.removed = removed
		game.record("Маяк снят в гараже")
		return
	if game.player.position.distance_to(door)<2.1:
		if watched():
			game.record("Вход виден милиции")
			return
		enter()
	elif game.player.position.distance_to(fixer.position)<2.1: meet()
	else:
		step += 1
		refresh()
		instructions()

func watched() -> bool:
	for officer: PatrolOfficer in dept.officers:
		if officer.active() and officer.sight(game.player.position+Vector3.UP): return true
	return false

func enter() -> void:
	inside = true
	flat_camera.make_current()
	game._show(game.Screen.FLAT,Control.new())
	var card := Widgets.panel(game.page,"Снежная, 5    /    Квартира 17",575,leave)
	counter = Widgets.label(card,"",18,Widgets.ORANGE)
	feedback = Widgets.label(card,"",16)
	Widgets.button(card,"Сменить верхнюю одежду",change)
	Widgets.button(card,"Оставить оружие",discard)
	Widgets.button(card,"Перекрасить седан   •   200 ₽",repaint)
	Widgets.button(card,"Отдохнуть сутки",rest)
	Widgets.button(card,"Вернуться на улицу",leave)
	status()

func status() -> void:
	counter.text = "%s    /    %s    /    %.1f ч"%[game.clock.display(),"Тёмная куртка" if not dept.shirt else "Светлое пальто",hours]

func change() -> void:
	dept.shirt = 1-dept.shirt
	dept.files.shirt = dept.shirt
	status()

func discard() -> void:
	game.player.restore_weapon(-1)
	feedback.text = "Оружия при себе нет"

func repaint() -> void:
	if not game.wallet.spend(200):
		feedback.text = "Не хватает денег"
		return
	var ride: Ride = game.ride
	ride.paint = (ride.paint+1)%Coachwork.COLORS.size()
	ride.model.finishes[0].set_shader_parameter("enamel",Color(Coachwork.COLORS[ride.paint]))
	feedback.text = "Цвет седана • "+Militia.COLORS[ride.paint]

func rest() -> void:
	if not inside: return
	if not dept.pending.is_empty() or not dept.reports.is_empty():
		feedback.text = "Сначала дождитесь окончания проверки"
		return
	if game.clock.speed>0: game.clock.advance(24*WorldClock.SECONDS_PER_HOUR/game.clock.speed)
	game.weather.advance(24)
	wait_hours(24.)
	feedback.text = "Прошли сутки   /   "+Militia.LEVELS[dept.level]
	status()

func wait_hours(amount: float) -> void:
	if not inside: return
	if dept.level==1 and not game.player.weapon and dept.description.get("shirt",-1)!=dept.shirt:
		hours += amount
		if hours>=24: dept.close_case("Сутки в квартире")
	elif dept.level==1: hours = 0

func leave() -> void:
	inside = false
	hours = 0
	game.player.camera.make_current()
	game.play()

func _process(dt: float) -> void:
	if inside and game.screen==game.Screen.FLAT:
		game.clock.advance(dt)
		wait_hours(dt*game.clock.speed/WorldClock.SECONDS_PER_HOUR)
		status()

func meet() -> void:
	game._show(game.Screen.CONTACT,Control.new())
	var list := Widgets.panel(game.page,"Встреча у видеопроката",572,game.play)
	Widgets.label(list,Militia.LEVELS[dept.level],18,Widgets.ORANGE)
	if dept.level==2:
		Widgets.button(list,"Закрыть дело   •   %d ₽"%fee(),settle)
	elif dept.level==3:
		Widgets.button(list,"Получить поручение" if step<3 else "Другой паспорт  •  5000 ₽",settle)
	else: Widgets.label(list,"Районный розыск? Смени одежду и пережди сутки дома.\nНе бери с собой оружие.",16)
	Widgets.button(list,"Уйти",game.play)

func fee() -> int:
	return 550+dept.victims.size()*350

func instructions() -> void:
	var text := "Поручения выполнены. Вернитесь к решале."
	if step<3: text = "%s   •   X %.0f   Z %.0f"%[TASKS[step],JOBS[step].x,JOBS[step].z]
	game.citizen.notice(text)
	game.record(text)

func settle() -> void:
	if fixer.rig.fallen or game.player.position.distance_to(fixer.position)>2.1: return
	game.play()
	if dept.level==2 and game.wallet.spend(fee()):
		dept.close_case("Дело передано в архив")
	elif dept.level==3 and step<3:
		dept.files.jobs = true
		refresh()
		instructions()
	elif dept.level==3 and game.wallet.spend(PRICE):
		archive = dept.files.summary.replace("Федеральный розыск","Закрыто")
		dept.files.archive = archive
		var passport: Dictionary = game.citizen.passport
		passport.last = "Соколов" if passport.last!="Соколов" else "Тихонов"
		passport.serial = "НМ • 95 %06d"%randi_range(100000,999999)
		passport.forged = true
		game.citizen.document.description = passport.serial
		dept.close_case("Смена документов")
		step = 0
		dept.files.jobs = false
		refresh()
	else: game.record("Не хватает денег")
