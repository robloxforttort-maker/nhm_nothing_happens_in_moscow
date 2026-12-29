class_name RearView
extends MeshInstance3D
## Камера направлена назад из салона. Сам экран исключён из её слоёв.
var viewport := SubViewport.new()
var camera := Camera3D.new()
var elapsed := 1.0

func _ready() -> void:
	viewport.size = Vector2i(256,76)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	viewport.add_child(camera)
	camera.cull_mask = 1
	camera.fov = 24
	camera.far = 70
	layers = 2
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2(.209,.062)
	mesh = quad
	position = Vector3(0,1.26,-.392)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = viewport.get_texture()
	mat.uv1_scale = Vector3(-1,1,1)
	mat.uv1_offset.x = 1
	material_override = mat

func refresh(dt: float) -> void:
	elapsed += dt
	if elapsed<.1:
		return
	elapsed = 0
	camera.global_transform = global_transform*Transform3D(Basis(Vector3.UP,PI),Vector3(0,0,.09))
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
