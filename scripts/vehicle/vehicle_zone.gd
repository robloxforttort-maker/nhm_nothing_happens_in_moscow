class_name VehicleZone
extends Area3D
## Отдельный слой попаданий. Механическая коллизия шасси остаётся простой.
signal struck(part: String, hit: DamageInfo, normal: Vector3)
const WINDOWS := ["Windshield","RearGlass","SideGlassL","SideGlassR"]
var part := ""
var debug_mesh: MeshInstance3D

func setup(id: String, shape: Shape3D) -> void:
	part = id
	collision_layer = 4
	collision_mask = 0
	monitoring = false
	var collider := CollisionShape3D.new()
	collider.shape = shape
	add_child(collider)

func take_hit(info: DamageInfo, normal: Vector3) -> bool:
	struck.emit(part,info,normal)
	return part in WINDOWS

func debug(on: bool) -> void:
	if on and not debug_mesh:
		debug_mesh = MeshInstance3D.new()
		debug_mesh.mesh = (get_child(0) as CollisionShape3D).shape.get_debug_mesh()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.no_depth_test = true
		mat.albedo_color = Color.ORANGE_RED if part=="Reservoir" else (Color.AQUA if part in WINDOWS else Color.GOLD)
		debug_mesh.material_override = mat
		add_child(debug_mesh)
	if debug_mesh:
		debug_mesh.visible = on
