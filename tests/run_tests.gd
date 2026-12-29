extends SceneTree
## Headless checks: godot --headless -s tests/run_tests.gd

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var range_scene: Node = (load("res://scenes/test_range.tscn") as PackedScene).instantiate()
	root.add_child(range_scene)
	await _frames(10)

	var npc: Node = range_scene.get_node("NpcStanding")
	var health: HealthComponent = npc.get_node("Health")
	var weapon: Weapon = range_scene.get_node("Player/Camera/Weapon")
	weapon.data = weapon.data.duplicate()
	weapon.data.spread_degrees = 0.0
	var origin := Vector3(0.0, 1.2, 4.0)

	# A projectile through the physics world hits the torso hitbox.
	_check(weapon.try_fire(origin, Vector3.FORWARD), "weapon fires")
	_check(health.health==100,"projectile has travel time")
	await _frames(7)
	_check(absf(health.health-72.0)<.12, "torso hit deals 28, got %s" % health.health)
	_check(health.bleeding > 0.0, "torso hit causes bleeding")
	_check(not weapon.try_fire(origin, Vector3.FORWARD), "fire interval is respected")
	for i: int in 2:
		await _frames(20)
		weapon.try_fire(origin, Vector3.FORWARD)
	await _frames(7)
	_check(health.state == HealthComponent.State.INCAPACITATED, "3 torso hits incapacitate")
	_check(weapon.ammo == 9, "ammo is spent")
	weapon.reload()
	await _frames(100)
	_check(weapon.ammo == 12, "reload refills magazine")

	var head := _new_health()
	head.apply_damage(HealthComponent.Part.HEAD, _hit())
	_check(head.state == HealthComponent.State.DEAD, "head shot kills")

	var legs := _new_health()
	for i: int in 20:
		legs.apply_damage(HealthComponent.Part.LEG, _hit())
	_check(is_equal_approx(legs.health, 55.0), "limb damage is limited")
	for i: int in 600:
		legs.tick(0.5)
	_check(legs.state == HealthComponent.State.DEAD, "heavy bleeding kills over time")

	await _frames(100)
	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	quit(1 if _failures else 0)


func _new_health() -> HealthComponent:
	var health := HealthComponent.new()
	root.add_child(health)
	health.set_physics_process(false)
	return health


func _hit() -> DamageInfo:
	return DamageInfo.new(28.0, Vector3.ZERO, Vector3.FORWARD)


func _frames(count: int) -> void:
	for i: int in count:
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
	print(("ok   " if condition else "FAIL ") + message)
