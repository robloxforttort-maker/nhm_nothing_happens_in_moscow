class_name StreetContact
extends RefCounted
## Проверяем путь кузова до следующего физического шага. Лежащих пропускаем.
var shape := BoxShape3D.new()
var query := PhysicsShapeQueryParameters3D.new()

func _init() -> void:
	query.collision_mask = 2
	query.shape = shape

func check(car: SedanChassis, dt: float, motion_override := Vector3.INF) -> void:
	var velocity := car.linear_velocity.slide(Vector3.UP)
	if motion_override.is_finite(): velocity = motion_override
	var speed := velocity.length()
	if speed<1.5:
		return
	var motion := velocity*dt
	var local := car.global_basis.inverse()*motion
	var dim := car.spec.dimensions
	shape.size = Vector3(dim.x,.61,dim.z)+local.abs()
	query.transform = Transform3D(car.global_basis,car.global_position+Vector3.UP*.135+motion*.5)
	var space := car.get_world_3d().direct_space_state
	for result: Dictionary in space.intersect_shape(query):
		if result.collider is Walker and motion_override.is_finite():
			var walker := result.collider as Walker
			if walker.health.health>0 and car.to_local(walker.position).z< -1.7:
				walker.health.apply_damage(HealthComponent.Part.TORSO,DamageInfo.new(speed*10,walker.position,velocity.normalized()))
			continue
		var person := result.collider as StreetActor
		if not person or person.rig.fallen:
			continue
		var offset := car.to_local(person.global_position).slide(Vector3.UP)
		var edge := offset.clamp(-dim*.5,dim*.5)
		if (offset-edge).dot(local)<=0:
			continue
		var point := person.global_position+Vector3.UP*.68
		var ray := PhysicsRayQueryParameters3D.create(car.global_position,point,1,[car.get_rid()])
		if not space.intersect_ray(ray).is_empty():
			continue
		# Обычный обработчик StreetActor включает крик и переводит суставы в физику.
		var hit := DamageInfo.new(clampf(speed*5.5,10,100),point,velocity.normalized())
		hit.source = car
		person.health.apply_damage(HealthComponent.Part.TORSO,hit)
		for part: Node in person.rig.get_children():
			if part is RigidBody3D:
				part.linear_velocity += velocity.limit_length(8)*.66
		car.impact.emit(speed)
