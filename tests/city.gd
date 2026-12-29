extends SceneTree

var failures := 0
var game: Node

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool,title: String) -> void:
	print(("ok   " if ok else "FAIL ")+title)
	if not ok:
		print("::error::"+title)
		failures += 1

func frames(n: int) -> void:
	for i: int in n: await physics_frame

func run() -> void:
	seed(1995)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.register()
	check(game.page is PassportView,"registration screen")
	game.start(false,{"first":"Семён","last":"Зимин"})
	await frames(5)
	var person: Citizen = game.citizen
	game.passport()
	await frames(2)
	check(person.identity().contains("Зимин Семён") and game.page is PassportView,"passport")
	game.portal()
	game.page._mail()
	check(person.unread==0,"official inbox")
	person.notice("Проверка")
	game.play()
	check(game.save(),"save identity")
	game.start(true)
	await frames(5)
	check(person.passport.last=="Зимин" and person.unread==1,"identity and unread persist")
	var traffic: StreetTraffic = game.traffic
	var signals: RoadSignals = game.district.signals
	signals.phase = 3
	signals.tick(0,13,Vector3.ZERO)
	check(signals.bulbs[2].get_shader_parameter("lit") and signals.bulbs[3].get_shader_parameter("lit"),"opposing green and red signal lenses")
	check(signals.aspect(0)==2 and signals.aspect(1)==0 and signals.wait_here(Vector3(6,0,10),Vector3.LEFT),"pedestrian red")
	check(signals.crossed_red(Vector3(-12.1,0,2),Vector3(-11.9,0,2),Vector3.RIGHT),"cross on red")
	check(not signals.crossed_red(Vector3(-12.5,0,2),Vector3(-12.2,0,2),Vector3.RIGHT),"stop before line")
	signals.tick(0,23,Vector3.ZERO)
	check(signals.aspect(0)==1 and signals.aspect(1)==1,"yellow at night")
	signals.tick(.6,23,Vector3.ZERO)
	check(signals.aspect(1)==-1,"yellow flashes")
	check(not signals.bulbs[1].get_shader_parameter("lit") and not signals.bulbs[4].get_shader_parameter("lit"),"night lenses go dark between flashes")
	check(traffic.cars.size()==14 and traffic.cars[13].parked,"traffic pool")
	var p := traffic.cars[0].car.position
	await frames(80)
	check(p.distance_to(traffic.cars[0].car.position)>.5,"civilian motion")
	var dept: Militia = game.militia
	dept.crime(Vector3(220,0,235),"Стрельба","")
	check(dept.reports.is_empty(),"no witness, no report")
	start_call(dept)
	check(dept.reports.size()==1 and not dept.level,"no instant wanted level")
	var call := dept.reports.front() as WitnessReport
	call.caller.position = call.phone
	check(call.time_left>=10 and call.time_left<=20,"call duration")
	call.caller.health.apply_damage(HealthComponent.Part.TORSO,DamageInfo.new(8,call.phone,Vector3.LEFT))
	await frames(4)
	check(not call.running and dept.pending.is_empty(),"interrupted witness")
	start_call(dept)
	call = dept.reports.front()
	game.player.rotation.y = PI if call.phone.z<game.player.position.z else 0
	print("call ",call.caller.position," goal ",call.phone)
	for i: int in 2400:
		if not call.running: break
		await physics_frame
	await frames(6)
	print("end ",call.caller.position," left ",call.time_left," watched ",call.watched())
	check(dept.pending.size()==1 and dept.level==0,"call completed, investigation pending")
	check(dept.teams.size()==1 and traffic.hidden(dept.teams[0].car.position),"dispatch outside camera")
	for i: int in 2160:
		if dept.level: break
		await physics_frame
	check(dept.level==1 and person.unread>=2,"patrol arrives, inspects, interviews and confirms")
	if not dept.level:
		for officer: PatrolOfficer in dept.officers: print("officer ",officer.actor.position," question ",officer.question)
		print("pending ",dept.pending)
	await cases()
	await checkpoint()
	await peaceful_start()
	await shooting()
	await legacy_and_impact()
	game.start(false)
	await frames(3)
	game.player.equip_pistol()
	game.player.health.apply_damage(HealthComponent.Part.TORSO,DamageInfo.new(120,game.player.position,Vector3.LEFT))
	await frames(6)
	check(game.page is FallView and not game.player.active and not game.player.weapon,"death locks input and drops weapon")
	await frames(100)
	check(game.screen==game.Screen.DEAD and game.page is CombatHUD,"fade finishes on death menu")
	await root.get_node("SoundManager").drain()
	for tick: int in 12:
		OS.delay_msec(16)
		await process_frame
	game.free()
	print("CITY PASSED" if not failures else "FAILED: %d"%failures)
	quit(1 if failures else 0)

func start_call(dept: Militia) -> void:
	game.player.rotation.y = PI
	for person: StreetActor in get_nodes_in_group("street"):
		if not person.rig.fallen and not person.armed and person.position.distance_to(game.player.position)<12 and person.position.x>5:
			if dept.call_from(person,game.player.position,"Стрельба",""): return

