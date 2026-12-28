class_name Walker
extends CharacterBody3D

var camera := Camera3D.new()
var collider := CollisionShape3D.new()
var capsule := CapsuleShape3D.new()
var weapon: Weapon
var active := false
var sensitivity := 0.002

func _ready() -> void:
	collision_layer = 2
	collision_mask = 3
	capsule.radius = 0.34
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)
	camera.position.y = 1.65
	camera.fov = 76
	add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
	if active and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.screen_relative.x * sensitivity)
		camera.rotation.x = clampf(camera.rotation.x - event.screen_relative.y * sensitivity, -1.53, 1.53)

func _physics_process(delta: float) -> void:
	if not active:
		return
	var low := Input.is_action_pressed("crouch")
	if not low and capsule.height < 1.8:
		low = test_move(global_transform, Vector3.UP * 0.65)
	capsule.height = 1.15 if low else 1.8
	collider.position.y = capsule.height * 0.5
	camera.position.y = move_toward(camera.position.y, capsule.height - 0.15, delta * 5)
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var speed := 2.1 if low else (7.2 if Input.is_action_pressed("sprint") else 4.2)
	var motion := transform.basis * Vector3(input.x, 0, input.y) * speed
	velocity.x = motion.x
	velocity.z = motion.z
	if not is_on_floor():
		velocity.y -= 16.0 * delta
	elif not low and Input.is_action_just_pressed("jump"):
		velocity.y = 5.7
	move_and_slide()
	if weapon and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if Input.is_action_just_pressed("reload"):
			weapon.reload()
		if Input.is_action_just_pressed("fire"):
			weapon.try_fire(camera.global_position,-camera.global_basis.z,[get_rid()])

func equip_pistol() -> void:
	if weapon:
		return
	weapon = Weapon.new()
	weapon.data = load("res://resources/weapons/pistol.tres")
	weapon.position = Vector3(0.215,-0.215,-0.44)
	camera.add_child(weapon)
	weapon.fired.connect(_kick)

func restore_weapon(ammo: int) -> void:
	if weapon:
		camera.remove_child(weapon)
		weapon.queue_free()
		weapon = null
	if ammo >= 0:
		equip_pistol()
		weapon.ammo = mini(ammo,weapon.data.magazine_size)

func _kick() -> void:
	weapon.rotation.x = 0.2
	weapon.create_tween().tween_property(weapon,"rotation:x",0.0,0.12)
