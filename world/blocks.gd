class_name Blocks
extends Node3D

# Group primitives by city block and material to limit draw calls.
var batches: Dictionary = {}
var solid := StandardMaterial3D.new()
var pavement := StandardMaterial3D.new()
var glow := StandardMaterial3D.new()
var facade := ShaderMaterial.new()
var cube := BoxMesh.new()
var pine := CylinderMesh.new()
var body := StaticBody3D.new()
var lines := PackedVector3Array()
var wire := MeshInstance3D.new()
var detail: Array[MultiMeshInstance3D] = []

func _ready() -> void:
	add_child(body)
	solid.vertex_color_use_as_albedo = true
	solid.roughness = 0.94
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.065
	noise.fractal_octaves = 5
	var grain := NoiseTexture2D.new()
	grain.noise = noise
	grain.seamless = true
	grain.color_ramp = Gradient.new()
	grain.color_ramp.colors = PackedColorArray([Color("8c96a4"),Color.WHITE])
	pavement.vertex_color_use_as_albedo = true
	pavement.albedo_texture = grain
	pavement.uv1_triplanar = true
	pavement.uv1_world_triplanar = true
	pavement.uv1_scale = Vector3.ONE * 0.09
	pavement.roughness = 0.82
	glow.emission_enabled = true
	glow.emission = Color("ffbd6a")
	facade.shader = preload("res://world/facade.gdshader")
	pine.top_radius = 0
	pine.bottom_radius = 0.5
	pine.height = 1
	pine.radial_segments = 9

func box(pos: Vector3, size: Vector3, color: Color, collision := false, kind := "solid") -> void:
	var group := Vector3i(floori(pos.x/100), floori(pos.z/100), 0)
	if size.length() < 8.0 and kind != "glow":
		group.z = 1
	if kind == "solid" and size.y <= 1 and size.x >= 5 and size.z >= 5:
		kind = "ground"
	var key := [group,kind]
	if not batches.has(key):
		batches[key] = []
	batches[key].append([Transform3D(Basis.from_scale(size),pos),color])
	if collision:
		obstacle(pos,size)

func obstacle(pos: Vector3, size: Vector3) -> void:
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
		multi.use_colors = true
		multi.mesh = pine if key[1] == "pine" else cube
		multi.instance_count = parts.size()
		for i: int in parts.size():
			multi.set_instance_transform(i,parts[i][0])
			multi.set_instance_color(i,parts[i][1])
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = multi
		batch.material_override = {"ground":pavement,"solid":solid,"pine":solid,"glow":glow,"wall":facade}[key[1]]
		add_child(batch)
		if key[0].z:
			detail.append(batch)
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
