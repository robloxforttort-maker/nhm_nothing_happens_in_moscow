class_name StreetActor
extends CharacterBody3D
@onready var session: SessionEvents = get_node("/root/GameManager")

enum Mode { PATROL, CHASE, FIRE, COVER, FLEE, HELP, DEFEND, SURRENDER, FREEZE, DOWN, DEAD }

@export var armed := false
@onready var rig: PedestrianRig = $Pedestrian
@onready var health: HealthComponent = $Health
var job := Occupation.Role.RESIDENT
var employee := false
var assignment: Callable
var _fear := 0.0
var _response := 0
var _strike := 0.0
var reduced := false
var serial := 0
var steering := StreetSteering.new()
var recovery := ProneMotion.new()
var carried := false
var separate := 0.
var stagger := 0.
var attending := 0.0
var _refuge := Vector3.ZERO
var zones: Array[Hitbox] = []
var _reaction := 0.0
var _shout := 0.0
var _patient: StreetActor
var _aid := 0.0
var _danger := Vector3.ZERO
var _drip := 0.8
var _stable := 0.0
var _pool: MeshInstance3D
var route := PackedVector3Array()
var waypoint := 1
var shelter := Vector3.ZERO
var weapon: Weapon
var ignore: Array[RID] = []
var mode := Mode.PATROL
var road_signals: RoadSignals
var yielding_until := 0.0
var curb := Vector3.ZERO
var _wait := 0.0
var _stuck := 0.0
var _cooldown := 1.1
var _alert := 0.0
var _old_hp := 100.0
var _visible_target := false
var _think := 0.0
var _far_time := 0.0

func _ready() -> void:
	add_to_group("staff" if employee else "street")
	rig.build(armed,serial)
	Occupation.dress(rig,job)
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
	session.player_fired.connect(_hear_shot)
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
	var audio := get_node("/root/SoundManager") as ProceduralAudio
	if info.kind=="punch" and health.health>0:
		audio.play_at("body",info.position)
		var dept: Node = session.player.get_parent().militia
		var who := "человек %d"%serial
		dept.crime(position,"Драка",who)
		if job!=Occupation.Role.MILITIA:
			panic(info.source.position,false)
			var random := RandomNumberGenerator.new()
			var choice := random.rand_weighted(preload("res://resources/response.tres").punch_weights)
			_response = [3,1,2,1][choice]
			if choice==3: dept.call_from(self,position,"Драка",who)
		return
	if info.absorbed:
		stagger = .38
		audio.play_at("armor",info.position)
		if info.source==session.player:
			session.offence.emit(global_position,"Ранение сотрудника","человек %d"%serial)
			session.hit_confirmed.emit(info.position,_old_hp-health.health,false)
		_old_hp = health.health
		return
	var armor := armed and part == HealthComponent.Part.TORSO
	audio.play_at("armor" if armor else ("head" if part == HealthComponent.Part.HEAD else "body"),info.position)
	if not armor:
		BloodEffects.spawn_burst(get_parent(),info.position,-info.direction)
		var mark := BloodEffects.create_wound()
		var closest := zones[0]
		for zone: Hitbox in zones:
			if zone.global_position.distance_to(info.position)<closest.global_position.distance_to(info.position): closest = zone
		closest.add_child(mark)
		mark.global_position = info.position
		mark.scale = Vector3(1.35,1.,.61)
	if not rig.fallen:
		if info.source is SedanChassis and info.source.is_in_group("player_car"):
			session.offence.emit(global_position,"Наезд","человек %d"%serial)
		visible = true
		audio.cry(rig.head.global_position,serial)
		mode = Mode.DOWN
		set_physics_process(true)
		collision_layer = 0
		if weapon:
			weapon.set_physics_process(false)
		recovery.escape = info.direction.slide(Vector3.UP).normalized()
		StreetRagdoll.drop(rig,info,velocity)
		velocity = Vector3.ZERO
		if info.source == session.player:
			session.offence.emit(global_position,"Ранение сотрудника" if job==Occupation.Role.MILITIA else "Ранение","человек %d"%serial)
			for other: StreetActor in get_tree().get_nodes_in_group("street"):
				if other.armed: other.witness(self,session.player.global_position)
	if info.source == session.player:
		session.hit_confirmed.emit(info.position,_old_hp-health.health,health.health <= 0)
	_old_hp = health.health
	if health.health <= 0:
		_die()

func _die() -> void:
	recovery.stop()
	mode = Mode.DEAD
	set_physics_process(false)
	for area: Hitbox in zones:
		area.collision_layer = 0
	if not employee:
		create_tween().tween_interval(14).finished.connect(queue_free)

