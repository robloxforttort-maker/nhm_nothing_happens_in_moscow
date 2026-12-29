extends SceneTree
## Изолированный запуск с временным каталогом данных, включая проверку экспортированной игры.
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, title: String) -> void:
	print(("ok   " if valid else "FAIL ")+title)
	if not valid:
		failures += 1

func frames(count: int) -> void:
	for i: int in count:
		await physics_frame

func run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start(false)
	game.clock.speed = 0
	await frames(5)
	var snow: SnowManager = game.snow
	var weather: WeatherManager = game.weather
	var player: Walker = game.player
	for i: int in Housing.NAMES.size():
		check(game.district.housing.types.has(i),Housing.NAMES[i])
	var parking := PhysicsRayQueryParameters3D.create(Vector3(-3.7,2.5,25),Vector3(-3.7,0.2,25),1)
	check(player.get_world_3d().direct_space_state.intersect_ray(parking).is_empty(),"no car collider")
	weather.mode = 6
	weather.update(60,game.clock,player.position)
	check(weather.flakes.emitting and weather.flakes.amount_ratio>0.95,"blizzard")
	var point := Vector3(8,0,52)
	check(snow.amount(Vector3(16,0,42))==0 and snow.amount(point)>0,"shop sheltered")
	check(snow.amount(Vector3(5.65,0,52))>snow.amount(point) and snow.surface(Vector3(1,0,52))=="asphalt","curb bank and road")
	snow.step(point,0)
	check(snow.prints.size()==1,"footprint")
	snow.advance(1,0.5)
	check(is_equal_approx(snow.depth,0.088) and snow.prints.size()==1,"partial filling")
	snow.advance(1,1)
	check(snow.prints.is_empty(),"track buried")
	snow.advance(6,0)
	check(is_equal_approx(snow.depth,0.134),"dry weather retains cover")
	check(game.save(),"save snow")
	snow.advance(20,1)
	check(snow.depth==SnowManager.MAX_DEPTH,"cap")
	game.start(true)
	game.clock.speed = 0
	game.reload_district()
	await frames(4)
	check(is_equal_approx(snow.depth,0.134) and weather.mode==6,"load snow and storm")
	print("crowd ",get_nodes_in_group("street").size())
	player.position = Vector3(16,0,42.5)
	player.rotation.y = -PI/2
	player.camera.rotation.x = -0.06
	player.grant(1)
	player.select_slot(1)
	await frames(4)
	var worker: StreetActor = game.shift.staff[0]
	check(game.shift.available(Shops.Store.SECOND_HAND,16),"staff ready")
	player.attention.update(player,0.31)
	check(worker._fear>0 and not game.shift.available(Shops.Store.SECOND_HAND,16),"aim interrupts trade")
	var skip: Array[RID] = [player.get_rid(),player.target.get_rid()]
	player.weapon.try_fire(Vector3(16,1.32,42.5),Vector3.RIGHT,skip)
	await frames(3)
	check(worker.rig.fallen and worker.health.health<100,"staff hit by game weapon")
	game.pause()
	await frames(150)
	await root.get_node("SoundManager").drain()
	# При --fixed-fps таймеры ускорены, а аудиопоток освобождает буферы по реальным часам.
	for tick: int in 12:
		OS.delay_msec(16)
		await process_frame
	print("WINTER PASSED" if failures==0 else "FAILED: %d" % failures)
	quit(1 if failures else 0)
