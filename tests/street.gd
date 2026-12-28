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
	check(actors.size()==48 and guards==6,"48 street actors with six guards")
	check(sleeping>0 and crowd.far_models.visible_instance_count>0,"sleep and distant geometry")
	check(game.page is CombatHUD and game.page.player==player,"HUD automatically tracks player")
	check(audio.samples.size()==6 and audio.samples.has("cry") and audio.samples["body"]!=audio.samples["head"] and audio.samples["armor"]!=audio.samples["body"],"distinct generated sound buffers")
	var initial := civilian.position
	await frames(18)
	check(civilian.position.distance_to(initial)>0.1 and civilian.rig.legs[0].rotation.x!=0,"walking and animation")
	game.pause()
	var stopped := civilian.position
	await frames(10)
	check(civilian.position==stopped,"crowd pauses")
	game.play()
	player.equip_pistol()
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
	check(is_equal_approx(civilian.health.health,72.0) and civilian.rig.flinch>0 and game.hud.hit>0,"torso hit and HUD feedback")
	check(audio.get_child_count()>=2,"positional sound instances")
	await frames(14)
	gun.try_fire(Vector3(0,1.79,45),Vector3.FORWARD,skip)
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
	await frames(18)
	check(guard.mode==StreetActor.Mode.CHASE and guard.position.z>16,"pursuit after detection")
	player.position = Vector3(0,0,21)
	await frames(30)
	check(guard.mode==StreetActor.Mode.FIRE and player.health.health<100 and game.hud.damage>0,"armed shot and player vignette")
	var from := player.position + Vector3.UP*1.12
	gun.try_fire(from,from.direction_to(guard.position+Vector3.UP*1.12),skip)
	check(is_equal_approx(guard.health.health,80.96),"armor reduces damage")
	for i: int in 2:
		await frames(13)
		gun.try_fire(from,from.direction_to(guard.position+Vector3.UP*1.12),skip)
	await frames(4)
	check(guard.mode==StreetActor.Mode.COVER,"wounded guard seeks cover")
	await frames(140)
	check(not guard.has_sight(player.position+Vector3.UP*1.2),"guard reaches cover")
	player.health.apply_damage(HealthComponent.Part.TORSO,DamageInfo.new(100,player.position,Vector3.UP))
	await frames(3)
	check(not game.playing and not player.active and game.screen==game.Screen.DEAD,"death locks play and saving")
	game.start(false)
	await frames(3)
	check(game.player.health.health==100 and get_nodes_in_group("street").size()==48,"fresh session resets life and crowd")
	game.crowd.set_process(false)
	var pedestrian := get_nodes_in_group("street")[0] as StreetActor
	pedestrian.position = Vector3(0,0,39)
	pedestrian.route = PackedVector3Array([pedestrian.position, Vector3(0,0,32)])
	pedestrian.rotation.y = 0
	pedestrian.set_distance(6)
	player = game.player
	player.position = Vector3(0,0,45)
	player.equip_pistol()
	gun = player.weapon
	gun.data.spread_degrees = 0
	skip = [player.get_rid(),player.target.get_rid()]
	await frames(3)
	var point := pedestrian.rig.legs[0].to_global(Vector3.DOWN*0.2)
	var pos := pedestrian.position
	gun.try_fire(point+Vector3.BACK*4,Vector3.FORWARD,skip)
	await frames(40)
	check(pedestrian.position.distance_to(pos)<0.01 and pedestrian.rig.hurt_side==-1,"leg hit stops movement")
	await frames(50)
	check(pedestrian.velocity.length()>0 and pedestrian.velocity.length()<0.5,"limping after stagger")
	point = pedestrian.rig.legs[0].to_global(Vector3.DOWN*0.2)
	gun.try_fire(point+Vector3.BACK*4,Vector3.FORWARD,skip)
	await frames(120)
	check(pedestrian.mode==StreetActor.Mode.DOWN and pedestrian.health.health>0 and not pedestrian.is_physics_processing(),"second leg hit disables walking without killing")
	check(pedestrian.rig.find_children("*","RigidBody3D",true,false).size()==11 and pedestrian.rig.head.global_position.y<0.85,"articulated fall")
	print("STREET PASSED" if failures==0 else "FAILED: %d" % failures)
	quit(1 if failures else 0)