func _bleed(delta: float) -> void:
	if mode != Mode.DOWN:
		return
	# Считаем кровопотерю и после отключения контроллера движения.
	health.tick(delta)
	_old_hp = health.health
	if health.health <= 0:
		_die()
		return
	attending = maxf(0,attending-delta)
	recovery.advance(delta,rig,health.health,serial,session.player.global_position,attending>0 or health.bleeding<=0)
	if health.bleeding > 0:
		_stable = 0
		_drip -= delta
		if _drip <= 0:
			_drip = 1.3
			if not is_instance_valid(_pool):
				_pool = BloodEffects.spawn_puddle(self,rig.hips.global_position)
			elif _pool.global_position.distance_to(rig.hips.global_position)>.56:
				_pool = BloodEffects.spawn_puddle(self,rig.hips.global_position)
			elif _pool.scale.x < 0.85:
				_pool.scale += Vector3(0.06,0,0.06)
	else:
		_stable += delta
		if _stable > 35 and not employee:
			queue_free()

func _escape(point: Vector3) -> void:
	_danger = point
	var away := (global_position-point).slide(Vector3.UP).normalized()
	_refuge = global_position+away.rotated(Vector3.UP,(serial%7-3)*0.15)*22

func panic(origin: Vector3, freeze: bool) -> void:
	if rig.fallen or armed or assignment.is_valid(): return
	_patient = null
	_escape(origin)
	_response = 2 if freeze else 1
	_reaction = 6
	_fear = 6
	if _shout<=0:
		get_node("/root/SoundManager").cry(rig.head.global_position,serial,true)
		_shout = 6

func threatened(origin: Vector3) -> void:
	if rig.fallen or not visible:
		return
	if armed:
		_alert = 8
		return
	if _fear<=0:
		_response = (serial*7+int(origin.x/4))%4
		_response = posmod(_response,4)
		if employee and _response in [1,3]:
			_response = 0
		if _response!=2 and _shout<=0:
			get_node("/root/SoundManager").cry(rig.head.global_position,serial,true)
			_shout = 6
		_escape(origin)
		_patient = null
		_wait = 0
	_fear = 3.6
	_reaction = maxf(_reaction,4.0)

func _freeze(delta: float) -> void:
	mode = Mode.SURRENDER if _response==0 else Mode.FREEZE
	velocity = Vector3.ZERO
	var toward := session.player.global_position-global_position
	rotation.y = lerp_angle(rotation.y,atan2(-toward.x,-toward.z),minf(1,delta*7))
	rig.animate(delta,0,false)
	for i: int in 2:
		if mode==Mode.SURRENDER:
			rig.hands[i].rotation.z = (i*2-1)*1.88
			rig.hands[i].rotation.x = 0.31
			rig.elbows[i].rotation.z = (i*2-1)*1.05
			rig.elbows[i].rotation.x = 0.23+0.055*sin(rig.phase*5)
		else:
			rig.hands[i].rotation.x = 0.49
			rig.elbows[i].rotation.x = 1.73
			rig.head.rotation.x = -0.28

func _hear_shot() -> void:
	if rig.fallen or employee or global_position.distance_to(session.player.global_position)>18:
		return
	if _reaction>0:
		# Новая угроза рядом прерывает оказание помощи.
		if global_position.distance_to(session.player.global_position)<4 and _patient!=null:
			_patient = null
			_aid = 0
		_escape(session.player.global_position)
		_reaction = maxf(_reaction,6)
		return
	if armed:
		_alert = maxf(_alert,6)

func witness(victim: StreetActor, source: Vector3) -> void:
	if rig.fallen or global_position.distance_to(victim.global_position)>25:
		return
	if not has_sight(victim.global_position+Vector3.UP):
		return
	_wait = 0
	if armed:
		_alert = 10
		_think = 0
		return
	if _reaction > 0 and is_instance_valid(_patient) and _patient.health.bleeding>0:
		return
	_reaction = 12
	_escape(source)
	_patient = null
	_aid = 0
	if serial%4 == 0 and victim.health.health>0:
		_patient = victim
	elif serial%2 == 1 and _shout <= 0:
		_shout = 6
		get_node("/root/SoundManager").cry(rig.head.global_position,serial,true)

