class_name StreetActor
extends CharacterBody3D
@onready var session: SessionEvents = get_node("/root/GameManager")

enum Mode { PATROL, CHASE, FIRE, COVER, DOWN, DEAD }

@export var armed := false
@onready var rig: PedestrianRig = $Pedestrian
@onready var health: HealthComponent = $Health
var serial := 0
var zones: Array[Hitbox] = []
var stagger := 0.0
var cry_delay := 0.0
var route := PackedVector3Array()
var waypoint := 1
var shelter := Vector3.ZERO
var weapon: Weapon
var ignore: Array[RID] = []
var mode := Mode.PATROL
var _wait := 0.0
var _stuck := 0.0
var _cooldown := 1.1
var _cover_left := 0.0
var _alert := 0.0
var _old_hp := 100.0
var _visible_target := false
var _think := 0.0
var _far_time := 0.0

func _ready() -> void:
	add_to_group("street")
	rig.build(armed,serial)
	if route.is_empty():
		route = PackedVector3Array([position,position+Vector3.FORWARD*5])
	ignore.append(get_rid())
	_zone(rig.head,HealthComponent.Part.HEAD,0.15,Vector3(0.33,0.39,0.36))
	_zone(rig.torso,HealthComponent.Part.TORSO,0.22,Vector3(0.53,0.70,0.41))
	for i: int in 2:
		_zone(rig.legs[i],HealthComponent.Part.LEG,-0.21,Vector3(0.235,0.43,0.27))
		_zone(rig.knees[i],HealthComponent.Part.LEG,-0.24,Vector3(0.2,0.51,0.24))
		_zone(rig.hands[i],HealthComponent.Part.ARM,-0.15,Vector3(0.17,0.32,0.19))
		_zone(rig.elbows[i],HealthComponent.Part.ARM,-0.18,Vector3(0.15,0.38,0.17))
	if armed:
		health.torso_multiplier = 0.68
		weapon = get_node("/root/WeaponManager").pistol(self,rig.grip,Vector3.ZERO,true)
	health.set_physics_process(false)
	health.damaged.connect(_damaged)
	_think = 0.01 * (serial % 14)
	_cooldown += 0.1 * (serial % 5)

func _zone(bone: Node3D, part: HealthComponent.Part, height: float, size: Vector3) -> void:
	var area := Hitbox.new()
	area.part = part
	area.health = health
	area.collision_layer = 4
	area.collision_mask = 0
	area.position.y = height
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	area.add_child(collision)
	bone.add_child(area)
	zones.append(area)
	ignore.append(area.get_rid())

func _damaged(part: HealthComponent.Part, info: DamageInfo) -> void:
	if mode == Mode.DEAD:
		return
	var sound := "armor" if armed and part == HealthComponent.Part.TORSO else "body"
	get_node("/root/SoundManager").play_at("head" if part == HealthComponent.Part.HEAD else sound,info.position)
	if sound != "armor":
		BloodEffects.spawn_burst(get_parent(),info.position,-info.direction)
	if cry_delay <= 0:
		get_node("/root/SoundManager").play_at("cry",info.position)
		cry_delay = 0.85
	rig.flinch = 1
	_alert = 7.0
	_wait = 0
	if info.source == session.player:
		session.hit_confirmed.emit(info.position,_old_hp-health.health,health.health <= 0)
	_old_hp = health.health
	var leg_hit := part == HealthComponent.Part.LEG
	if health.health <= 0 or (leg_hit and rig.hurt_side != 0):
		if not rig.fallen:
			set_physics_process(false)
			collision_layer = 0
			mode = Mode.DOWN
			if weapon:
				weapon.set_physics_process(false)
			StreetRagdoll.drop(rig,info,velocity)
			create_tween().tween_interval(12).finished.connect(queue_free)
		if health.health <= 0:
			mode = Mode.DEAD
			for area: Hitbox in zones:
				area.collision_layer = 0
	elif leg_hit:
		rig.hurt_side = -1 if to_local(info.position).x < 0 else 1
		stagger = 1.2
		velocity = Vector3.ZERO
	elif armed and health.health < 60 and _cover_left <= 0:
		_cover_left = 4.0

func set_distance(meters: float) -> void:
	if rig.fallen:
		return
	visible = meters < 130
	rig.detailed.visible = meters < 42
	set_physics_process(meters < 82)
	if weapon:
		weapon.set_physics_process(meters < 82)

func has_sight(point: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*1.44,point,1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _process(delta: float) -> void:
	cry_delay = maxf(0,cry_delay-delta)

func _physics_process(delta: float) -> void:
	var actor := session.player
	if not actor or not session.in_play:
		return
	if stagger > 0:
		stagger -= delta
		rig.animate(delta,0,false)
		return
	var distance := global_position.distance_to(actor.global_position)
	# На дальней дистанции обновляем шаги одной группой, без покадровой анимации.
	if distance > 42:
		_far_time += delta
		if _far_time < 0.2:
			return
	if _far_time > 0:
		delta = _far_time
	_far_time = 0
	_wait = maxf(0,_wait-delta)
	_alert = maxf(0,_alert-delta)
	_cooldown -= delta
	var goal := route[waypoint]
	var speed := 1.1 + (serial%4)*0.13
	mode = Mode.PATROL
	if armed and distance < 35:
		_think -= delta
		var aim := actor.global_position + Vector3.UP*actor.capsule.height*0.65
		if _think <= 0:
			_think = 0.14
			_visible_target = has_sight(aim)
		if distance < 17 and _visible_target:
			_alert = 5.0
		if _alert > 0:
			_wait = 0
			goal = actor.global_position
			mode = Mode.CHASE
			speed = 2.9
			if _cover_left > 0:
				_cover_left -= delta
				mode = Mode.COVER
				goal = _behind_cover(actor.global_position)
			elif distance < 13 and _visible_target:
				mode = Mode.FIRE
				speed = 0
				if _cooldown <= 0 and has_sight(aim):
					var from := global_position + Vector3.UP*1.44
					weapon.try_fire(from,from.direction_to(aim),ignore)
					_cooldown = 1.28
	if mode == Mode.PATROL and (position.distance_to(goal)<0.36 or _stuck>1.0):
		waypoint = (waypoint+1)%route.size()
		_wait = 0.9 + serial%3
		_stuck = 0
	var direction := (goal-global_position).slide(Vector3.UP)
	if _wait>0 or direction.length()<0.2:
		speed = 0
	else:
		rotation.y = lerp_angle(rotation.y,atan2(-direction.x,-direction.z),minf(1,delta*10))
	velocity = direction.normalized()*speed
	if rig.hurt_side != 0:
		velocity *= 0.29
		speed *= 0.29
	if distance > 42:
		move_and_collide(velocity*delta)
	else:
		move_and_slide()
		rig.animate(delta,speed,mode == Mode.FIRE)
	_stuck = _stuck+delta if speed>0 and get_position_delta().length()<0.002 else 0.0

func _behind_cover(enemy: Vector3) -> Vector3:
	# Точка за бетонным блоком и обход ближайшего угла при перекрытом пути.
	var away := (shelter-enemy).slide(Vector3.UP).normalized()
	var destination := shelter + away*2.2
	if has_sight(destination+Vector3.UP*1.4):
		return destination
	var side := away.cross(Vector3.UP)
	return shelter + side * (2.35 if side.dot(position-shelter)>0 else -2.35)
