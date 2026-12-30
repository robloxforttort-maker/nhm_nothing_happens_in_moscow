extends RefCounted
## Собираем неподвижные детали в общую сетку с цветом вершин.
## Поворотные двери, колёса и суставы остаются независимыми узлами.
static var cache: Dictionary[String,ArrayMesh] = {}

static func combine(root: Node3D, key: String, distance: float) -> void:
	var tool := SurfaceTool.new()
	if not cache.has(key): tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piece: Node in root.get_children():
		if not piece is MeshInstance3D or piece.get_child_count()>0: continue
		var paint := piece.material_override as StandardMaterial3D
		if not paint or paint.emission_enabled or piece.mesh is ArrayMesh: continue
		if not cache.has(key):
			var arrays: Array = piece.mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var normal_matrix: Basis = piece.basis.inverse().transposed()
			for i: int in indices:
				tool.set_color(paint.albedo_color)
				tool.set_normal((normal_matrix*normals[i]).normalized())
				tool.add_vertex(piece.transform*vertices[i])
		piece.free()
	if not cache.has(key):
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = .79
		tool.set_material(paint)
		tool.index()
		cache[key] = tool.commit()
	var baked := MeshInstance3D.new()
	root.add_child(baked)
	baked.mesh = cache[key]
	baked.visibility_range_end = distance
