class_name BloodEffects
extends RefCounted
## Deliberately cheap blood: red cubes and flat puddles. No textures.

const COLOR := Color(0.55, 0.0, 0.0)


static func spawn_burst(parent: Node, position: Vector3, direction: Vector3) -> void:
	var particles := CPUParticles3D.new()
	# Stay idle until configured and placed, otherwise the one-shot burst is lost.
	particles.emitting = false
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.035
	cube.material = _material()
	particles.mesh = cube
	particles.amount = 14
	particles.lifetime = 0.5
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.direction = direction
	particles.spread = 30.0
	particles.initial_velocity_min = 1.0
	particles.initial_velocity_max = 3.0
	particles.finished.connect(particles.queue_free)
	parent.add_child(particles)
	particles.global_position = position
	particles.emitting = true


## Creates a puddle on the world surface below `position`, or returns null.
static func spawn_puddle(parent: Node3D, position: Vector3) -> MeshInstance3D:
	var query := PhysicsRayQueryParameters3D.create(
			position + Vector3.UP * 0.5, position + Vector3.DOWN * 3.0, 1)
	var result: Dictionary = parent.get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return null
	var disc := CylinderMesh.new()
	disc.top_radius = 0.5
	disc.bottom_radius = 0.5
	disc.height = 0.005
	disc.material = _material()
	var puddle := MeshInstance3D.new()
	puddle.mesh = disc
	parent.add_child(puddle)
	var point: Vector3 = result["position"]
	puddle.global_position = point + Vector3.UP * 0.005
	puddle.scale = Vector3(0.1, 1.0, 0.1)
	return puddle


static func create_wound() -> MeshInstance3D:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 0.05
	cube.material = _material()
	var wound := MeshInstance3D.new()
	wound.mesh = cube
	return wound


static func _material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR
	return material
