class_name VehicleEffects
extends RefCounted

static func shards(parent: Node3D, point: Vector3, direction: Vector3, count: int) -> void:
	var burst := CPUParticles3D.new()
	var chip := PrismMesh.new()
	chip.size = Vector3(.037,.051,.007)
	chip.left_to_right = .19
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("add8e6")
	glass.metallic = .46
	glass.roughness = .12
	chip.material = glass
	burst.mesh = chip
	burst.amount = count
	burst.lifetime = .54
	burst.one_shot = true
	burst.explosiveness = 1
	burst.direction = direction
	burst.spread = 105
	burst.initial_velocity_min = .64
	burst.initial_velocity_max = 3.1
	burst.angular_velocity_min = -660
	burst.angular_velocity_max = 660
	burst.scale_amount_min = .27
	burst.scale_amount_max = 1.18
	burst.top_level = true
	parent.add_child(burst)
	burst.global_position = point
	burst.finished.connect(burst.queue_free)
	burst.restart()

static func plume(parent: Node3D, at: Vector3, fire: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE*(.54 if fire else .88)
	var mat := StandardMaterial3D.new()
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	var spot := GradientTexture2D.new()
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(.5,.5)
	spot.fill_to = Vector2(1,.5)
	spot.gradient = Gradient.new()
	spot.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	mat.albedo_texture = spot
	quad.material = mat
	p.mesh = quad
	p.position = at
	p.direction = Vector3.UP
	p.gravity = Vector3(.35,.65,0)
	p.initial_velocity_min = .52
	p.initial_velocity_max = 1.65
	p.spread = 21
	p.amount = 44
	p.lifetime = .76 if fire else 2.1
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(.34,.1,.35)
	p.color_ramp = Gradient.new()
	p.color_ramp.offsets = PackedFloat32Array([0,.42,1])
	p.color_ramp.colors = PackedColorArray([Color("fff1aa"),Color("ff630bc0"),Color("c7260200")] if fire else [Color("16171ba8"),Color("35343975"),Color("5b5a6000")])
	parent.add_child(p)
	p.emitting = false
	return p

static func flash(parent: Node3D) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color("ff8738")
	light.light_energy = 10
	light.omni_range = 13
	light.position.y = 1.7
	parent.add_child(light)
	var tween := light.create_tween()
	tween.tween_property(light,"light_energy",0.,.45)
	tween.tween_callback(light.queue_free)

## Временный обломок сталкивается только с окружением. При загрузке не создаётся.
static func break_off(part: MeshInstance3D, model: Coachwork) -> void:
	var debris := RigidBody3D.new()
	debris.top_level = true
	debris.collision_layer = 0
	debris.collision_mask = 1
	var bounds := part.get_aabb()
	var shape := BoxShape3D.new()
	shape.size = bounds.size
	var col := CollisionShape3D.new()
	col.shape = shape
	debris.add_child(col)
	var copy := MeshInstance3D.new()
	copy.mesh = part.mesh
	copy.position = -bounds.get_center()
	for i: int in copy.mesh.get_surface_count():
		copy.set_surface_override_material(i,part.get_active_material(i))
	debris.add_child(copy)
	model.add_child(debris)
	debris.global_transform = part.global_transform.translated_local(bounds.get_center())
	debris.add_collision_exception_with(model.get_parent())
	debris.linear_velocity = Vector3.UP*2.6+part.global_basis.x*1.7
	debris.angular_velocity = Vector3(3,1,2)
	debris.get_tree().create_timer(5).timeout.connect(debris.queue_free)
