extends SceneTree
## Проверяет реальные попадания на Снежной. Не изменяет пользовательский слот.

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
	print(("ok   " if condition else "FAIL ") + message)

func frames(count: int) -> void:
	for i: int in count:
		await physics_frame

func run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start(false)
	var player: Walker = game.player
	var crowd: CrowdManager = game.crowd
	var audio := root.get_node("SoundManager") as ProceduralAudio
	var actors := get_nodes_in_group("street")
	var guards := 0
	var sleeping := 0
	var guard: StreetActor
	var civilian: StreetActor
	for actor: StreetActor in actors:
		if actor.armed:
			guards += 1
			if actor.position.distance_to(Vector3(8,0,19)) < 1:
				guard = actor
		elif actor.position.distance_to(Vector3(8,0,41)) < 1:
			civilian = actor
		if not actor.is_physics_processing():
			sleeping += 1
	check(actors.size()>=120 and guards==6,"120+ street actors with six guards")
	check(sleeping>0 and crowd.far_models.visible_instance_count>0,"sleep and distant geometry")
	var triangles := 0
	var pieces := 0
	for part: Node in civilian.rig.find_children("*","MeshInstance3D",true,false):
		var mesh: Mesh = part.mesh
		triangles += mesh.surface_get_array_index_len(0)/3
		if mesh is ArrayMesh and part.material_override is ShaderMaterial:
			pieces += 1
	print("Resident triangles ",triangles,", far ",crowd.far_models.mesh.surface_get_array_index_len(0)/3)
	check(pieces>=14 and triangles>5000 and triangles<35000,"modular winter outfit and face")
	check(crowd.far_models.mesh is ArrayMesh and crowd.far_models.mesh.surface_get_array_index_len(0)<900,"lightweight silhouette")
	check(game.page is CombatHUD and game.page.player==player,"HUD automatically tracks player")
	check(audio.samples.size()==10 and audio.samples["glass"]!=audio.samples["armor"] and audio.VOICES.size()==6 and audio.VOICES[0].get_length()>0 and audio.samples["body"]!=audio.samples["head"] and audio.samples["armor"]!=audio.samples["body"],"distinct generated sound buffers")
	var initial := civilian.position
	await frames(18)
	check(civilian.position.distance_to(initial)>0.1 and civilian.rig.legs[0].rotation.x!=0,"walking and animation")
	game.pause()
	var stopped := civilian.position
	await frames(10)
	check(civilian.position==stopped,"crowd pauses")
	game.play()
	player.grant(1)
	player.select_slot(1)
	var gun := player.weapon
	gun.data.spread_degrees = 0
	player.position = Vector3(0,0,45)
	civilian.position = Vector3(0,0,39)
	civilian.set_physics_process(false)
	crowd.set_process(false)
	await frames(3)
	var skip: Array[RID] = [player.get_rid(),player.target.get_rid()]
	var origin := Vector3(0,1.31,45)
	check(gun.try_fire(origin,Vector3.FORWARD,skip),"city shot")
	await frames(4)
	check(absf(civilian.health.health-72.0)<.1 and civilian.mode==StreetActor.Mode.DOWN and game.hud.hit>0,"torso hit and HUD feedback")
	check(audio.get_child_count()>=2,"positional sound instances")
	await frames(14)
	check(civilian.health.health<72 and civilian.health.bleeding>0,"blood loss after first hit")
	var head := civilian.rig.head.to_global(Vector3.UP*0.15)
	gun.try_fire(head+Vector3.UP*2,Vector3.DOWN,skip)
	await frames(3)
	check(civilian.mode==StreetActor.Mode.DEAD and game.hud.message>0,"head hit, fall and notification")
	gun.reserve = 1
	gun.reload()
	await frames(18)
	check(gun.reload_progress>0 and not gun.try_fire(origin,Vector3.FORWARD,skip),"reload blocks fire")
	await frames(73)
	check(gun.ammo==11 and gun.reserve==0 and not gun.reloading,"partial refill uses finite reserve")
	gun.reload()
	check(not gun.reloading,"no reserve blocks reload")
	check(civilian.rig.head.global_position.y < 0.85 and civilian.rig.head.global_position.y > 0.02,"ragdoll reaches ground")
	# Перемещаем патруль к настоящему бетонному укрытию.
	guard.position = Vector3(4,0,15)
	player.position = Vector3(4,0,23)
	guard.weapon.data.spread_degrees = 0
	await frames(3)
	check(not guard.has_sight(player.position+Vector3.UP),"concrete occludes line of sight")
	guard.position = Vector3(0,0,16)
	player.position = Vector3(0,0,31)
	guard.threatened(player.position)
	guard._cooldown = .45
	await frames(18)
	check(guard.mode==StreetActor.Mode.CHASE and guard.position.z>16,"pursuit after threat")
	player.position = Vector3(0,0,21)
	await frames(30)
	check(guard.weapon.ammo<12 and player.health.health<100 and game.hud.damage>0,"armed shot and player vignette")
	# Проверяем именно броню торса. При анимации оружия руки перекрывают переднюю часть корпуса.
	var chest := guard.zones[1].global_position
	var from := chest + guard.global_basis.z * 0.85
	gun.try_fire(from,from.direction_to(chest),skip)
	await frames(2)
	check(absf(guard.health.health-80.96)<.1,"armor reduces damage")
	check(guard.mode==StreetActor.Mode.DOWN and guard.rig.fallen,"first armored hit disables guard")
	await frames(140)
	check(guard.mode==StreetActor.Mode.DOWN and guard.health.health<80.96,"guard stays down and bleeds")
	player.health.apply_damage(HealthComponent.Part.TORSO,DamageInfo.new(100,player.position,Vector3.UP))
	await frames(3)
	check(not game.playing and not player.active and game.screen==game.Screen.DEAD,"death locks play and saving")
	game.start(false)
	await frames(3)
	check(game.player.health.health==100 and get_nodes_in_group("street").size()==actors.size(),"fresh session resets life and crowd")
	game.crowd.set_process(false)
	var pedestrian := get_nodes_in_group("street")[0] as StreetActor
	pedestrian.position = Vector3(0,0,39)
	pedestrian.route = PackedVector3Array([pedestrian.position, Vector3(0,0,32)])
	pedestrian.rotation.y = 0
	pedestrian.set_distance(6)
	player = game.player
	player.position = Vector3(0,0,45)
	player.grant(1)
	player.select_slot(1)
	gun = player.weapon
	gun.data.spread_degrees = 0
	skip = [player.get_rid(),player.target.get_rid()]
	await frames(3)
	var wall := StaticBody3D.new()
	var obstacle := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4,0.4,0.05)
	obstacle.shape = box
	wall.add_child(obstacle)
	game.add_child(wall)
	wall.global_position = player.camera.global_position-player.camera.global_basis.z*0.43
	await frames(2)
	check(gun.blocked,"wall obstructs aim")
	wall.queue_free()
	var witnesses: Array[StreetActor] = []
	for i: int in 3:
		var witness := CrowdManager.WALKER.instantiate() as StreetActor
		witness.serial = 4+i
		witness.position = [Vector3(1.8,0,39),Vector3(-2,0,39),Vector3(1,0,45)][i]
		game.crowd.add_child(witness)
		witnesses.append(witness)
	await frames(3)
	var point := pedestrian.rig.legs[0].to_global(Vector3.DOWN*0.2)
	gun.try_fire(point+Vector3.BACK*4,Vector3.FORWARD,skip)
	await frames(15)
	check(pedestrian.mode==StreetActor.Mode.DOWN and pedestrian.health.health>0 and pedestrian.velocity.is_zero_approx(),"first leg hit drops actor alive")
	for person: StreetActor in witnesses:
		check(person._reaction>0 or person.assignment.is_valid(),"witness reacts to attack")
		if person.assignment.is_valid():
			for report: WitnessReport in game.militia.reports:
				if report.caller==person: report.stop()
		person._fear = 0
		person.witness(pedestrian,player.position)
	await frames(6)
	check(witnesses[0].mode==StreetActor.Mode.HELP and witnesses[1].mode==StreetActor.Mode.FLEE and witnesses[2].mode==StreetActor.Mode.DEFEND,"three distinct witness reactions")
	await frames(265)
	check(player.health.health<100,"defender retaliates")
	check(pedestrian.health.bleeding==0 and pedestrian.health.health>0,"aid stops blood loss")
	check(pedestrian.rig.find_children("*","RigidBody3D",true,false).size()==11 and pedestrian.rig.head.global_position.y<0.85,"articulated fall")
	gun.ammo = 4
	Input.action_press("sprint")
	Input.action_press("move_forward")
	await frames(3)
	gun.reload()
	check(gun.blocked and not gun.reloading and not gun.try_fire(origin,Vector3.FORWARD,skip) and gun.ammo==4,"sprint blocks reload and fire")
	Input.action_release("move_forward")
	Input.action_release("sprint")
	await frames(3)
	player.pose.move(Vector2(0.3,0.1))
	check(not gun.blocked and player.pose.direction(player.camera).dot(player.camera.global_basis.x)>0.2,"independent aim and sprint recovery")
	game.pause()
	await frames(145)
	await audio.drain()
	# При --fixed-fps таймеры ускорены, а аудиопоток освобождает буферы по реальным часам.
	for tick: int in 12:
		OS.delay_msec(16)
		await process_frame
	print("STREET PASSED" if failures==0 else "FAILED: %d" % failures)
	quit(1 if failures else 0)
