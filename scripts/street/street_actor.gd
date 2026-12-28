class_name StreetActor
extends CharacterBody3D
@onready var session: SessionEvents = get_node("/root/GameManager")

enum Mode { PATROL, CHASE, FIRE, COVER, DEAD }

@export var armed := false
@onready var rig: Construct = $Construct
@onready var health: HealthComponent = $Health
var serial := 0
var title := ""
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
	title = ("Страж" if armed else "Искра") + " %02d" % serial
	rig.build(armed,serial)
	if route.is_empty():
		route = PackedVector3Array([position,position+Vector3.FORWARD*5])
	ignore.append(get_rid())
	_zone(HealthComponent.Part.HEAD,1.81,Vector3(0.48,0.44,0.53))
	_zone(HealthComponent.Part.TORSO,1.27,Vector3(0.66,0.64,0.42))
	_zone(HealthComponent.Part.LEG,0.47,Vector3(0.48,0.94,0.32))
	if armed:
		health.torso_multiplier = 0.68
		weapon = get_node("/root/WeaponManager").pistol(self,rig.grip,Vector3.ZERO,true)
	health.set_physics_process(false)
	health.damaged.connect(_damaged)
	_think = 0.01 * (serial % 14)
	_cooldown += 0.1 * (serial % 5)

func _zone(part: HealthComponent.Part, height: float, size: Vector3) -> void:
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
	add_child(area)
	ignore.append(area.get_rid())

func _damaged(part: HealthComponent.Part, info: DamageInfo) -> void:
	if mode == Mode.DEAD:
		return
	var sound := "armor" if armed and part == HealthComponent.Part.TORSO else "body"
	get_node("/root/SoundManager").play_at("head" if part == HealthComponent.Part.HEAD else sound,info.position)
	rig.flinch = 1
	_alert = 7.0
	_wait = 0
	if info.source == session.player:
		session.hit_confirmed.emit(info.position,_old_hp-health.health,health.health <= 0)
	_old_hp = health.health
	if health.health <= 0:
		mode = Mode.DEAD
		set_physics_process(false)
		collision_layer = 0
		for child: Node in get_children():
			if child is Hitbox:
				child.collision_layer = 0
		rig.detailed.visible = true
		rig.fall()
		create_tween().tween_interval(6.1).finished.connect(queue_free)
	elif armed and health.health < 60 and _cover_left <= 0:
		_cover_left = 4.0

func set_distance(meters: float) -> void:
	if mode == Mode.DEAD:
		return
	visible = meters < 130
	rig.detailed.visible = meters < 42
	set_physics_process(meters < 82)
	if weapon:
		weapon.set_physics_process(meters < 82)

func has_sight(point: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*1.44,point,1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _physics_process(delta: float) -> void:
	var actor := session.player
	if not actor or not session.in_play:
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
