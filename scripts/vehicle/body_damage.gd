class_name BodyDamage
extends RefCounted
## Контактные отметины и смятие остаются в локальных координатах кузова.
var model: Coachwork
var marks: Array = []
var dents: Array = []
var detached: Array = []
var lamps := 0
var zones: Dictionary[String,VehicleZone] = {}

func puncture(p: Vector3, n: Vector3) -> void:
	if marks.size()>=96:
		return
	marks.append([p,n])
	# Вогнутый металлический ободок с тёмным центром.
	var node := MeshInstance3D.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var basis := Basis.looking_at(-n,Vector3.RIGHT if absf(n.y)>.95 else Vector3.UP)
	for i: int in 12:
		var a := Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/12)
		var b := Vector3.RIGHT.rotated(Vector3.BACK,(i+1)*TAU/12)
		for vertex: Vector3 in [a*.015,b*.015,b*.046,a*.015,b*.046,a*.046,Vector3.ZERO,b*.015,a*.015]:
			var radius := vertex.length()
			var outer := radius>.03
			tool.set_color(Color("958f82") if outer else Color("100e10"))
			tool.set_normal((n+basis*vertex*9).normalized())
			tool.add_vertex(p+basis*vertex+n*(.006 if outer else .002))
	node.mesh = tool.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = material
	model.body.add_child(node)

func lamp_hit(p: Vector3) -> void:
	var slot := (2 if p.z>0 else 0)+(1 if p.x>0 else 0)
	if lamps & (1<<slot):
		return
	lamps |= 1<<slot
	var name := "Lights" if p.z<0 else "Tail"
	var part := model.body.get_node(name) as MeshInstance3D
	# Сохраняем противоположную фару и рамки.
	var mesh := ArrayMesh.new()
	for surface: int in part.mesh.get_surface_count():
		var arrays := part.mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for i: int in range(0,indices.size(),3):
			var v := verts[indices[i]]
			if signf(v.x)!=signf(p.x) or absf(v.x)<.302 or absf(v.z)<2.022:
				keep.append_array(indices.slice(i,i+3))
		if keep.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = keep
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,part.get_active_material(surface))
	for i: int in part.mesh.get_surface_count():
		part.set_surface_override_material(i,null)
	part.mesh = mesh

func crush(p: Vector3, depth: float, live := true) -> void:
	if depth<=.01 or dents.size()>=16:
		return
	dents.append([p,depth])
	for id: String in zones:
		if id in VehicleZone.WINDOWS or id=="Reservoir" or id in detached:
			continue
		var panel := model.body.get_node(id) as MeshInstance3D
		if not panel or not panel.get_aabb().grow(1.07).has_point(p):
			continue
		var mesh := ArrayMesh.new()
		var moved := false
		for i: int in panel.mesh.get_surface_count():
			var arrays := panel.mesh.surface_get_arrays(i)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for j: int in verts.size():
				var v := verts[j]
				var factor := 1.-smoothstep(.15,1.3,v.distance_to(p))
				if factor>0:
					moved = true
					var fold := .31*sin(v.x*11+v.z*9)+.18
					verts[j] += (Vector3(-p.x,0,-p.z).normalized()+Vector3.UP*fold)*depth*factor
			arrays[Mesh.ARRAY_VERTEX] = verts
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			mesh.surface_set_material(i,panel.mesh.surface_get_material(i))
		if moved:
			panel.mesh = mesh
			var collider := zones[id].get_child(0) as CollisionShape3D
			var surface := mesh.create_trimesh_shape()
			surface.backface_collision = true
			collider.shape = surface
			if zones[id].debug_mesh:
				zones[id].debug_mesh.mesh = surface.get_debug_mesh()
			if id in ["FrontBumper","RearBumper","Hood"]:
				panel.rotation.x += depth*.19*signf(p.z)
				if depth>.39:
					if live:
						VehicleEffects.break_off(panel,model)
					detached.append(id)
					panel.visible = false
					zones[id].collision_layer = 0

func restore(data: Dictionary) -> void:
	for pair: Array in data.get("marks",[]):
		puncture(pair[0],pair[1])
	for slot: int in 4:
		if int(data.get("lamps",0)) & (1<<slot):
			lamp_hit(Vector3(-1 if slot%2==0 else 1,0,-1 if slot<2 else 1))
	for dent: Array in data.get("dents",[]):
		crush(dent[0],dent[1],false)
