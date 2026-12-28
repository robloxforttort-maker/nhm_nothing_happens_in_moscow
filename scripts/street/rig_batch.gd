class_name RigBatch
extends RefCounted
## Склеиваем жёсткие части одного сустава. Шарниры и коллизии остаются независимыми.
static var material := StandardMaterial3D.new()

static func merge(bone: Node3D) -> void:
	var parts: Array[MeshInstance3D] = []
	for node: Node in bone.get_children():
		if node is MeshInstance3D:
			parts.append(node)
		elif node is Node3D and not node is Weapon:
			merge(node)
	if parts.size()<2:
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var offset := 0
	for part: MeshInstance3D in parts:
		var src := part.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = src[Mesh.ARRAY_INDEX]
		var normal := part.basis.inverse().transposed()
		var tint := (part.material_override as StandardMaterial3D).albedo_color
		tool.set_color(tint)
		for i: int in points.size():
			tool.set_normal((normal*normals[i]).normalized())
			tool.add_vertex(part.transform*points[i])
		for i: int in indices:
			tool.add_index(offset+i)
		offset += points.size()
		part.free()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.84
	var result := MeshInstance3D.new()
	result.mesh = tool.commit()
	result.material_override = material
	bone.add_child(result)
