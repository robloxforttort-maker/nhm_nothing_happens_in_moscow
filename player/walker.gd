class_name Walker
extends CharacterBody3D

var collapse := preload("res://player/collapse.gd").new()
var camera := Camera3D.new()
var collider := CollisionShape3D.new()
var capsule := CapsuleShape3D.new()
var weapon: Weapon
var arms: Dictionary[int,Weapon] = {}
var choosing := false
var slot := 0
var fists := preload("res://player/brawl.gd").new()
var attention := Attention.new()
var snow_speed := 1.0
var pose := GunPose.new()
var carried: StreetActor
var running := false
var health := HealthComponent.new()
var target := Hitbox.new()
var vehicle_target: Node3D
var hurt_shape := CollisionShape3D.new()
var active := false:
	set(value):
		active = value
		if weapon:
			weapon.set_physics_process(active)
			if not active:
				weapon.aiming = false
		if not active:
			camera.fov = 76
var sensitivity := 0.002

func _ready() -> void:
	add_child(collapse)
	collision_layer = 2
	collision_mask = 3 | 8
	capsule.radius = 0.34
	capsule.height = 1.8
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)
	camera.position.y = 1.65
	camera.fov = 76
	add_child(camera)
	camera.add_child(fists)
	# Тот же приёмник урона, что у НПС. Нижний порог отключает промежуточное падение.
	health.incapacitation_health = 0
	health.bleed_per_damage = 0
	add_child(health)
	target.health = health
	target.part = HealthComponent.Part.TORSO
	target.collision_layer = 4
	target.collision_mask = 0
	hurt_shape.shape = capsule
	hurt_shape.position = collider.position
	target.add_child(hurt_shape)
	add_child(target)
	get_node("/root/GameManager").register_player(self)

func _unhandled_input(event: InputEvent) -> void:
	if active and not choosing and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if weapon and event.alt_pressed and not weapon.blocked:
			pose.move(event.screen_relative*sensitivity)
			return
		rotate_y(-event.screen_relative.x * sensitivity)
		camera.rotation.x = clampf(camera.rotation.x - event.screen_relative.y * sensitivity, -1.53, 1.53)

func _physics_process(delta: float) -> void:
	if collapse.body or active: collapse.advance(delta,self)
	fists.visible = active and not weapon and not choosing and not collapse.body and not is_instance_valid(carried)
	fists.update(self,delta)
	health.blocking = fists.blocking
	if not active or collapse.body or choosing:
		return
	var low := Input.is_action_pressed("crouch")
	if not low and capsule.height < 1.8:
		low = test_move(global_transform, Vector3.UP * 0.65)
	capsule.height = 1.15 if low else 1.8
	collider.position.y = capsule.height * 0.5
	hurt_shape.position = collider.position
	camera.position.y = move_toward(camera.position.y, capsule.height - 0.15, delta * 5)
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var speed := 2.1 if low else (7.2 if Input.is_action_pressed("sprint") else 4.2)
	if is_instance_valid(carried):
		speed = 1.65
		var chest := carried.rig.torso.get_parent() as RigidBody3D
		chest.linear_velocity = (camera.to_global(Vector3(.26,-.45,-.78))-chest.global_position).limit_length(1.)*12
	speed *= snow_speed
	var motion := transform.basis * Vector3(input.x, 0, input.y) * speed
	velocity.x = motion.x
	velocity.z = motion.z
	if not is_on_floor():
		velocity.y -= 16.0 * delta
	elif not low and Input.is_action_just_pressed("jump"):
		velocity.y = 5.7
	move_and_slide()
	if weapon:
		running = speed>5 and input.length_squared()>0
		weapon.blocked = running or pose.near_wall(camera)
		weapon.motion_spread = motion.length()*0.09 + absf(pose.recoil)*3
	if weapon and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		weapon.aiming = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not weapon.reloading and not weapon.blocked
		camera.fov = move_toward(camera.fov,53.0 if weapon.aiming else 76.0,delta*155)
		pose.update(weapon,delta,motion.length(),Input.is_key_pressed(KEY_ALT))
		attention.update(self,delta)
		if Input.is_action_just_pressed("reload"):
			weapon.reload()
		if Input.is_action_just_pressed("fire") or (weapon.data.automatic and Input.is_action_pressed("fire")):
			weapon.try_fire(camera.global_position,pose.direction(camera),[get_rid(),target.get_rid()])

func assist() -> bool:
	if is_instance_valid(carried):
		carried.carried = false
		carried = null
		return true
	for group: String in ["street","staff","officers"]:
		for person: StreetActor in get_tree().get_nodes_in_group(group):
			if person.mode!=StreetActor.Mode.DOWN or person.rig.hips.global_position.distance_to(position)>2: continue
			if weapon: return false
			person.carried = true
			carried = person
			return true
	return false

func grant(id: int) -> void:
	if arms.has(id): return
	var gun: Weapon = get_node("/root/WeaponManager").pistol(self,camera,Vector3(.215,-.215,-.44),false)
	if id==2:
		gun.equip(load("res://resources/weapons/rifle.tres").duplicate())
		gun.reserve = 90
	gun.fired.connect(_kick)
	gun.hide()
	gun.set_physics_process(false)
	arms[id] = gun

func select_slot(id: int) -> void:
	if id!=0 and (not arms.has(id) or is_instance_valid(carried)): return
	if weapon:
		weapon.hide()
		weapon.aiming = false
		weapon.set_physics_process(false)
	slot = id
	weapon = arms.get(id)
	camera.fov = 76
	pose = GunPose.new()
	if weapon:
		weapon.show()
		weapon.set_physics_process(active)

func restore_weapon(ammo: int) -> void:
	select_slot(0)
	for gun: Weapon in arms.values():
		if is_instance_valid(gun): gun.queue_free()
	arms.clear()
	if ammo>=0:
		grant(1)
		arms[1].ammo = mini(ammo,arms[1].data.magazine_size)

func _kick() -> void:
	camera.rotation.x = minf(1.53,camera.rotation.x + (0.009 if weapon.aiming else 0.024))
	pose.lift += 2.4 if weapon.aiming else 4.8
