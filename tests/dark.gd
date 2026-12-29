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
	check(not ProjectSettings.get_setting("application/boot_splash/show_image",true) and ProjectSettings.get_setting("application/run/main_scene")=="res://ui/launch.tscn","custom launch configuration")
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start(false)
	await frames(4)
	var district: District = game.district
	var separated := true
	for i: int in district.footprints.size():
		for j: int in i:
			if district.footprints[i].intersects(district.footprints[j]):
				separated = false
	check(separated and district.footprints.size()>70,"building footprints separated")
	var path := district.paths.path(Vector3(4,0,15),Vector3(4,0,23))
	var detour := false
	for cell: Vector2 in path:
		if absf(cell.x-4)>1:
			detour = true
	check(detour and path[-1]==Vector2(4,23),"route around barrier")
	var shift: ShopShift = game.shift
	shift.update(0.1,9,Vector3(16,1.6,42.5))
	check(shift.staff.size()==6 and shift.opened and shift.present>0 and shift.shutters[0].collision_layer==0,"shop opens and staff appears")
	shift.update(0.1,19,Vector3(16,1.6,42.5))
	check(not shift.opened and shift.shutters[0].collision_layer==0 and shift.present==0,"shop closes without trapping customer")
	shift.update(0.1,21,Vector3(9,1.6,42.5))
	check(shift.shutters[0].collision_layer==1,"closed entrance blocks movement")
	var prefs: Preferences = game.prefs
	for i: int in 5:
		prefs.preset(i)
		check(prefs.values.preset==i and (i>=4 or prefs.values.effects==Preferences.MATRIX[i][2]),"preset %d" % i)
	var budget: PopulationBudget = game.crowd.budget
	for i: int in 13: budget.adjust(15)
	check(budget.cap<22,"adaptive population cap")
	var resident := get_nodes_in_group("street")[1] as StreetActor
	var pos := resident.position
	game.save()
	game.start(true)
	resident = get_nodes_in_group("street")[1] as StreetActor
	check(resident.position.distance_to(pos)<0.01,"resident restored")
	game.prefs.values.density = 0
	game.start(false)
	check(get_nodes_in_group("street").size()<80,"lower density")
	game.prefs.values.density = 2
	game.start(false)
	check(get_nodes_in_group("street").size()>=180,"higher density")
	var actor := get_nodes_in_group("street")[1] as StreetActor
	actor.position = Vector3(0,0,37)
	game.player.position = Vector3(0,0,41)
	actor.health.apply_damage(HealthComponent.Part.LEG,DamageInfo.new(15,actor.position,Vector3.FORWARD))
	await frames(80)
	var centre := actor.rig.hips.global_position
	await frames(90)
	print("prone displacement ",centre.distance_to(actor.rig.hips.global_position))
	check(actor.recovery.efforts>0 and actor.mode==StreetActor.Mode.DOWN and centre.distance_to(actor.rig.hips.global_position)>0.01,"living actor moves after fall")
	check(is_instance_valid(actor.recovery.voice),"injured voice")
	actor.health.apply_damage(HealthComponent.Part.TORSO,DamageInfo.new(200,actor.position,Vector3.FORWARD))
	check(actor.mode==StreetActor.Mode.DEAD and not actor.recovery.voice.playing,"no voice after death")
	game.pause()
	await frames(145)
	await root.get_node("SoundManager").drain()
	# При --fixed-fps таймеры ускорены, а аудиопоток освобождает буферы по реальным часам.
	for tick: int in 12:
		OS.delay_msec(16)
		await process_frame
	print("DARK PASSED" if failures==0 else "FAILED: %d" % failures)
	quit(1 if failures else 0)