func cases() -> void:
	game.start(false)
	var dept: Militia = game.militia
	var home: Addresses = game.addresses
	var player: Walker = game.player
	var evidence := dept.evidence(player.position,"Ранение","первый",true)
	dept.confirm(evidence)
	player.equip_pistol()
	player.position = home.door
	home.enter()
	home.wait_hours(24)
	check(dept.level==1,"description still matches")
	home.change()
	home.discard()
	home.repaint()
	home.wait_hours(23.)
	check(dept.level==1,"less than one day")
	home.wait_hours(1.)
	check(dept.level==0 and game.ride.paint>=0,"district cleared")
	home.leave()
	game.wallet.restore(15000)
	dept.confirm(dept.evidence(player.position,"Ранение","второй",true))
	check(dept.level==2,"reopened regional case")
	player.position = home.fixer.position+Vector3.BACK
	home.meet()
	var price := home.fee()
	home.settle()
	check(not dept.level and game.wallet.balance==15000-price,"regional settlement")
	for i: int in 2: dept.confirm(dept.evidence(player.position,"Ранение",str(i),true))
	check(dept.level==3,"federal escalation")
	home.meet()
	home.settle()
	check(not game.citizen.passport.forged,"three errands required")
	for job: Vector3 in Addresses.JOBS:
		player.position = home.walkable(job)
		home.use()
	player.position = home.fixer.position+Vector3.BACK
	home.meet()
	home.settle()
	check(game.citizen.passport.forged and dept.level==0 and not home.archive.is_empty(),"federal document and archive")
	game.save()
	game.start(true)
	check(game.citizen.passport.forged and game.citizen.record.archive.contains("Закрыто"),"closed record persisted")

func checkpoint() -> void:
	game.start(false)
	await frames(3)
	var dept: Militia = game.militia
	var gai := dept.gai
	var unit: RoadCar = game.traffic.cars[12]
	var plate := unit.plate
	game.player.position = unit.car.position+Vector3.RIGHT*1.7
	game.traffic.take(unit)
	await frames(25)
	check(game.ride.seated and game.ride.plate==plate,"take parked car")
	check(gai.request("Превышение скорости",game.player.position,true),"DPS stop")
	for i: int in 1050:
		if gai.checking: break
		await physics_frame
	check(gai.checking,"approach window")
	gai.answer("Показать паспорт")
	check(game.wallet.balance==1100 and game.screen==game.Screen.PLAY,"document fine")
	gai.cooldown = 0.
	gai.request("Проверка документов",game.player.position,true)
	gai.ask()
	gai.answer("Уехать")
	check(gai.pursuit and dept.level==1,"flight starts pursuit")
	game.player.equip_pistol()
	dept.arrest()
	check(game.screen==game.Screen.CUSTODY and not game.player.weapon,"arrest and confiscation")

func shooting() -> void:
	game.start(false)
	await frames(4)
	var cop: StreetActor = game.militia.officers[0].actor
	var civilian := get_nodes_in_group("street")[1] as StreetActor
	civilian.set_physics_process(false)
	civilian.position = Vector3(0,0,45)
	await frames(3)
	var officer: PatrolOfficer = game.militia.officers[0]
	check(officer._bystander(civilian.position+Vector3(0,1.22,2),civilian.position+Vector3(0,1.22,-2)),"officer detects obstructed shot")
	check(not officer.sight(Vector3(1,1,170)),"no distant tracking")
	cop.weapon._cast_bullet(civilian.position+Vector3(0,1.22,2),Vector3.FORWARD,cop.ignore)
	check(not civilian.rig.fallen and game.militia.reports.is_empty(),"officer ray protects bystander")
	game.player.equip_pistol()
	var pistol: Weapon = game.player.weapon
	var impact := DamageInfo.new(pistol.data.damage,cop.position,Vector3.FORWARD)
	impact.source = game.player
	cop.zones[1].take_hit(impact)
	check(not cop.rig.fallen and cop.health.health<100,"vest absorbs first contact")
	for i: int in 3: cop.health.apply_damage(HealthComponent.Part.TORSO,DamageInfo.new(28,cop.position,Vector3.FORWARD))
	check(cop.rig.fallen,"fourth hit drops officer")

func legacy_and_impact() -> void:
	game.start(false)
	game.wallet.restore(1711)
	game.save()
	var old := ConfigFile.new()
	old.load(SaveGame.PATH)
	old.erase_section_key("world","citizen")
	old.erase_section_key("world","traffic")
	old.save(SaveGame.PATH)
	game.start(true)
	await frames(5)
	check(game.citizen.passport.last=="Орлов" and game.wallet.balance==1711 and game.traffic.cars.size()==14,"legacy slot gets defaults")
	var car: SedanChassis = game.traffic.cars[12].car
	game.player.position = car.to_global(Vector3(0,-.38,-2.34))
	await frames(2)
	StreetContact.new().check(car,.025,-car.basis.z*14)
	await frames(3)
	check(game.page is FallView,"traffic collision triggers fall")
	await frames(98)
	check(game.screen==game.Screen.DEAD and game.page is CombatHUD,"traffic death menu")

func peaceful_start() -> void:
	game.start(false)
	var guard: StreetActor
	for actor: StreetActor in get_nodes_in_group("street"):
		if actor.armed and actor.position.distance_to(Vector3(8,0,19))<1: guard = actor
	var inspector: StreetActor = game.militia.officers[0].actor
	game.player.position = Vector3(8,.08,29)
	await frames(210)
	check(guard.weapon.ammo==12 and inspector.weapon.ammo==12 and game.player.health.health==100,"peaceful approach to GAI and nearby guard")
