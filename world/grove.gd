class_name WinterGrove
extends RefCounted
## Ветвящиеся стволы, тонкие побеги и отдельные заснеженные лапы.
enum Species { BIRCH, POPLAR, LINDEN, SPRUCE, SHRUB, GRASS }
var rng := RandomNumberGenerator.new()
var models: Dictionary[int,ArrayMesh] = {}
var bark: Color
var tool: SurfaceTool
var city: Blocks
var _keep := PackedInt32Array()
var _vertex := 0
var _twig := false

func _init(owner: Blocks) -> void:
	city = owner

func plant(p: Vector3,kind: int,h: float,seed_value: int) -> void:
	var key := kind*3+seed_value%3
	if not models.has(key):
		rng.seed = key+77
		_keep.clear()
		_vertex = 0
		tool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		bark = [Color("c1beb2"),Color("5d5147"),Color("4a423a"),Color("473e36"),Color("68523c"),Color("957c50")][kind]
		if kind>=Species.SHRUB:
			for i: int in 16:
				var tip := Vector3(rng.randf_range(-.52,.52),rng.randf_range(.37,1),rng.randf_range(-.5,.5))
				_stem(Vector3.ZERO,tip,.015,bark)
				if kind==Species.SHRUB:
					_stem(tip*.52,tip+Vector3(.16,0,.11),.011,bark)
		else:
			_tree(kind)
		tool.index()
		var arrays := tool.commit_to_arrays()
		var lods := {}
		if _keep.size() < _vertex:
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var coarse := PackedInt32Array()
			for index: int in _keep:
				coarse.append(indices[index])
			lods[0.042] = coarse
		models[key] = ArrayMesh.new()
		models[key].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
	var turn := Basis(Vector3.UP,float(seed_value)*2.38)
	city.instance("tree"+str(key),models[key],Transform3D(turn.scaled(Vector3.ONE*h),p),Color.WHITE)
	if kind<Species.SHRUB:
		city.obstacle(p+Vector3.UP*h*.37,Vector3(.32,h*.74,.32))

func _tree(kind: int) -> void:
	var a := Vector3.ZERO
	for i: int in 12:
		var b := Vector3(.012*sin(i*.7),float(i+1)/12,.009*cos(i*.51))
		_stem(a,b,.021-.0014*i,bark.darkened(.58) if kind==Species.BIRCH and i%4==0 else bark)
		a = b
		if i<2: continue
		for j: int in (6 if kind==Species.SPRUCE else 2):
			var axis := Vector3.RIGHT.rotated(Vector3.UP,i*1.37+j*TAU/(6 if kind==Species.SPRUCE else 2)+rng.randf_range(-.24,.24))
			if kind==Species.SPRUCE:
				var reach := (12-i)*rng.randf_range(.019,.029)
				var end := a+axis*reach-Vector3.UP*.057
				var side := axis.cross(Vector3.UP)*reach*.48
				for k: int in [-1,1]:
					var wing := end.lerp(a,.46)+side*k-Vector3.UP*.026
					_triangle(a,wing,end,Color("193931"))
					_triangle(a+Vector3.UP*.007,wing+Vector3.UP*.006,end.lerp(a,.17)+Vector3.UP*.006,Color("aebbc1"))
				_stem(a,end,.006,bark)
			else:
				var length := rng.randf_range(.12,.29)*(1.15-i*.055)
				if kind==Species.POPLAR: length*=.52
				var end := a+axis*length+Vector3.UP*rng.randf_range(.11,.22)
				_stem(a,end,.008,bark)
				_stem(a+Vector3.UP*.009,end+Vector3.UP*.005,.0038,Color("bbc2c5"))
				for k: int in [-1,1]:
					var tip := end+axis.rotated(Vector3.UP,k*.73)*length*.67+Vector3.UP*rng.randf_range(.035,.14)
					_stem(end,tip,.0039,bark)
					_stem(tip,tip+axis*.06+Vector3.UP*(-.13 if kind==Species.BIRCH else .083),.002,bark)

func _stem(a: Vector3,b: Vector3,r: float,tint: Color) -> void:
	_twig = r<0.004 or is_equal_approx(r,0.006)
	var axis := a.direction_to(b)
	var v := axis.cross(Vector3.RIGHT).normalized()*r
	for i: int in 4:
		var u := v.rotated(axis,PI/2)
		var taper := .92 if r>.009 else .58
		_triangle(a+v,a+u,b+v*taper,tint)
		_triangle(a+u,b+u*taper,b+v*taper,tint)
		v = u
	_twig = false

func _triangle(a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	if not _twig:
		for i: int in 3:
			_keep.append(_vertex+i)
	_vertex += 3
	tool.set_color(tint)
	tool.set_normal((c-a).cross(b-a).normalized())
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)
