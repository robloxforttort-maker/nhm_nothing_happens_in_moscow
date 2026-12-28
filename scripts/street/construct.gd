class_name Construct
extends Node3D
## Шарниры собираются в локальных координатах, меши и покрытия общие для всей серии.

const SHELL := Color("f0e2c8")
const METAL := Color("26313e")
const INK := Color("101826")
const BLUE := Color("51ffe4")
const RED := Color("ff513b")
static var materials: Dictionary[Color, StandardMaterial3D] = {}
static var meshes: Dictionary[String, PrimitiveMesh] = {}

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
var flinch := 0.0
var fallen := false

static func surface(tint: Color) -> StandardMaterial3D:
	if not materials.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.metallic = 0.42 if tint == METAL else 0.12
		mat.roughness = 0.36
		if tint == BLUE or tint == RED:
			mat.emission_enabled = true
			mat.emission = tint
			mat.emission_energy_multiplier = 2.4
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

func build(guard: bool, variant: int) -> void:
	armed = guard
	var shell := METAL if guard else SHELL
	trim = Color("b13c28") if guard else [Color("138580"),Color("d17728"),Color("495b99")][variant%3]
	var light := RED if guard else BLUE
	phase = variant * 2.4
	add_child(detailed)
	detailed.add_child(torso)
	torso.position.y = 1.08
	torso.add_child(head)
	head.position.y = 0.69
	_piece(torso,"pod",Vector3.ZERO,Vector3(0.41,0.28,0.32),INK)
	_piece(torso,"plate",Vector3(0,0.26,0),Vector3(0.61,0.52,0.37),shell)
	_piece(torso,"plate",Vector3(0,0.48,0),Vector3(0.65,0.13,0.42),trim)
	_piece(torso,"box",Vector3(0,0.31,-0.171),Vector3(0.19,0.07,0.035),INK)
	_piece(torso,"box",Vector3(0,0.31,-0.192),Vector3(0.13,0.028,0.02),light)
	_piece(head,"pod",Vector3(0,0.04,0),Vector3(0.46,0.43,0.44),shell)
	_piece(head,"pod",Vector3(0,0.04,-0.112),Vector3(0.43,0.32,0.32),INK)
	_piece(head,"box",Vector3(0,0.048,-0.27),Vector3(0.23,0.04,0.026),light)
	for side: int in [-1,1]:
		var fin := _piece(head,"plate",Vector3(0.206*side,0.16,0.04),Vector3(0.09,0.32,0.14),trim)
		fin.rotation.z = -side * 0.32
		var arm := Node3D.new()
		torso.add_child(arm)
		arm.position = Vector3(side*0.335,0.42,0)
		hands.append(arm)
		_piece(arm,"pod",Vector3.ZERO,Vector3(0.24,0.24,0.25),trim)
		_piece(arm,"box",Vector3.DOWN*0.22,Vector3(0.095,0.41,0.11),INK)
		_piece(arm,"plate",Vector3.DOWN*0.55,Vector3(0.18,0.38,0.18),shell)
		_piece(arm,"pod",Vector3.DOWN*0.77,Vector3(0.16,0.18,0.16),METAL)
		var thigh := Node3D.new()
		detailed.add_child(thigh)
		thigh.position = Vector3(0.147*side,1.04,0)
		legs.append(thigh)
		_piece(thigh,"plate",Vector3.DOWN*0.236,Vector3(0.215,0.48,0.24),shell)
		var knee := Node3D.new()
		thigh.add_child(knee)
		knee.position.y = -0.46
		knees.append(knee)
		_piece(knee,"pod",Vector3.ZERO,Vector3(0.206,0.20,0.21),INK)
		_piece(knee,"plate",Vector3.DOWN*0.265,Vector3(0.185,0.42,0.19),trim)
		_piece(knee,"box",Vector3(0,-0.5,-0.053),Vector3(0.19,0.15,0.32),METAL)
	if armed:
		_piece(torso,"plate",Vector3(0,0.19,0.01),Vector3(0.66,0.31,0.41),Color("485569"))
		grip = Node3D.new()
		torso.add_child(grip)
		grip.position = Vector3(0.18,0.42,-0.83)

func animate(delta: float, speed: float, aiming: bool) -> void:
	if fallen:
		return
	phase += delta * (2.1 + 3.6 * speed)
	flinch = move_toward(flinch,0,delta*5)
	var stride := minf(1.0,speed*0.62)
	torso.position.y = 1.08 + sin(phase)*0.019 + absf(cos(phase))*stride*0.036
	torso.rotation.x = flinch*0.4 - stride*0.07
	head.rotation.y = sin(phase*0.49)*0.18 if not aiming else 0.0
	for i: int in 2:
		var swing := phase+i*PI
		legs[i].rotation.x = sin(swing)*0.48*stride
		knees[i].rotation.x = -maxf(0.0,cos(swing))*stride*0.6
		hands[i].rotation.x = -legs[i].rotation.x
		if armed:
			hands[i].rotation.x = 1.55 if i == 1 else 1.34
			hands[i].rotation.y = 0.18 if i == 1 else -0.61

func fall() -> void:
	fallen = true
	# Корпус наклоняется целиком вокруг опоры у ступней.
	var tween := create_tween().set_parallel()
	tween.tween_property(self,"rotation:x",-PI/2,0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self,"position:y",0.36,0.62)
	tween.chain().tween_interval(4)
	tween.chain().tween_property(self,"position:y",-0.7,1.3)
