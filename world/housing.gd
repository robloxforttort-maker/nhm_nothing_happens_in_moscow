class_name Housing
extends RefCounted
## Типы секций, этажность, ритм лоджий и глубина выступов.
const NAMES := ["К-7","1-515","II-49","II-18","П-44","II-68","Кирпич"]
const FLOORS := [5,5,9,12,17,16,5]
const PAINT := [Color("9e9f98"),Color("ac9e88"),Color("a59882"),Color("969a94"),Color("a78671"),Color("747f83"),Color("975e42")]
const RAIL := Color("394444")
const RUST := Color("704637")
var city: Blocks
var modules: Dictionary[int,ArrayMesh] = {}
var types: Array[int] = []
var rng := RandomNumberGenerator.new()

func _init(owner: Blocks) -> void:
	city = owner
	rng.seed = 1995

func build(p: Vector3, size: Vector3, style: int, base: float) -> AABB:
	types.append(style)
	var tower := style in [3,5]
	var across := Vector3.RIGHT if size.x>size.z else Vector3.BACK
	var outward := Vector3.BACK if size.x>size.z else Vector3.RIGHT
	var height: float = FLOORS[style]*3.0
	var bays := roundi(size.dot(across)/3.0)
	if tower:
		bays = 7 if style==3 else 8
	var width := bays*3.0
	var depth := size.dot(outward)
	var ext := across*width+outward*depth+Vector3.UP*(height-base)
	var tint: Color = PAINT[style]
	var top := p+Vector3.UP*height
	city.box(p+Vector3.UP*(height+base)/2,ext,tint,true,"wall")
	city.box(top,across*(width+0.44)+outward*(depth+0.36)+Vector3.UP*0.39,RAIL)
	city.box(top+Vector3.UP*0.21,across*(width+0.45)+outward*(depth+0.38)+Vector3.UP*0.07,Color.WHITE,false,"cap")
	var stride := 6 if style in [0,1,6] else 5
	for i: int in range(1,bays,stride):
		var stair := top+across*(3*i-width/2+1.5)
		city.box(stair+Vector3.UP*(1.64 if tower else 0.87),Vector3(3.5,3 if tower else 1.4,3.5),tint.darkened(0.22))
		city.box(stair+Vector3.UP*(3.2 if tower else 1.61),Vector3(3.8,0.12,3.8),Color.WHITE,false,"cap")
		city.box(stair+outward*2.8+Vector3.UP*1.1,Vector3(0.74,2.2,0.64),RAIL)
		if style in [1,3,6]:
			city.box(stair+Vector3.UP*2.4,Vector3(0.061,4.8,0.061),RAIL)
			city.box(stair+Vector3.UP*4.66,across*2+Vector3(.05,.05,.05),RAIL)
	for side: int in [-1,1]:
		# Торцы башен и часть секций с угловыми квартирами.
		if tower or style in [2,4,6]:
			var end_normal := across*side
			var end_face := p+end_normal*width/2
			var end_basis := Basis(Vector3.UP,atan2(end_normal.x,end_normal.z))
			for column: int in [-1,1]:
				for floor_id: int in range(int(base/3),FLOORS[style]):
					var end_bay := end_face+outward*column*3+Vector3.UP*floor_id*3
					_module(end_bay,end_basis,3 if style==6 else (2 if tower else 0),tint)
		var normal := outward*side
		var face := p+normal*depth/2
		var basis := Basis(Vector3.UP,atan2(normal.x,normal.z))
		for i: int in bays:
			var axis := face+across*((i+0.5)*3-width/2)
			var stairs := i%stride==1 and (side<0 or tower)
			if stairs and base==0:
				_entry(axis,across,normal,style)
			if i%stride==0:
				var pipe := axis+normal*0.24-across*1.38
				city.box(pipe+Vector3.UP*(height+base)/2,Vector3(.12,height-base,.12),RAIL,false,"metal")
				for j: int in 4:
					city.box(axis+normal*.24+Vector3.UP*(base+.23+.09*j),across*.91+outward*.06+Vector3.UP*.05,RAIL)
			var balcony := _loggia(style,i,bays,side) and not stairs
			var relief := 0.0
			if style==4 and i%5 in [2,3]: relief = 0.62
			if style==3 and i in [0,bays-1]: relief = 0.32
			if style==5 and i%4==0: relief = 0.49
			if relief>0:
				city.box(axis+normal*relief/2+Vector3.UP*((height+3)/2),across*3+outward*relief+Vector3.UP*(height-3),tint.darkened(0.14),false,"wall")
			for floor_id: int in range(int(base/3),FLOORS[style]):
				if stairs and floor_id==0: continue
				var at := axis+Vector3.UP*(floor_id*3.0)+normal*(relief if floor_id>0 else 0.0)
				var kind := 2 if stairs else (1 if (i+style)%3==0 else 0)
				if style==6: kind += 3
				_module(at,basis,kind,tint)
				if balcony and floor_id>0:
					_balcony(at,across,normal,style,rng.randf()<0.32)
		if side<0 and base==0:
			var sign_pos := face+across*(width/2-1.6)+normal*0.23+Vector3.UP*2.63
			city.box(sign_pos,across*2.66+outward*0.11+Vector3.UP*0.49,Color("183349"))
			var plate := Label3D.new()
			plate.text = "СНЕЖНАЯ УЛ.   %d" % types.size()
			plate.pixel_size = 0.007
			plate.position = sign_pos+normal*0.08
			plate.rotation.y = atan2(normal.x,normal.z)
			plate.visibility_range_end = 34
			plate.outline_size = 0
			city.add_child(plate)
	return AABB(p+Vector3.UP*base-ext.slide(Vector3.UP)/2,ext)

