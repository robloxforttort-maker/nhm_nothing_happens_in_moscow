class_name Blocks
extends Node3D

# Group primitives by city block and material to limit draw calls.
var batches: Dictionary = {}
var caps := ShaderMaterial.new()
var sheltered: Array[AABB] = []
var metal := StandardMaterial3D.new()
var timber := ShaderMaterial.new()
var solid := StandardMaterial3D.new()
var pavement := ShaderMaterial.new()
var glow := StandardMaterial3D.new()
var facade := ShaderMaterial.new()
var cube := BoxMesh.new()
var bays := ShaderMaterial.new()
var forest := StandardMaterial3D.new()
var templates: Dictionary[String,ArrayMesh] = {}
var architecture: Array[MultiMeshInstance3D] = []
var vegetation: Array[MultiMeshInstance3D] = []
var body := StaticBody3D.new()
var lines := PackedVector3Array()
var wire := MeshInstance3D.new()
var detail: Array[MultiMeshInstance3D] = []

func _ready() -> void:
	add_child(body)
	caps.shader = preload("res://world/cap.gdshader")
	solid.vertex_color_use_as_albedo = true
	solid.roughness = 0.94
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.065
	noise.fractal_octaves = 5
	var grain := NoiseTexture2D.new()
	grain.noise = noise
	grain.seamless = true
	pavement.shader = preload("res://world/ground.gdshader")
	pavement.set_shader_parameter("grain",grain)
	facade.shader = preload("res://world/facade.gdshader")
	facade.set_shader_parameter("grain",grain)
	metal.vertex_color_use_as_albedo = true
	metal.metallic = 0.44
	metal.roughness = 0.61
	timber.shader = preload("res://world/timber.gdshader")
	timber.set_shader_parameter("grain",grain)
	glow.emission_enabled = true
	glow.emission = Color("ffbd6a")
	bays.shader = preload("res://world/bay.gdshader")
	bays.set_shader_parameter("grain",grain)
	forest.vertex_color_use_as_albedo = true
	forest.cull_mode = BaseMaterial3D.CULL_DISABLED
	forest.roughness = .94

func instance(kind: String,mesh: ArrayMesh,at: Transform3D,tint: Color) -> void:
	templates[kind] = mesh
	var key := [Vector3i(floori(at.origin.x/65),floori(at.origin.z/65),0),kind]
	if not batches.has(key):
		batches[key] = []
	batches[key].append([at,tint])

func box(pos: Vector3, size: Vector3, color: Color, collision := false, kind := "solid", rotation_basis := Basis.IDENTITY) -> void:
	var group := Vector3i(floori(pos.x/100), floori(pos.z/100), 0)
	if size.length() < 8.0 and kind != "glow":
		group.z = 1
	if kind == "solid" and pos.y <= 0 and size.x >= 5 and size.z >= 5:
		kind = "ground"
	var key := [group,kind]
	if not batches.has(key):
		batches[key] = []
	batches[key].append([Transform3D(rotation_basis*Basis.from_scale(size),pos),color])
	if collision:
		obstacle(pos,size)

func obstacle(pos: Vector3, size: Vector3) -> void:
	if pos.y>1.9 and size.y<0.55:
		sheltered.append(AABB(pos-size/2,size))
	var shape := BoxShape3D.new()
	shape.size = size
	var part := CollisionShape3D.new()
	part.shape = shape
	part.position = pos
	body.add_child(part)
	for i: int in 8:
		var corner := pos - size / 2
		for axis: int in 3:
			if i & (1 << axis):
				corner[axis] += size[axis]
		for axis: int in 3:
			if (i & (1 << axis)) == 0:
				var end := corner
				end[axis] += size[axis]
				lines.append(corner)
				lines.append(end)

func finish() -> void:
	for key: Array in batches:
		var parts: Array = batches[key]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		var custom := templates.has(key[1])
		multi.use_colors = not custom
		multi.use_custom_data = custom
		multi.mesh = templates[key[1]] if custom else cube
		multi.instance_count = parts.size()
		for i: int in parts.size():
			multi.set_instance_transform(i,parts[i][0])
			if custom:
				multi.set_instance_custom_data(i,parts[i][1])
			else:
				multi.set_instance_color(i,parts[i][1])
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = multi
		if custom:
			if key[1].begins_with("bay"):
				architecture.append(batch)
				batch.material_override = bays
			else:
				vegetation.append(batch)
				batch.material_override = forest
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			batch.material_override = {"cap":caps,"metal":metal,"timber":timber,"ground":pavement,"solid":solid,"glow":glow,"wall":facade}[key[1]]
		add_child(batch)
		if key[0].z:
			detail.append(batch)
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batches.clear()
	var mesh := ImmediateMesh.new()
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.no_depth_test = true
	ink.albedo_color = Color.AQUAMARINE
	mesh.surface_begin(Mesh.PRIMITIVE_LINES,ink)
	for point: Vector3 in lines:
		mesh.surface_add_vertex(point)
	mesh.surface_end()
	wire.mesh = mesh
	wire.visible = false
	add_child(wire)
	lines.clear()
