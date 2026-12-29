extends RefCounted
## Local +Z faces approaching traffic. Bake the metalwork once per design.
const STEEL := Color("73797b")
const FRAME := Color("24282c")
const RIM := Color("414549")
const RUBBER := Color("121518")
var tool := SurfaceTool.new()

func _part(mesh: PrimitiveMesh, origin: Vector3, color: Color, tilt := 0.) -> void:
	var arrays := mesh.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var basis := Basis(Vector3.RIGHT,tilt)
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		tool.set_color(color)
		tool.set_normal(basis*normals[index])
		tool.add_vertex(origin+basis*points[index])

func _box(at: Vector3, size: Vector3, color: Color) -> void:
	var box := BoxMesh.new()
	box.size = size
	_part(box,at,color)

func _tube(at: Vector3, radius: float, height: float, color: Color, horizontal := false) -> void:
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = height
	tube.radial_segments = 32 if horizontal else 12
	tube.rings = 0
	_part(tube,at,color,PI/2 if horizontal else 0.)

func _visor(at: Vector3) -> void:
	for i: int in 20:
		for j: int in [0,1,2,2,1,3]:
			var a := lerpf(-1.76,1.76,(i+j%2)/20.)
			var n := Vector3(sin(a),cos(a),0)
			var reach := .07+.155*maxf(n.y,0.)
			tool.set_normal(n)
			tool.set_color(FRAME)
			tool.add_vertex(at+n*.162+Vector3.BACK*(reach if j>=2 else 0.))

func bake(signal_head: bool) -> ArrayMesh:
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var height := 3.83 if signal_head else 2.6
	_tube(Vector3.UP*height*.5,.063,height,STEEL)
	_tube(Vector3.UP*.27,.105,.54,RIM)
	for y: float in [.12,.53,1.95,2.33]:
		_tube(Vector3.UP*y,.113 if y<1 else .077,.045,FRAME)
	if signal_head:
		_box(Vector3(-.31,2.12,.02),Vector3(.76,.06,.064),STEEL)
		_box(Vector3(-.6,2.12,.073),Vector3(.767,.767,.044),STEEL)
		for y: float in [2.71,3.81]:
			_box(Vector3(0,y,.105),Vector3(.105,.085,.2),STEEL)
		for i: int in 3:
			var y := 3.65-i*.39
			_box(Vector3(0,y,.26),Vector3(.392,.384,.209),FRAME)
			_box(Vector3(0,y,.371),Vector3(.378,.37,.022),RIM)
			_tube(Vector3(0,y,.395),.171,.053,RUBBER,true)
			_tube(Vector3(0,y,.423),.151,.014,STEEL,true)
			_visor(Vector3(0,y,.412))
			for side: int in [-1,1]:
				_tube(Vector3(.172*side,y-.16,.389),.009,.012,STEEL,true)
		_box(Vector3(0,3.85,.26),Vector3(.402,.023,.226),Color("c7cdd2"))
	else:
		_tube(Vector3(0,2.14,.097),.378,.045,STEEL,true)
	tool.index()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = .62
	tool.set_material(material)
	return tool.commit()

static func plate(texture: Texture2D, width: float) -> QuadMesh:
	var face := QuadMesh.new()
	face.size = Vector2.ONE*width
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = texture
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.roughness = .65
	mat.emission_enabled = true
	mat.emission_texture = texture
	mat.emission = Color.WHITE
	mat.emission_energy_multiplier = .12
	face.material = mat
	return face
