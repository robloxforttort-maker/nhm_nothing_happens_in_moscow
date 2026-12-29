extends SceneTree
## Этапы 1 и 2. Запускать на чистом профиле через tests/check.sh.
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, title: String) -> void:
	print(("ok   " if ok else "FAIL ")+title)
	if not ok:
		failures += 1
		if OS.has_environment("GITHUB_ACTIONS"):
			print("::error::"+title)

func frames(count: int) -> void:
	for i: int in count:
		await physics_frame

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start(false)
	await frames(5)
	var ride: Ride = game.ride
	var player: Walker = game.player
	var number := ride.plate
	check(MoscowPlate.valid(number) and not MoscowPlate.valid("INVALID"),"registration")
	var triangles := 0
	var low := 0
	for piece: Node in ride.model.body.get_children():
		if piece is MeshInstance3D:
			var count := int(piece.mesh.get_faces().size()/3)
			if piece.name.begins_with("Far"):
				low += count
			else:
				triangles += count
	print("Triangles ",triangles," / ",low)
	check(triangles>5000 and triangles<=25000 and low>0 and low<triangles/4,"geometry budget")
	player.position = Vector3(2.27,.04,48)
	press(KEY_E)
	await frames(60)
	check(ride.seated and not player.active and ride.camera.current and ride.sound.engine.playing,"driver and engine")
	press(KEY_C)
	check(ride.chase and ride.camera.position.z>ride.car.position.z,"chase view")
	Input.action_press("move_forward")
	await frames(104)
	Input.action_release("move_forward")
	check(ride.car.contacts==4 and ride.car.position.z<46 and ride.car.linear_velocity.length()>3,"drive with four contacts")
	press(KEY_E)
	check(ride.seated,"no exit in motion")
	game.pause()
	var parked := ride.car.position
	await frames(10)
	check(parked.distance_to(ride.car.position)<.01 and game.save(),"pause and save")
	game.start(true)
	await frames(4)
	check(ride.plate==number and ride.seated and ride.chase and ride.car.linear_velocity.length()>2,"resume driver, speed and plate")
	Input.action_press("jump")
	await frames(63)
	Input.action_release("jump")
	check(ride.car.linear_velocity.length()<.1,"hand brake")
	press(KEY_E)
	await frames(14)
	check(ride.boarding and absf(ride.model.body.get_node("FrontDoorL").rotation.y)>.5,"door swings during exit")
	await frames(46)
	check(not ride.seated and player.active and player.camera.current and ride.near_door(),"leave at door")
	press(KEY_E)
	await frames(60)
	check(ride.seated,"re-enter")
	Input.action_press("move_back")
	Input.action_press("move_right")
	await frames(44)
	Input.action_release("move_right")
	Input.action_release("move_back")
	check(ride.car.gear==-1 and ride.car.linear_velocity.z>.5 and ride.car.steer<0,"reverse and steering")
	game.start(false)
	await frames(4)
	press(KEY_F10)
	for button: Button in game.page.find_children("*","Button",true,false):
		if button.text=="Вызвать седан":
			button.pressed.emit()
	check(ride.car.position.distance_to(Ride.START)>1 and MoscowPlate.valid(ride.plate),"F10 open space")
	press(KEY_F10)
	game.start(false)
	await frames(3)
	var person := get_nodes_in_group("street")[1] as StreetActor
	person.position = Vector3(3.85,0,45)
	person.set_physics_process(false)
	game.crowd.set_process(false)
	player.position = Vector3(2.27,.04,48)
	press(KEY_E)
	await frames(60)
	check(not person.rig.fallen,"stationary car")
	var obstruction := person.move_and_collide(Vector3.BACK*1.5,true)
	check(obstruction!=null and obstruction.get_collider()==ride.car,"pedestrian blocked by stationary sedan")
	Input.action_press("move_forward")
	await frames(68)
	Input.action_release("move_forward")
	check(person.rig.fallen and person.health.health<100 and person.health.health>70,"single collision and fall")
	var solid := 0
	for body: Node in person.rig.get_children():
		if body is RigidBody3D and (body.collision_mask & ride.car.collision_layer)!=0 and not ride.car in body.get_collision_exceptions():
			solid += 1
	check(solid==11,"ragdoll keeps contact with sedan")
	var heard := false
	for voice: AudioStreamPlayer3D in root.get_node("SoundManager").get_children():
		if voice.stream is AudioStreamOggVorbis:
			heard = true
	check(heard,"voice on contact")
	await damage_checks(game)
	game.pause()
	await frames(155)
	await root.get_node("SoundManager").drain()
	# При --fixed-fps таймеры ускорены, а аудиопоток освобождает буферы по реальным часам.
	for tick: int in 12:
		OS.delay_msec(16)
		await process_frame
	check(ride.car.traction(Vector3(8,0,52))<ride.car.traction(Vector3(2,0,52)),"lower grip in snow")
	var asphalt := await stop_distance(game.snow,2.0)
	var winter := await stop_distance(game.snow,7.94)
	print("Braking from 36 km/h, asphalt ",asphalt," m, winter ",winter," m")
	check(asphalt>5 and winter>asphalt*1.25,"winter stopping distance")
	game.free()
	await straight()
	print("VEHICLE PASSED" if failures==0 else "FAILED: %d" % failures)
	quit(1 if failures else 0)

