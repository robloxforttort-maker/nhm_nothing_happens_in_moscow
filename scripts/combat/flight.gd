extends Node3D
const RULES := preload("res://resources/response.tres")
var gun: Node3D
var direction: Vector3
var remaining: float
var ignored: Array[RID]
var tracer: MeshInstance3D

func launch(source: Node3D, origin: Vector3, aim: Vector3, skip: Array[RID]) -> void:
	gun = source
	gun.add_child(self)
	top_level = true
	global_position = origin
	direction = aim
	remaining = gun.data.max_range
	ignored = skip.duplicate()
	tracer = ServiceArt.block(self,Vector3.ZERO,Vector3(.013,.013,.62),"ffa862")
	tracer.material_override = tracer.material_override.duplicate()
	tracer.material_override.emission_enabled = true
	tracer.material_override.emission = Color("ffd79e")
	tracer.look_at(origin+aim,Vector3.RIGHT if absf(aim.y)>.98 else Vector3.UP)
	var shell := RigidBody3D.new()
	add_child(shell)
	shell.position = gun.global_position-origin
	shell.collision_layer = 0
	shell.linear_velocity = gun.global_basis.x*1.3+Vector3.UP*1.8
	shell.angular_velocity = Vector3(8,6,3)
	ServiceArt.block(shell,Vector3.ZERO,Vector3(.012,.027,.012),"bb9557")
	shell.reparent(gun.get_parent().get_parent(),true)
	shell.create_tween().tween_interval(.62).finished.connect(shell.queue_free)
	var flash := OmniLight3D.new()
	gun.add_child(flash)
	flash.position.z = -.55 if gun.data.automatic else -.18
	flash.light_color = Color("ffb463")
	flash.light_energy = 3.
	flash.omni_range = 2.
	flash.create_tween().tween_interval(.047).finished.connect(flash.queue_free)

func _physics_process(delta: float) -> void:
	var step := minf(remaining,RULES.flight_speed*delta)
	if gun._cast_bullet(global_position,direction,ignored,step):
		queue_free()
		return
	global_position += direction*step
	remaining -= step
	if remaining<=0: queue_free()
