class_name RoadSignals
extends Node3D

var phase := 0.0
var flashing := false
var bulbs: Array[StandardMaterial3D] = []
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

func build(city: District) -> void:
	add_child(sound)
	sound.max_distance = 21
	sound.volume_db = -16
	for lane: int in 2:
		for color: Color in [Color("fa3623"),Color("ffae28"),Color("55e595")]:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = color*.15
			mat.emission = color
			bulbs.append(mat)
	for x: int in range(-200,201,100):
		for z: int in range(-200,201,100):
			for d: Vector3 in [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]:
				var right := d.cross(Vector3.UP)
				var base := Vector3(x,0,z)-d*10
				var pole := base+right*5.85
				city.box(pole+Vector3.UP*1.62,Vector3(.09,3.24,.09),Color("495154"))
				city.box(pole+Vector3.UP*3,Vector3(.47,1.22,.47),Color("22282a"))
				city.box(base-d*2+right*2.7+Vector3.UP*.039,right.abs()*5.2+d.abs()*.3+Vector3.UP*.01,Color("ddd9c9"))
				for i: int in 3:
					var bulb := MeshInstance3D.new()
					var lens := CylinderMesh.new()
					lens.top_radius = .148
					lens.bottom_radius = .148
					lens.height = .04
					lens.radial_segments = 12
					bulb.mesh = lens
					bulb.material_override = bulbs[axis(d)*3+i]
					bulb.position = pole-d*.25+Vector3.UP*(3.38-i*.38)
					bulb.rotation = Vector3(PI/2,atan2(d.x,d.z),0)
					bulb.visibility_range_end = 78
					bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(bulb)
				var sign := Label3D.new()
				sign.position = pole+Vector3.UP*1.91-d*.14
				sign.rotation.y = atan2(-d.x,-d.z)
				sign.text = " 60 "
				sign.font_size = 47
				sign.outline_size = 14
				sign.outline_modulate = Color("a11b15")
				sign.pixel_size = .006
				sign.visibility_range_end = 40
				add_child(sign)
				for j: int in range(-4,5):
					city.box(base+right*j+Vector3.UP*.037,right.abs()*.47+d.abs()*2.65+Vector3.UP*.006,Color("dedbca"))

func tick(dt: float, hour: float, player: Vector3) -> void:
	flashing = hour>=23 or hour<6
	phase = fmod(phase+dt,28)
	for i: int in bulbs.size():
		bulbs[i].emission_enabled = aspect(i/3)==i%3
	if int(phase)!=last_second:
		last_second = int(phase)
		var offset := player-crossing(player)
		if not flashing and offset.length()<17 and 2 in [aspect(0),aspect(1)]:
			sound.position = crossing(player)+Vector3(signf(offset.x)*6,2,signf(offset.z)*10)
			sound.stream = MotorAudio.sounds.get("tick")
			if sound.stream: sound.play()
