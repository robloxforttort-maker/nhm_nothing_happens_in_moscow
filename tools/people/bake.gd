extends SceneTree
## Офлайн-упаковка общих деталей. Путь к people.bin идёт после --.
func _initialize() -> void:
	var input := FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.READ)
	var library := MeshLibrary.new()
	var index := 0
	while input.get_position()<input.get_length():
		var label := input.get_buffer(32).get_string_from_ascii()
		var count := input.get_32()
		var indices := input.get_32()
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = vectors(input,count,3)
		data[Mesh.ARRAY_NORMAL] = vectors(input,count,3)
		var colors := PackedColorArray()
		for c: Vector3 in vectors(input,count,3):
			colors.append(Color(c.x,c.y,c.z))
		data[Mesh.ARRAY_COLOR] = colors
		data[Mesh.ARRAY_TEX_UV] = vectors(input,count,2)
		data[Mesh.ARRAY_INDEX] = input.get_buffer(indices*4).to_int32_array()
		var importer := ImporterMesh.new()
		importer.add_surface(Mesh.PRIMITIVE_TRIANGLES,data)
		if indices>900:
			importer.generate_lods(45,25,[])
		library.create_item(index)
		library.set_item_name(index,label)
		library.set_item_mesh(index,importer.get_mesh())
		index+=1
	print("Parts: ",index)
	quit(ResourceSaver.save(library,"res://scenes/people/wardrobe.res",ResourceSaver.FLAG_COMPRESS))

func vectors(input: FileAccess, count: int, dimension: int) -> Variant:
	var values := input.get_buffer(count*dimension*4).to_float32_array()
	if dimension==2:
		var pairs := PackedVector2Array()
		for i: int in range(0,values.size(),2):
			pairs.append(Vector2(values[i],values[i+1]))
		return pairs
	var triples := PackedVector3Array()
	for i: int in range(0,values.size(),3):
		triples.append(Vector3(values[i],values[i+1],values[i+2]))
	return triples
