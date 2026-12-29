class_name DamageInfo
extends RefCounted
## One hit. Any damage source (bullet, melee, explosion) can create it.

var source: Node3D
var kind := "pistol"
var absorbed := false
var amount: float
var position: Vector3
var direction: Vector3


func _init(p_amount: float, p_position: Vector3, p_direction: Vector3) -> void:
	amount = p_amount
	position = p_position
	direction = p_direction
