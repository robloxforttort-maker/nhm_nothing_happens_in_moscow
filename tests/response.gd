extends SceneTree
var failures := 0
var game: Node

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, title: String) -> void:
	if not ok: failures += 1
	print(("ok   " if ok else "FAIL ")+title)

func frames(n: int) -> void:
	for i: int in n: await physics_frame

func mouse(button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	game._input(event)

func choose(slot: int) -> void:
	mouse(MOUSE_BUTTON_MIDDLE,true)
	check(is_equal_approx(Engine.time_scale,.3),"wheel slows simulation")
	for i: int in 6:
		if game.wheel.selection==slot: break
		mouse(MOUSE_BUTTON_WHEEL_DOWN,true)
	mouse(MOUSE_BUTTON_MIDDLE,false)
	check(game.player.slot==slot and Engine.time_scale==1.,"wheel selects and restores time")

func run() -> void:
	seed(1995)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start(false)
	await frames(6)
	var player: Walker = game.player
	var dept: Militia = game.militia
	var cop := dept.officers[0]
	player.position = Vector3(6,.08,32)
	player.grant(1)
	player.grant(2)
	check(not player.weapon and not player.arms[2].visible,"granted items hidden")
	await frames(126)
	check(cop.actor.weapon.ammo==12 and not cop.warning,"holstered means no fire")
	choose(2)
	await frames(95)
	check(cop.challenged and cop.actor.weapon.ammo==12,"two second command")
	await frames(142)
	check(cop.actor.weapon.ammo<12,"armed threat after warning")
	choose(0)
	var count := cop.actor.weapon.ammo
	await frames(35)
	check(cop.actor.weapon.ammo==count and not cop.actor.weapon.visible,"cease fire")
	player.position = cop.actor.position+Vector3.BACK*.89
	await frames(3)
	check(player.collapse.body!=null and not player.active,"baton starts physical fall")
	if player.collapse.body:
		check(player.collapse.body.find_children("*","RigidBody3D",true,false).size()==11,"articulated player")
		await frames(230)
		check(player.collapse.remaining>0 and not player.active,"still down before four seconds")
		await frames(12)
		check(player.collapse.remaining==0 and player.collapse.rising>0,"four seconds then recovery")
		cop.actor.position = Vector3(13,.1,32)
		await frames(40)
		check(player.active and player.collapse.immune>2.8,"three seconds immunity")
	game.start(false)
	await frames(4)
	dept = game.militia
	player.grant(1)
	player.select_slot(1)
	player.weapon.ammo = 7
	player.discard()
	await frames(32)
	check(not player.weapon and not player.arms.has(1),"drop clears hands")
	check(player.assist() and not player.weapon and player.arms[1].ammo==7,"pickup hidden with previous ammo")
	var nearby: Array[StreetActor] = []
	for person: StreetActor in get_nodes_in_group("street"):
		if not person.armed and nearby.size()<4: nearby.append(person)
	for i: int in 3:
		nearby[i].position = dept.phones[i]
		dept.call_from(nearby[i],player.position,"Стрельба","")
	check(dept.reports.size()==2 and dept.reports[0].phone!=dept.reports[1].phone,"third caller rejected, booths reserved")
	var patient := nearby[3]
	patient.position = player.position+Vector3.LEFT
	patient.health.apply_damage(HealthComponent.Part.LEG,DamageInfo.new(8,patient.position,Vector3.LEFT))
	check(player.assist() and patient.carried,"carry wounded")
	player.select_slot(1)
	check(not player.weapon and game.ride.interact()=="" and not game.ride.boarding,"carry locks weapon and vehicle")
	await frames(5)
	check(player.assist() and not patient.carried,"release patient")
	dept.level = 1
	check(dept.truck_limit()==0,"no district OMON")
	dept.level = 2
	check(dept.truck_limit()==2,"regional truck quota")
	dept.level = 3
	check(dept.truck_limit()==8,"federal truck quota")
	dept.last_seen = Vector3(2,0,40)
	dept._response(.02)
	check(dept.trucks.size()==1 and game.traffic.hidden(dept.trucks[0].car.position),"truck dispatched outside view")
	if not dept.trucks.is_empty():
		var truck := dept.trucks[0]
		dept.truck_delay = 10.
		truck.stop()
		truck.unload()
		check(dept.officers[-2].shield!=null,"shield in rear team")
		check(truck.crew==5 and truck.wheels.size()==6,"five per truck and six wheels")
		await frames(189)
		var fighter := dept.officers.back() as PatrolOfficer
		check(fighter.actor.collision_layer==2 and fighter.actor.weapon.data.automatic,"tailgate landing and rifle")
		var hit := DamageInfo.new(28,fighter.actor.position,Vector3.FORWARD)
		fighter.actor.health.apply_damage(HealthComponent.Part.HEAD,hit)
		check(fighter.actor.health.health==100 and fighter.actor.health.helmet==0,"helmet absorbs once")
		fighter.actor.health.apply_damage(HealthComponent.Part.HEAD,DamageInfo.new(28,fighter.actor.position,Vector3.FORWARD))
		check(fighter.actor.rig.fallen,"second contact unprotected")
		player.camera.rotation.x = -1.5
		for i: int in 8:
			dept.truck_delay = 0
			dept._response(.02)
		check(dept.trucks.size()==8,"eight federal carriers")
		for transport: Militia.Carrier in dept.trucks:
			if transport.crew==0 and not transport.mobile:
				transport.stop()
				transport.unload()
		check(dept.headcount()>=20 and dept.headcount()<=28,"federal deployment within officer limit")
		truck._damage("Truck",DamageInfo.new(230,truck.car.position,Vector3.UP),Vector3.UP)
		truck.age = 58.98
		dept._response(.02)
		check(dept.trucks.has(truck),"no early truck replacement")
		truck.age = 59.99
		dept._response(.02)
		check(not dept.trucks.has(truck) and dept.trucks.size()==8,"replace lost truck after sixty seconds")
	game.start(false)
	player.position = Vector3(16,.08,42.5)
	var cashier: StreetActor = game.shift.staff[1]
	game.shift.alarm_for(cashier)
	await frames(78)
	check(game.shift.buttons[0].position.y<1.08 and not game.militia.pending.is_empty(),"panic alarm dispatch")
	await frames(205)
	check(cashier.position.x>24,"cashier takes rear exit")
	await pursuit_cases()
	game.session.in_play = false
	for voice: AudioStreamPlayer3D in game.find_children("*","AudioStreamPlayer3D",true,false):
		voice.stop()
	await root.get_node("SoundManager").drain()
	for tick: int in 12:
		OS.delay_msec(16)
		await process_frame
	game.free()
	print("RESPONSE PASSED" if failures==0 else "FAILED: %d"%failures)
	quit(1 if failures else 0)

func pursuit_cases() -> void:
	game.start(false)
	await frames(5)
	var dept: Militia = game.militia
	var ride: Ride = game.ride
	dept.level = 1
	dept.last_seen = Vector3(0,0,-160)
	dept.ping = 15
	game.player.camera.rotation.x = -1.5
	await frames(100)
	check(dept.pending.is_empty() and dept.teams.size()==2 and dept.trucks.is_empty(),"district patrols search without calls")
	var patrol := dept.teams.back() as RoadCar
	var first := patrol.car.position
	await frames(90)
	check(first.distance_to(patrol.car.position)>1 and not patrol.ramming,"moving search without district ramming")
	var hunt := dept.pursuit
	check(hunt.waypoint(Vector3(2,0,167),Vector3(138,0,100))==Vector3(0,0,100),"turn via intersection")
	ride.car.position = Vector3(2,.425,142)
	ride.car.rotation.y = 0
	ride._seat(true)
	dept.level = 3
	dept.last_seen = Vector3(-150,0,-200)
	await frames(8)
	check(hunt.focus.distance_to(ride.car.position)<15,"federal search reacquires new district")
	var prior := hunt.focus
	ride.car.position = Vector3(2,.425,-135)
	await frames(156)
	check(hunt.focus.distance_to(prior)>220 and hunt.focus.distance_to(ride.car.position)<18,"pursuit crosses districts without a call")
	# Изолируем один реальный заезд от остального потока и случайных столкновений.
	game.start(false)
	await frames(4)
	dept = game.militia
	dept.set_physics_process(false)
	dept.level = 3
	hunt = dept.pursuit
	ride.car.position = Vector3(102,.425,-135)
	ride.car.rotation.y = 0
	ride._seat(true)
	await frames(6)
	hunt.update(dept,.02)
	var test_car := Militia.Carrier.new()
	dept.add_child(test_car)
	var goal := ride.car.position.slide(Vector3.UP)
	test_car.build(dept,goal+Vector3.BACK*17,goal,goal)
	ride.car.linear_velocity = Vector3.BACK*4.
	for tick: int in 180:
		await physics_frame
		test_car.advance(1./60.)
		if hunt.impacts>0: break
	check(hunt.impacts==1,"moving truck bumper contact applies impulse")
	check(hunt.ram_delay>0 and not hunt.bump(ride,test_car.car,10,test_car.audio,3.55),"contact cooldown")
	await frames(2)
	check(ride.car.linear_velocity.z<-.5,"sedan displaced by impact")
	ride._seat(false)
	hunt.ram_delay = 0
	check(not hunt.bump(ride,test_car.car,10,test_car.audio,3.55),"no ramming after exit")
	dept.set_physics_process(true)
	dept.close_case("Проверка")
	await frames(4)
	check(hunt.previous==0 and not dept.gai.mobile.ramming,"closed case ends pursuit")
