extends Node3D

const RULES := preload("res://resources/response.tres")
var body: PedestrianRig
var eye := Camera3D.new()
var remaining := 0.
var immune := 0.
var rising := 0.
var dead := false
var origin: Transform3D

func _ready() -> void:
	add_child(eye)
	eye.near = .035

func begin(player: CharacterBody3D, lethal: bool) -> void:
	if body:
		dead = dead or lethal
		return
	dead = lethal
	if is_instance_valid(player.carried): player.assist()
	remaining = RULES.fall_time
	player.active = false
	body = PedestrianRig.new()
	add_child(body)
	body.build(false,5)
	Occupation.dress(body,Occupation.Role.CLERK)
	body.head.hide()
	eye.global_transform = get_viewport().get_camera_3d().global_transform
	eye.make_current()
	StreetRagdoll.drop(body,DamageInfo.new(0,player.position,-player.basis.z),player.velocity)
	player.velocity = Vector3.ZERO

func advance(dt: float, player: CharacterBody3D) -> void:
	immune = maxf(0,immune-dt)
	if not body: return
	if remaining>0 or dead:
		eye.global_position = eye.global_position.lerp(body.head.global_position+Vector3.UP*.175,1.-exp(-dt*18.))
		eye.rotation.z = lerp_angle(eye.rotation.z,body.head.rotation.z+1.04,dt*4)
		if dead: return
		remaining -= dt
		if remaining<=.0001:
			remaining = 0
			origin = eye.global_transform
			rising = .62
			body.hide()
	else:
		rising = maxf(0,rising-dt)
		eye.global_transform = origin.interpolate_with(player.camera.global_transform,smoothstep(0,.62,.62-rising))
		if rising<=0:
			reset()
			immune = RULES.immunity
			player.camera.make_current()
			player.active = true

func reset() -> void:
	if body: body.queue_free()
	body = null
	dead = false
	immune = 0
	remaining = 0
	rising = 0