func straight() -> void:
	var road := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = WorldBoundaryShape3D.new()
	road.add_child(col)
	root.add_child(road)
	var car := SedanChassis.new()
	car.position.y = car.spec.ride_height
	root.add_child(car)
	var elapsed := 0.0
	for i: int in 2340:
		await physics_frame
		car.drive(1.0/60,1,0,false)
		if elapsed==0 and car.linear_velocity.length()*3.6>=100:
			elapsed = i/60.0
	var kmh := car.linear_velocity.length()*3.6
	print("0-100 ",elapsed," s, top ",kmh," km/h")
	check(elapsed>16 and elapsed<18.5 and car.gear==4,"automatic gears and acceleration")
	check(absf(kmh-145)<.3 and absf(car.position.y-.425)<.02,"top speed and ride height")

func stop_distance(snow: SnowManager, x: float) -> float:
	var car := SedanChassis.new()
	car.snow = snow
	car.position = Vector3(x,.425,-49)
	car.linear_velocity = Vector3.FORWARD*10
	root.add_child(car)
	for i: int in 300:
		await physics_frame
		car.drive(1.0/60,-1,0,false)
		if car.linear_velocity.z>-.25:
			break
	var distance := -49-car.position.z
	car.free()
	return distance

func damage_checks(game: Node) -> void:
	game.start(false)
	game.crowd.process_mode = Node.PROCESS_MODE_DISABLED
	var ride: Ride = game.ride
	var player: Walker = game.player
	player.position = Vector3(2.27,.04,48)
	player.grant(1)
	player.select_slot(1)
	await frames(5)
	var gun := player.weapon
	var skip: Array[RID] = [player.get_rid(),player.target.get_rid()]
	var damage := ride.damage
	damage.show_zones(true)
	check(damage.zones.back().debug_mesh.visible,"debug hit zones")
	damage.show_zones(false)
	var window := Vector3(1,1.13,47.66)
	gun._cast_bullet(window,Vector3.RIGHT,skip)
	gun._cast_bullet(window,Vector3.RIGHT,skip)
	var holes: PackedVector3Array = damage.glazing.holes.SideGlassL
	check(holes.size()==1 and absf(holes[0].z+.34)<.01 and absf(holes[0].y-1.13)<.02,"local hole, repeated shot")
	gun._cast_bullet(window+Vector3.UP*.11,Vector3.RIGHT,skip)
	gun._cast_bullet(window-Vector3.UP*.11,Vector3.RIGHT,skip)
	var glass := damage.glazing.materials["SideGlassL"]
	check(glass.get_shader_parameter("gone_front") and not glass.get_shader_parameter("gone_back"),"front pane shatters independently")
	gun._cast_bullet(Vector3(1,.27,46.79),Vector3.RIGHT,skip)
	check(ride.car.flat(0) and ride.car.flats==1,"individual tire")
	gun._cast_bullet(Vector3(3.37,.695,44),Vector3.BACK,skip)
	check(damage.panels.lamps==1,"lamp")
	for i: int in 5:
		gun._cast_bullet(Vector3(3.85,.72,44),Vector3.BACK,skip)
	check(ride.car.motor_health==0 and damage.smoke.emitting,"engine disabled")
	check(game.save(),"damage save")
	game.start(true)
	await frames(4)
	check(ride.car.flat(0) and ride.damage.glazing.holes.SideGlassL.size()==3 and ride.car.motor_health==0,"damage load")
	ride.repair()
	await frames(3)
	damage = ride.damage
	check(ride.car.flats==0 and ride.car.motor_health==100 and damage.glazing.holes.SideGlassL.is_empty(),"repair")
	var wall := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(7,3,.5)
	collision.shape = box
	wall.add_child(collision)
	game.add_child(wall)
	wall.position = Vector3(4,1,19)
	var original: Mesh = ride.model.body.get_node("Hood").mesh
	ride.spawn(player,game.snow,{"position":Vector3(3.85,.425,31),"seated":true,"velocity":Vector3.FORWARD*20})
	await frames(50)
	check(ride.damage.panels.dents.size()>0 and ride.model.body.get_node("Hood").mesh!=original,"crash deforms private mesh")
	wall.free()
	player.position = Vector3(2.27,.04,48)
	ride.spawn(player,game.snow,{"position":Ride.START})
	damage = ride.damage
	check(ride.model.body.get_node("Hood").mesh==original,"undamaged replacement")
	var neighbor := Ride.new()
	game.add_child(neighbor)
	neighbor.spawn(player,game.snow,{"position":Ride.START+Vector3.BACK*5})
	press(KEY_E)
	await frames(60)
	player.select_slot(1)
	press(KEY_Q)
	gun = player.weapon
	var ammo := gun.ammo
	Input.action_press("fire")
	await frames(3)
	Input.action_release("fire")
	check(ride.leaning and player.camera.current and player.camera.global_position.x<3 and gun.ammo<ammo,"fire from window")
	press(KEY_Q)
	await frames(3)
	check(not ride.leaning and ride.camera.current and not damage.glazing.open,"return to seat")
	var hp := player.health.health
	gun._cast_bullet(Vector3(1,.65,47.9),Vector3.RIGHT,skip)
	check(player.health.health==hp and damage.panels.marks.size()>0,"door protects driver")
	gun._cast_bullet(Vector3(1,1.12,47.9),Vector3.RIGHT,skip)
	check(player.health.health<hp and damage.glazing.holes.SideGlassL.size()==1,"window exposes driver")
	var nearby := get_nodes_in_group("street")[1] as StreetActor
	nearby.position = Vector3(3.85,0,44)
	nearby.visible = true
	nearby.set_physics_process(false)
	var before := nearby.health.health
	gun._cast_bullet(Vector3(6,.70,48.97),Vector3.LEFT,skip)
	await frames(54)
	check(damage.state==VehicleDamage.Stage.IGNITED and damage.flame.emitting,"ignition delay")
	await frames(16)
	check(damage.state==VehicleDamage.Stage.BURNING and player.health.health<=0 and ride.car.position.y>.6,"blast and driver")
	check(neighbor.damage.state==VehicleDamage.Stage.IGNITED,"nearby car ignites")
	check(nearby.health.health<before,"blast damages nearby NPC")
	neighbor.free()
	await frames(64)
	damage.advance(7.1)
	check(damage.state==VehicleDamage.Stage.WRECK and not damage.flame.emitting,"wreck")
