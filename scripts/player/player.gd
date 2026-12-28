class_name Player
extends CharacterBody3D
## Minimal first-person controller, only enough to try the shooting.

const SPEED: float = 4.5
const JUMP_VELOCITY: float = 4.0
const MOUSE_SENSITIVITY: float = 0.002

@onready var _camera: Camera3D = $Camera
@onready var _weapon: Weapon = $Camera/Weapon
@onready var _ammo_label: Label = $Hud/Ammo


func _ready() -> void:
	_weapon.ammo_changed.connect(_on_ammo_changed)
	_weapon.fired.connect(_on_fired)
	_on_ammo_changed(_weapon.ammo, _weapon.data.magazine_size)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-motion.relative.x * MOUSE_SENSITIVITY)
		_camera.rotation.x = clampf(
				_camera.rotation.x - motion.relative.y * MOUSE_SENSITIVITY, -1.5, 1.5)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.is_pressed() \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY
	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move: Vector3 = global_basis * Vector3(input.x, 0.0, input.y)
	velocity.x = move.x * SPEED
	velocity.z = move.z * SPEED
	move_and_slide()
	_handle_weapon()


func _handle_weapon() -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if Input.is_action_just_pressed("reload"):
		_weapon.reload()
	var wants_fire: bool = Input.is_action_pressed("fire") if _weapon.data.automatic \
			else Input.is_action_just_pressed("fire")
	if wants_fire:
		_weapon.try_fire(_camera.global_position, -_camera.global_basis.z, [get_rid()])


func _on_ammo_changed(ammo: int, magazine_size: int) -> void:
	_ammo_label.text = "%s  %d / %d" % [_weapon.data.display_name, ammo, magazine_size]


func _on_fired() -> void:
	# Simple recoil kick of the weapon model.
	_weapon.rotation.x = 0.2
	create_tween().tween_property(_weapon, "rotation:x", 0.0, 0.12)