func _loggia(style: int,i: int,bays: int,side: int) -> bool:
	match style:
		0: return false
		1: return side>0 and i%3==0
		2: return i%5 in [2,3]
		3: return i==0 or i==bays-1
		4: return i%5==4
		5: return side>0 or i%4==2
	return i%4==2

func _entry(at: Vector3,along: Vector3,normal: Vector3,style: int) -> void:
	var depth := normal.abs()
	city.box(at+Vector3.UP*1.27+normal*0.07,along*2.32+depth*0.2+Vector3.UP*2.54,RAIL)
	for i: int in [-1,1]:
		var door := at+normal*.21+along*i*.49
		city.box(door+Vector3.UP*1.21,along*.94+depth*.1+Vector3.UP*2.42,RUST if style in [0,1,6] else Color("324e48"),false,"timber")
		city.box(door+Vector3.UP*1.82+normal*.06,along*.73+depth*.04+Vector3.UP*.68,Color("222c31"))
		city.box(door+Vector3.UP*1.13+normal*.14-along*i*.32,Vector3(.07,.31,.07),Color("a59a7b"))
	var roof := at+normal*0.84+Vector3.UP*2.62
	city.box(roof,along*3.55+depth*1.75+Vector3.UP*.16,RAIL,true)
	city.box(roof+Vector3.UP*.09,along*3.56+depth*1.76+Vector3.UP*.08,Color.WHITE,false,"cap")
	city.box(roof-Vector3.UP*.15,along*.62+depth*.16+Vector3.UP*.1,Color.WHITE,false,"glow")

func _balcony(p: Vector3,a: Vector3,n: Vector3,style: int,glazed: bool) -> void:
	var d := n.abs()
	var length := 1.28 if style in [2,4,5] else 0.94
	var end := p+n*length
	var color := RAIL if style%2 else RUST
	city.box(p+n*length/2,a*2.95+d*(length+.18)+Vector3.UP*.16,Color("8e8880"))
	city.box(end+Vector3.UP*.55,a*2.82+d*.1+Vector3.UP*.94,color)
	city.box(end+Vector3.UP*1.06,a*2.95+d*.14+Vector3.UP*.065,Color("c6c3b9"))
	for side: int in [-1,1]:
		city.box(p+n*length/2+a*side*1.39+Vector3.UP*.56,a*.09+d*length+Vector3.UP*1.03,color)
	if glazed:
		city.box(end+Vector3.UP*2.01,a*2.84+d*.082+Vector3.UP*1.89,Color("46545b"))
		for j: int in range(-2,3):
			city.box(end+n*.06+Vector3.UP*2+a*j*.69,Vector3(.052,1.93,.052),Color("ada99c"))
	else:
		for j: int in range(-3,4):
			city.box(end+n*.07+Vector3.UP*.56+a*j*.43,Vector3(.04,.98,.04),RAIL,false,"metal")

func _module(pos: Vector3,basis: Basis,kind: int,tint: Color) -> void:
	if not modules.has(kind):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var width: float = [1.52,2.12,0.94][kind%3]
		var pane := Color("202a30")
		# Обрамление вокруг проёма вынесено вперёд относительно стекла.
		var edge := (3-width)/2
		for sign_value: int in [-1,1]:
			_part(tool,Vector3((1.5-edge/2)*sign_value,1.5,.085),Vector3(edge-.022,2.966,.16),tint,kind>=3)
			_part(tool,Vector3((width/2-.035)*sign_value,1.6,.062),Vector3(.064,1.52,.08),Color("b4afa0"))
		_part(tool,Vector3(0,.41,.085),Vector3(width,.8,.16),tint,kind>=3)
		_part(tool,Vector3(0,2.68,.085),Vector3(width,.6,.16),tint,kind>=3)
		_part(tool,Vector3(0,1.6,.026),Vector3(width,1.55,.04),pane,false,true)
		_part(tool,Vector3(width*.14,1.6,.071),Vector3(.065,1.54,.066),Color("ada99d"))
		_part(tool,Vector3(0,1.99,.07),Vector3(width,.054,.052),Color("ada99d"))
		_part(tool,Vector3(0,.83,.15),Vector3(width+.12,.078,.27),Color("95989a"))
		tool.index()
		modules[kind] = tool.commit()
	city.instance("bay"+str(kind),modules[kind],Transform3D(basis,pos),tint)

func _part(tool: SurfaceTool,p: Vector3,size: Vector3,color: Color,brick := false,glass := false) -> void:
	var data := city.cube.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	for i: int in data[Mesh.ARRAY_INDEX]:
		tool.set_normal(normals[i])
		tool.set_uv(uv[i])
		tool.set_uv2(Vector2(1 if glass else 0,1 if brick else (0.5 if color in PAINT else 0.0)))
		tool.set_color(color)
		tool.add_vertex(p+vertices[i]*size)
