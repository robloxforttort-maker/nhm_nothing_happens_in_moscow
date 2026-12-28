class_name SnowManager
extends Node3D
## Базовый запас в метрах, маска открытых поверхностей и локальная карта следов.
const MAX_DEPTH := 0.27
const SCALE := 2
var mean_factor := 0.0
var mean_bank := 0.0
var depth := 0.065
var fallen := 0.0
var rate := 0.0
var cost_us := 0
var terrain := MeshInstance3D.new()
var snow := ShaderMaterial.new()
var cover := Image.create(1000,1000,false,Image.FORMAT_RG8)
var stamps := Image.create(512,512,false,Image.FORMAT_L8)
var tracks := ImageTexture.create_from_image(stamps)
var prints: Array[Vector4] = []
var origin := Vector2.ZERO
var _city: District
var _limit := 56
var _travel := 0.0
var _left := false
var _last := Vector3.INF
var _last_fill := 0.0
var _tile := Vector2.INF
var _height := HeightMapShape3D.new()
var _ground := StaticBody3D.new()
var _dirty := true

func _ready() -> void:
	snow.shader = preload("res://world/snow.gdshader")
	snow.set_shader_parameter("tracks",tracks)
	terrain.material_override = snow
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.extra_cull_margin = 2
	add_child(terrain)
	var shape := CollisionShape3D.new()
	_height.map_width = 25
	_height.map_depth = 25
	shape.shape = _height
	_ground.collision_layer = 8
	_ground.collision_mask = 0
	_ground.add_child(shape)
	add_child(_ground)

func configure(city: District, level: int, trail: int) -> void:
	_limit = [16,56,96][trail]
	var mesh := PlaneMesh.new()
	var radius: float = [22.,34.,48.][level]
	mesh.size = Vector2.ONE*radius*2
	mesh.subdivide_depth = [175,339,575][level]
	mesh.subdivide_width = mesh.subdivide_depth
	terrain.mesh = mesh
	snow.set_shader_parameter("radius",radius)
	if city!=_city:
		_city = city
		cover.fill(Color.RED)
		for area: AABB in city.footprints:
			_paint(area.position-Vector3.ONE*0.93,area.size+Vector3.ONE*1.86,Color(1,0.63,0))
		for area: AABB in city.footprints:
			_paint(area.position,area.size,Color.BLACK)
		for area: AABB in city.sheltered:
			_paint(area.position,area.size,Color.BLACK)
		# Расчищенные подходы к обоим магазинам.
		for z: float in [42.5,57.5]:
			_paint(Vector3(9,0,z-2),Vector3(3,0,4),Color.BLACK)
		_paint(Vector3(11.9,0,35),Vector3(12.2,0,30),Color.BLACK)
		# Среднее по сетке открытых точек, толщина линейно зависит от запаса.
		mean_factor = 0
		mean_bank = 0
		var samples := 0
		for z: int in range(-249,250,5):
			for x: int in range(-249,250,3):
				var point := Vector3(x+0.25,0,z+0.5)
				if cover.get_pixel((x+250)*2,(z+250)*2+1).r>0:
					var base := _layer(point,0)
					mean_bank += base
					mean_factor += _layer(point,1)-base
					samples += 1
		mean_bank /= max(1,samples)
		mean_factor /= max(1,samples)
		snow.set_shader_parameter("cover",ImageTexture.create_from_image(cover))
		snow.set_shader_parameter("grain",city.pavement.get_shader_parameter("grain"))
		_dirty = true
		_sync()

func _paint(p: Vector3, size: Vector3, tint: Color) -> void:
	cover.fill_rect(Rect2i(roundi((p.x+250)*SCALE),roundi((p.z+250)*SCALE),ceili(size.x*SCALE),ceili(size.z*SCALE)),tint)

func restore(value: float) -> void:
	depth = clampf(value,0,MAX_DEPTH)
	fallen = 0
	_last_fill = 0
	prints.clear()
	_last = Vector3.INF
	_travel = 0
	_dirty = true
	_sync()
	_stamp_map()