func _respond(delta: float) -> void:
	_reaction -= delta
	_fear = maxf(0,_fear-delta)
	if _fear>0 and _response in [0,2]:
		_freeze(delta)
		return
	if employee:
		_reaction = 0
		return
	var goal := _refuge
	var heading := (goal-global_position).normalized()
	var speed := 3.25
	mode = Mode.FLEE
	var helping := false
	if is_instance_valid(_patient) and _patient.mode==Mode.DOWN and _patient.health.bleeding>0:
		mode = Mode.HELP
		goal = _patient.rig.hips.global_position
		var offset := (_patient.rig.hips.global_position-global_position).slide(Vector3.UP)
		heading = offset.normalized()
		speed = 3.0
		if offset.length()<1.18 and has_sight(_patient.rig.hips.global_position):
			speed = 0
			helping = true
			_patient.attending = 0.4
			_aid += delta
			if _aid >= 2.4:
				_patient.health.bleeding = 0
				_reaction = 0
		else:
			_aid = 0
	elif ((_fear>0 and _response==3) or (_fear<=0 and serial%4==2)) and global_position.distance_to(session.player.global_position)<14:
		mode = Mode.DEFEND
		speed = 2.12
		goal = session.player.global_position
		var offset := (session.player.global_position-global_position).slide(Vector3.UP)
		heading = offset.normalized()
		if offset.length()<1.34 and has_sight(session.player.global_position+Vector3.UP):
			speed = 0
			if _cooldown <= 0:
				_cooldown = 1.6
				_strike = 0.29
			if _strike>0 and _strike<=delta:
				var punch := DamageInfo.new(6,session.player.global_position,heading)
				punch.kind = "punch"
				session.player.health.apply_damage(HealthComponent.Part.TORSO,punch)
	_strike = maxf(0,_strike-delta)
	if mode==Mode.FLEE and global_position.distance_to(_refuge)<1.6:
		speed = 0
		heading = (_danger-global_position).normalized()
	elif speed>0:
		heading = steering.steer(self,goal,delta)
	rotation.y = lerp_angle(rotation.y,atan2(-heading.x,-heading.z),minf(1,delta*9))
	velocity = velocity.move_toward(heading*speed,delta*6.8)
	move_and_slide()
	rig.animate(delta,velocity.length(),false)
	rig.react(helping,mode==Mode.FLEE,mode==Mode.DEFEND and _strike>0 and _strike<0.17)

func set_distance(meters: float) -> void:
	if rig.fallen:
		return
	visible = meters < 130
	rig.detailed.visible = meters < (27 if rig.detailed.visible else 24)
	set_physics_process(meters < 82 or assignment.is_valid())
	if weapon:
		weapon.set_physics_process(meters < 82)

func has_sight(point: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*1.44,point,1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _physics_process(delta: float) -> void:
	if separate>0 and not rig.fallen and session.in_play:
		separate -= delta
		var other := session.player
		WitnessReport.walk(self,other.position-other.basis.z*.65,3.,delta)
		if position.distance_to(other.position)<1.35:
			other.velocity += position.direction_to(other.position)*4
			other.move_and_slide()
			rig.hands[0].rotation.x = 1.3
		return
	if rig.fallen:
		if carried: return
		_bleed(delta)
		return
	if assignment.is_valid():
		if session.in_play: assignment.call(delta)
		return
	if employee and _reaction<=0:
		return
	var actor := session.player
	if not actor or not session.in_play:
		return
	var distance := global_position.distance_to(actor.global_position)
	# На дальней дистанции обновляем шаги одной группой, без покадровой анимации.
	var sparse := distance>42 or (reduced and _reaction<=0 and _alert<=0 and not armed)
	if sparse:
		_far_time += delta
		if _far_time < (0.2 if distance>42 else 0.08):
			return
	if _far_time > 0:
		delta = _far_time
	_far_time = 0
	_wait = maxf(0,_wait-delta)
	_alert = maxf(0,_alert-delta)
	_cooldown -= delta
	_shout = maxf(0,_shout-delta)
	if _reaction>0:
		_respond(delta)
		return
	var goal := route[waypoint]
	var speed := 1.1 + (serial%4)*0.13
	mode = Mode.PATROL
	if armed and _alert > 0 and distance < 35:
		_think -= delta
		var aim := actor.global_position + Vector3.UP*actor.capsule.height*0.65
		if actor.vehicle_target:
			aim = actor.vehicle_target.global_position+Vector3.UP*.16
		if _think <= 0:
			_think = 0.14
			_visible_target = has_sight(aim)
		_wait = 0
		goal = actor.global_position
		mode = Mode.CHASE
		speed = 2.9
		if _cooldown > 0.65 and _alert > 5 and shelter != Vector3.ZERO:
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
		direction = steering.steer(self,goal,delta) if distance<42 else direction
		rotation.y = lerp_angle(rotation.y,atan2(-direction.x,-direction.z),minf(1,delta*10))
	if yielding_until>0 and mode==Mode.PATROL:
		yielding_until -= delta
		direction = curb
		speed = 2.9
	if road_signals and mode==Mode.PATROL and serial%7!=0 and road_signals.wait_here(position,direction.normalized()):
		speed = 0
	velocity = direction.normalized()*speed
	if sparse:
		move_and_collide(velocity*delta)
	else:
		move_and_slide()
	if rig.detailed.visible:
		rig.animate(delta,speed,mode == Mode.FIRE)
		if job==Occupation.Role.JANITOR:
			Occupation.work(rig,job,false)
	_stuck = _stuck+delta if speed>0 and get_position_delta().length()<0.002 else 0.0

func _behind_cover(enemy: Vector3) -> Vector3:
	# Точка за бетонным блоком и обход ближайшего угла при перекрытом пути.
	var away := (shelter-enemy).slide(Vector3.UP).normalized()
	var destination := shelter + away*2.2
	if has_sight(destination+Vector3.UP*1.4):
		return destination
	var side := away.cross(Vector3.UP)
	return shelter + side * (2.35 if side.dot(position-shelter)>0 else -2.35)
