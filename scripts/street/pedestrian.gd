class_name PedestrianRig
extends Node3D
## Шарниры собираются в локальных координатах, меши и покрытия общие для всей серии.

const BASE_SKIN := Color("dda17b")
const METAL := Color("26313e")
const INK := Color("101826")

static var materials: Dictionary[Color, StandardMaterial3D] = {}
static var meshes: Dictionary[String, PrimitiveMesh] = {}

var hips := Node3D.new()
var elbows: Array[Node3D] = []
var feet: Array[Node3D] = []
var torso := Node3D.new()
var head := Node3D.new()
var hands: Array[Node3D] = []
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var grip: Node3D
var detailed := Node3D.new()
var trim := METAL
var armed := false
var phase := 0.0

var fallen := false

var cadence := 1.0
var skin := BASE_SKIN

static func surface(tint: Color) -> StandardMaterial3D:
	if not materials.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.roughness = 0.84
		materials[tint] = mat
	return materials[tint]

func _piece(parent: Node3D, shape: String, at: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	if not meshes.has(shape):
		if shape == "box":
			meshes[shape] = BoxMesh.new()
		elif shape == "pod":
			var pod := SphereMesh.new()
			pod.radial_segments = 12
			pod.rings = 6
			meshes[shape] = pod
		else:
			var plate := CylinderMesh.new()
			plate.height = 1
			plate.top_radius = 0.5
			plate.bottom_radius = 0.34
			plate.radial_segments = 8
			meshes[shape] = plate
	var part := MeshInstance3D.new()
	part.mesh = meshes[shape]
	part.material_override = surface(tint)
	part.position = at
	part.scale = size
	parent.add_child(part)
	return part

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	parent.add_child(pivot)
	return pivot

func build(guard: bool, variant: int) -> void:
	armed = guard
	phase = variant*2.4
	cadence = 0.92+0.027*(variant%7)
	trim = Color("384750") if guard else [Color("783928"),Color("315751"),Color("89653a"),Color("445369"),Color("633544"),Color("5c564a"),Color("323634"),Color("41343b")][variant%8]
	skin = [BASE_SKIN,Color("ae7453"),Color("efbc96"),Color("c28b64")][variant%4]
	var scarf: Color = Color("773235") if guard else [Color("eab656"),Color("d4cbb5"),Color("79352c")][variant%3]
	add_child(detailed)
	detailed.add_child(hips)
	hips.position.y = 0.95
	hips.add_child(torso)
	torso.position.y = 0.09
	torso.add_child(head)
	head.position.y = 0.58
	_piece(hips,"pod",Vector3.ZERO,Vector3(0.45,0.28,0.34),METAL)
	if variant%4==2 and not guard:
		_piece(hips,"plate",Vector3.DOWN*0.07,Vector3(0.65,0.45,0.49),trim).rotation.x = PI
		for i: int in 4:
			_piece(torso,"pod",Vector3(-0.052,0.04+i*0.108,-0.203),Vector3(0.029,0.029,0.018),INK)
	# Объёмная стёганая куртка, планка и воротник.
	for i: int in 4:
		_piece(torso,"plate",Vector3(0,0.02+i*0.139,0),Vector3(0.50+0.019*(variant%4),0.205,0.4),trim)
	_piece(torso,"box",Vector3(0,0.23,-0.18),Vector3(0.024,0.6,0.035),INK)
	_piece(torso,"pod",Vector3.UP*0.47,Vector3(0.565,0.23,0.39),trim)
	_piece(torso,"pod",Vector3.UP*0.55,Vector3(0.37,0.19,0.36),scarf)
	if armed:
		_piece(torso,"box",Vector3(0,0.31,-0.16),Vector3(0.42,0.34,0.14),INK)
		for i: int in 3:
			_piece(torso,"box",Vector3((i-1)*0.13,0.21,-0.25),Vector3(0.11,0.17,0.065),METAL)
	else:
		_piece(torso,"box",Vector3(0.11,0.39,-0.204),Vector3(0.1,0.32,0.047),scarf)
		for side: int in [-1,1]:
			_piece(torso,"pod",Vector3(side*0.174,0.115,-0.157),Vector3(0.13,0.16,0.055),trim.darkened(0.13)).rotation.z = -side*0.45
			_piece(torso,"box",Vector3(side*0.175,0.145,-0.18),Vector3(0.114,0.012,0.015),INK).rotation.z = -side*0.45
		if variant%2:
			_piece(torso,"box",Vector3(0,0.27,-0.203),Vector3(0.047,0.817,0.021),Color("453029")).rotation.z = -0.59
			_piece(hips,"pod",Vector3(-0.239,0,0.028),Vector3(0.18,0.327,0.36),Color("57382b"))
	_face(variant,INK if armed else scarf)
	for side: int in [-1,1]:
		var arm := _joint(torso,Vector3(side*0.278,0.43,0))
		var elbow := _joint(arm,Vector3.DOWN*0.32)
		hands.append(arm)
		elbows.append(elbow)
		_piece(arm,"pod",Vector3.DOWN*0.12,Vector3(0.21,0.47,0.24),trim)
		_piece(elbow,"pod",Vector3.DOWN*0.135,Vector3(0.18,0.395,0.195),trim)
		_piece(elbow,"pod",Vector3.DOWN*0.335,Vector3(0.12,0.19,0.148),INK)
		_piece(elbow,"pod",Vector3(-side*0.034,-0.317,-0.061),Vector3(0.073,0.096,0.069),METAL)
		_piece(elbow,"plate",Vector3.DOWN*0.26,Vector3(0.166,0.06,0.17),METAL)
		var thigh := _joint(hips,Vector3(side*0.123,0,0))
		var knee := _joint(thigh,Vector3.DOWN*0.43)
		var foot := _joint(knee,Vector3.DOWN*0.42)
		legs.append(thigh)
		knees.append(knee)
		feet.append(foot)
		_piece(thigh,"plate",Vector3.DOWN*0.2,Vector3(0.24,0.49,0.29),METAL)
		_piece(knee,"plate",Vector3.DOWN*0.19,Vector3(0.207,0.46,0.24),METAL)
		_piece(foot,"pod",Vector3(0,-0.004,-0.056),Vector3(0.204,0.17,0.36),INK)
		_piece(foot,"plate",Vector3.UP*0.055,Vector3(0.196,0.194,0.224),INK)
		_piece(foot,"box",Vector3(0,-0.078,-0.056),Vector3(0.195,0.04,0.33),Color("392d28"))
	if armed:
		grip = _joint(elbows[1],Vector3(0,-0.36,0.07))
		grip.rotation.x = -1.57

func _face(variant: int, hat: Color) -> void:
	var hair: Color = [Color("49332a"),Color("815336"),Color("453f3c")][variant%3]
	_piece(head,"pod",Vector3.UP*0.126,Vector3(0.268,0.342,0.305),skin)
	_piece(head,"pod",Vector3(0,0.062,-0.04),Vector3(0.227,0.186,0.214),skin)
	if variant%3==0 and not armed:
		_piece(head,"pod",Vector3(0,0.017,0.105),Vector3(0.33,0.48,0.18),hair)
	elif variant%3==1:
		_piece(head,"pod",Vector3(0,0.021,-0.059),Vector3(0.218,0.127,0.18),hair)
		_piece(head,"pod",Vector3(0,0.064,-0.139),Vector3(0.119,0.026,0.039),hair)
	_piece(head,"pod",Vector3(0,0.14,0.065),Vector3(0.302,0.34,0.25),hair)
	_piece(head,"pod",Vector3(0,0.269,0),Vector3(0.316,0.219,0.338),hat)
	_piece(head,"plate",Vector3.UP*0.231,Vector3(0.332,0.067,0.359),hat)
	if armed:
		_piece(head,"box",Vector3(0,0.22,-0.17),Vector3(0.26,0.026,0.173),INK)
	_piece(head,"pod",Vector3(0,0.102,-0.15),Vector3(0.039,0.073,0.047),skin.darkened(0.09))
	_piece(head,"box",Vector3(0,0.048,-0.151),Vector3(0.085,0.013,0.017),Color("813f35"))
	for side: int in [-1,1]:
		if variant%4==0:
			_piece(head,"pod",Vector3(side*0.148,0.147,0.016),Vector3(0.063,0.193,0.16),hat)
		_piece(head,"pod",Vector3(side*0.068,0.098,-0.113),Vector3(0.078,0.052,0.04),skin.lerp(Color("b3685d"),0.26))
		_piece(head,"pod",Vector3(side*0.139,0.119,0),Vector3(0.051,0.088,0.06),skin)
		_piece(head,"pod",Vector3(side*0.052,0.139,-0.139),Vector3(0.047,0.019,0.014),Color("e5d5c6"))
		_piece(head,"pod",Vector3(side*0.052,0.139,-0.145),Vector3(0.018,0.02,0.013),INK)
		if variant%3==0 and not armed:
			_piece(head,"pod",Vector3(side*0.121,0.058,0),Vector3(0.074,0.317,0.167),hair)
		if variant%5==1:
			_piece(head,"box",Vector3(side*0.055,0.155,-0.16),Vector3(0.107,0.009,0.01),INK)
			_piece(head,"box",Vector3(side*0.104,0.136,-0.16),Vector3(0.009,0.046,0.01),INK)
		_piece(head,"box",Vector3(side*0.056,0.173,-0.138),Vector3(0.066,0.012,0.022),hair).rotation.z = side*(variant%3-1)*0.105

func animate(delta: float, speed: float, aiming: bool) -> void:
	if fallen:
		return
	phase += delta*cadence*(2.1+minf(9.8,3.6*speed))
	var stride := minf(1,speed*0.72)
	hips.position.x = 0.018*sin(phase)*stride
	hips.rotation.y = -0.07*sin(phase)*stride
	hips.position.y = 0.95-absf(cos(phase))*stride*0.032
	torso.rotation = Vector3(-stride*0.08,sin(phase)*stride*0.1,sin(phase)*0.035*stride)
	torso.position.y = 0.09+sin(phase)*0.01
	head.rotation = Vector3(sin(phase)*0.028,sin(phase*0.45)*0.22 if not aiming else 0.0,0)
	for i: int in 2:
		hands[i].rotation.z = 0
		elbows[i].rotation.z = 0
		var t := phase+i*PI
		legs[i].rotation.x = sin(t)*0.61*stride
		knees[i].rotation.x = -maxf(0,cos(t))*stride*0.72
		feet[i].rotation.x = -0.75*(legs[i].rotation.x+knees[i].rotation.x)
		hands[i].rotation.x = -sin(t)*stride*0.44
		elbows[i].rotation.x = 0.23+0.17*stride
		if armed:
			hands[i].rotation = Vector3(0.94 if aiming else 0.48,0.25 if i else -0.64,0)
			elbows[i].rotation.x = 0.83 if aiming else 1.01

func react(helping: bool, fleeing: bool, striking: bool) -> void:
	if helping:
		hips.position.y = 0.55
		torso.rotation.x = -0.65
		head.rotation.x = -0.55
		for i: int in 2:
			legs[i].rotation.x = 1.38 if i else 0.23
			knees[i].rotation.x = -1.55
			hands[i].rotation.x = 0.98
			elbows[i].rotation.x = 0.33+sin(phase*4)*0.1
	elif fleeing:
		torso.rotation.x = -0.29
		for i: int in 2:
			elbows[i].rotation.x = 1.1
			hands[i].rotation.x *= 1.6
	elif striking:
		torso.rotation.y = -0.31
		hands[0].rotation.x = 0.56
		elbows[0].rotation.x = 1.8
		hands[1].rotation.x = 1.45
		elbows[1].rotation.x = 0.16