func _sync() -> void:
	snow.set_shader_parameter("depth",depth)
	_city.caps.set_shader_parameter("depth",depth)
	_city.pavement.set_shader_parameter("depth",depth)

func advance(hours: float, intensity: float) -> void:
	rate = 0.046*intensity
	if hours<=0 or rate<=0:
		return
	var previous := depth
	fallen += hours*rate
	depth = minf(MAX_DEPTH,depth+hours*rate)
	if depth!=previous:
		_sync()
	if fallen-_last_fill>0.003:
		_last_fill = fallen
		_dirty = true
		_stamp_map()

func amount(p: Vector3) -> float:
	return _layer(p,depth)

func _layer(p: Vector3, stock: float) -> float:
	var layer := cover.get_pixel(clampi(floori((p.x+250)*2),0,999),clampi(floori((p.z+250)*2),0,999))
	var r := minf(absf(fposmod(p.x+50,100)-50),absf(fposmod(p.z+50,100)-50))
	var bank := 1.0-smoothstep(0.08,1.01,absf(r-5.65)+0.07)+layer.g
	var factor := lerpf(0.05,0.58,smoothstep(4,5.75,r))+0.35*smoothstep(8,10,r)
	return layer.r*(stock*factor+bank*(0.072+stock*1.64))

func surface(p: Vector3) -> String:
	var d := amount(p)
	if d<0.023:
		return "asphalt"
	if d>0.083:
		return "fresh"
	if sin(p.x*0.74+p.z*0.58)>0.64:
		return "ice"
	return "packed"

func step(p: Vector3, yaw: float) -> void:
	get_node("/root/SoundManager").play_at(surface(p),p)
	if amount(p)<0.023:
		return
	_left = not _left
	p += Vector3.RIGHT.rotated(Vector3.UP,yaw)*(0.115 if _left else -0.115)
	prints.append(Vector4(p.x,p.z,yaw,fallen))
	while prints.size()>_limit:
		prints.pop_front()
	_stamp_map()

func _stamp_map() -> void:
	stamps.fill(Color.BLACK)
	while not prints.is_empty() and fallen-prints[0].w>=0.035:
		prints.pop_front()
	for mark: Vector4 in prints:
		var uv := (Vector2(mark.x,mark.y)-origin)*512/24+Vector2.ONE*256
		var ink := Color(1-(fallen-mark.w)/0.035,0,0)
		for y: int in range(-3,4):
			if y==1:
				continue
			for x: int in range(-1,2):
				var pix := Vector2i((uv+Vector2(x,y).rotated(-mark.z)).round())
				if pix.x>=0 and pix.y>=0 and pix.x<512 and pix.y<512:
					stamps.set_pixelv(pix,ink)
	tracks.update(stamps)
	snow.set_shader_parameter("stamp_center",origin)

func follow(player: Walker) -> void:
	var start := Time.get_ticks_usec()
	var point := player.global_position
	var pos := Vector2(point.x,point.z)
	if origin.distance_to(pos)>6:
		origin = pos.round()
		_stamp_map()
	if _dirty or _tile.distance_to(pos)>4:
		_tile = pos.round()
		terrain.position = Vector3(_tile.x,0,_tile.y)
		_ground.position = terrain.position
		var data := PackedFloat32Array()
		for z: int in range(-12,13):
			for x: int in range(-12,13):
				data.append(maxf(0,amount(terrain.position+Vector3(x,0,z))-0.045))
		_height.map_data = data
		_dirty = false
	var dist := point.distance_to(_last)
	if player.active and player.is_on_floor() and dist<1:
		_travel += dist
		if _travel>0.91:
			step(point,player.rotation.y)
			_travel = 0
	_last = point
	player.snow_speed = 1-0.22*smoothstep(0.10,0.49,amount(point))
	cost_us = Time.get_ticks_usec()-start
