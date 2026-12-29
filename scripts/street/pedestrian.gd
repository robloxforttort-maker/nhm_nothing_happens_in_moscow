class_name PedestrianRig
extends Node3D
## Шарниры собираются в локальных координатах, меши и покрытия общие для всей серии.

const BASE_SKIN := Color("dda17b")
const METAL := Color("26313e")
static var materials: Dictionary[Color, StandardMaterial3D] = {}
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
var outfit := RigBatch.new()
var serial := 0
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

func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	parent.add_child(pivot)
	return pivot

func build(guard: bool, variant: int) -> void:
	serial = variant
	armed = guard
	phase = variant*2.4
	cadence = 0.92+0.027*(variant%7)
	add_child(detailed)
	detailed.add_child(hips)
	hips.position.y = 0.95
	hips.add_child(torso)
	torso.position.y = 0.09
	torso.add_child(head)
	head.position.y = 0.58
	for side: int in [-1,1]:
		var arm := _joint(torso,Vector3(side*0.278,0.43,0))
		var elbow := _joint(arm,Vector3.DOWN*0.32)
		hands.append(arm)
		elbows.append(elbow)
		var thigh := _joint(hips,Vector3(side*0.123,0,0))
		var knee := _joint(thigh,Vector3.DOWN*0.43)
		var foot := _joint(knee,Vector3.DOWN*0.42)
		legs.append(thigh)
		knees.append(knee)
		feet.append(foot)
	if armed:
		grip = _joint(elbows[1],Vector3(0,-0.36,0.07))
		grip.rotation.x = -1.57

func animate(delta: float, speed: float, aiming: bool) -> void:
	if fallen:
		return
	phase += delta*cadence*(2.1+minf(9.8,3.6*speed))
	var stride := minf(1,speed*0.72)
	if outfit.coat:
		outfit.coat.set_shader_parameter("hem_swing",.59*sin(phase)*stride)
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
