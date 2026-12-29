class_name RoadSignals
extends Node3D

var phase := 0.0
var flashing := false
const Model := preload("res://scripts/city/signal_model.gd")
var bulbs: Array[ShaderMaterial] = []
var sound := AudioStreamPlayer3D.new()
var last_second := -1

static func axis(p: Vector3) -> int:
	return int(absf(p.x)>absf(p.z))

static func crossing(p: Vector3) -> Vector3:
	return Vector3(roundf(p.x/100)*100,0,roundf(p.z/100)*100)

func aspect(lane: int) -> int:
	if flashing:
		return 1 if fmod(phase,1.)<.5 else -1
	var local := fmod(phase+lane*14.,28.)
	return 2 if local<11 else (1 if local<13 else 0)

func crossed_red(prior: Vector3, at: Vector3, heading: Vector3) -> bool:
	var gap := crossing(at)-at
	return absf(gap.dot(heading.cross(Vector3.UP)))<5.6 and (crossing(at)-prior).dot(heading)>=12 and gap.dot(heading)<12 and aspect(axis(heading))==0

func wait_here(p: Vector3, heading: Vector3) -> bool:
	if flashing:
		return false
	var diff := crossing(p)-p
	var d := absf(diff.dot(heading.cross(Vector3.UP)))
	var along := diff.dot(heading)
	return d<13 and along>5.35 and along<6.4 and aspect(axis(heading))!=2

func _place(mesh: Mesh, at: Vector3, basis: Basis) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.transform = Transform3D(basis,at)
	part.visibility_range_end = 95
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)

func build(city: District) -> void:
	add_child(sound)
	sound.max_distance = 21
	sound.volume_db = -16
	var head := Model.new().bake(true)
	var stand := Model.new().bake(false)
	var pedestrian := Model.plate(load("res://scenes/roads/crossing.svg"),.76)
	var speed := Model.plate(load("res://scenes/roads/limit.svg"),.75)
	var restriction := Model.plate(load("res://scenes/roads/no_stopping.svg"),.75)
	var lenses: Array[QuadMesh] = []
	for lane: int in 2:
		for color: Color in [Color("fa2813"),Color("ffab08"),Color("13ef90")]:
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://scenes/roads/lens.gdshader")
			mat.set_shader_parameter("tint",color)
			bulbs.append(mat)
			var face := QuadMesh.new()
			face.size = Vector2(.289,.289)
			face.material = mat
			lenses.append(face)
	for x: int in range(-200,201,100):
		for z: int in range(-200,201,100):
			for d: Vector3 in [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]:
				var right := d.cross(Vector3.UP)
				var base := Vector3(x,0,z)-d*10
				var pole := base+right*6.5
				var basis := Basis(right,Vector3.UP,-d)
				_place(head,pole,basis)
				_place(pedestrian,pole+basis*Vector3(-.6,2.12,.098),basis)
				for i: int in 3:
					_place(lenses[axis(d)*3+i],pole+basis*Vector3(0,3.65-.39*i,.432),basis)
				var approach := pole-d*22
				_place(stand,approach,basis)
				_place(speed if axis(d)==0 else restriction,approach+basis*Vector3(0,2.14,.121),basis)
				city.box(base-d*2+right*2.7+Vector3.UP*.039,right.abs()*5.2+d.abs()*.3+Vector3.UP*.01,Color("ddd9c9"))
				for j: int in range(-4,5):
					city.box(base+right*j+Vector3.UP*.037,right.abs()*.47+d.abs()*2.65+Vector3.UP*.006,Color("dedbca"))

func tick(dt: float, hour: float, player: Vector3) -> void:
	flashing = hour>=23 or hour<6
	phase = fmod(phase+dt,28)
	for i: int in bulbs.size():
		bulbs[i].set_shader_parameter("lit",aspect(i/3)==i%3)
	if int(phase)!=last_second:
		last_second = int(phase)
		var offset := player-crossing(player)
		if not flashing and offset.length()<17 and 2 in [aspect(0),aspect(1)]:
			sound.position = crossing(player)+Vector3(signf(offset.x)*6,2,signf(offset.z)*10)
			sound.stream = MotorAudio.sounds.get("tick")
			if sound.stream: sound.play()
