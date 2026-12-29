class_name Attention
extends RefCounted
## Проверяем только тот силуэт, на который указывает оружие, с учётом стен и прилавков.
var target: StreetActor
var held := 0.0
var reported := false
var scan := 0.0

func update(player: Walker,dt: float) -> void:
	scan += dt
	if scan<0.09:
		return
	var gun := player.weapon
	if not gun or gun.blocked or gun.reloading:
		target = null
		reported = false
		held = 0
		scan = 0
		return
	var origin := player.camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(origin,origin+player.pose.direction(player.camera)*18,5,[player.target.get_rid()])
	ray.collide_with_areas = true
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
	var zone := hit.get("collider") as Hitbox
	var person := zone.health.get_parent() as StreetActor if zone else null
	if person and person.armed and not gun.aiming:
		person = null
	if person!=target or not gun.aiming: reported = false
	if person!=target:
		target = person
		held = 0
	held += scan
	scan = 0
	if person and held>=0.24 and not person.rig.fallen:
		person.threatened(origin)
		if gun.aiming and not reported:
			reported = true
			person.session.aim_threat.emit(person)
