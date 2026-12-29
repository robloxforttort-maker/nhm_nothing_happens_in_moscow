class_name SedanChassis
extends RigidBody3D
## Четыре опоры. Продольная тяга только сзади, боковая сила приложена на каждой оси.
signal impact(strength: float)
signal crashed(point: Vector3, strength: float)
var flats := 0
var motor_health := 100.0
var _last_velocity := Vector3.ZERO
var _cooldown := 0.0

func flat(index: int) -> bool:
	return (flats & (1<<index))!=0

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	_cooldown = maxf(0,_cooldown-state.step)
	for i: int in state.get_contact_count():
		var normal := state.get_contact_local_normal(i)
		var closing := -_last_velocity.dot(normal)
		if _cooldown<=0 and closing>3 and absf(normal.y)<.65:
			crashed.emit.call_deferred(state.get_contact_local_position(i),closing)
			_cooldown = .32
	_last_velocity = state.linear_velocity


var spec: SedanSpec = preload("res://scenes/vehicle/standard.tres")
var snow: SnowManager
var mounts: Array[Vector3] = []
var steer := 0.0
var throttle := 0.0
var gear := 1
var rpm := 850.0
var braking := false
var skid := 0.0
var contacts := 0
var pitch := 0.0
var roll := 0.0
var _previous := 0.0
var _shift_time := 0.0
var _breakaway := 0.0
var _last_gas := false

func _ready() -> void:
	mass = spec.mass_kg
	collision_layer = 1
	collision_mask = 1
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	linear_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0
	angular_damp = 0.6
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 6
	body_entered.connect(_bump)
	var shape := BoxShape3D.new()
	shape.size = Vector3(spec.dimensions.x,0.65,spec.dimensions.z)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.125
	add_child(collider)
	for end: int in [-1,1]:
		var track := spec.front_track if end<0 else spec.rear_track
		for side: int in [-1,1]:
			mounts.append(Vector3(track*side/2,0,end*spec.wheelbase/2))

func _bump(_body: Node) -> void:
	if absf(_previous)>1.2:
		impact.emit(absf(_previous))

func traction(point: Vector3) -> float:
	if snow:
		match snow.surface(point):
			"ice": return 0.31
			"fresh": return 0.49
			"packed": return 0.64
	return 1.0

func _transmission(dt: float, speed: float, pedal: float) -> void:
	var kmh := absf(speed)*3.6
	braking = pedal*speed < -0.22
	throttle = 0 if braking else pedal
	var next := -1 if speed<-.22 or throttle<0 else 1
	if next>0:
		while next<4 and kmh>=spec.shifts[next-1]:
			next += 1
		if gear>next and kmh>spec.shifts[gear-2]-5:
			next = gear
	if gear!=next:
		_shift_time = .18
		gear = next
	_shift_time = maxf(0,_shift_time-dt)
	var limit := spec.shifts[gear-1] if gear>0 else spec.reverse_kmh
	rpm = move_toward(rpm,clampf(850+kmh/limit*4200+absf(throttle)*680,850,5800),dt*7100)
	if pedal>0 and not _last_gas:
		_breakaway = 0.72
	_last_gas = pedal>0
	_breakaway = maxf(0,_breakaway-dt)

func drive(dt: float, pedal: float, turn: float, hand: bool) -> void:
	var forward := -global_basis.z
	var speed := linear_velocity.dot(forward)
	var pace := absf(speed)
	_transmission(dt,speed,pedal)
	steer = move_toward(steer,turn*.58/(1+pace*pace*.005),dt*1.57)
	var left := int(flat(0))+int(flat(2))
	var right := int(flat(1))+int(flat(3))
	var loss := left+right
	var power := motor_health/100.
	var accel := spec.acceleration[maxi(gear-1,0)]*throttle*power
	if loss>0:
		steer = clampf(steer,-.58,.58)
		accel *= .72 if loss==1 else .28
	if power==0:
		rpm = 0
	if _shift_time>0:
		accel *= .28
	if (gear<0 and pace*3.6>=spec.reverse_kmh) or (gear>0 and pace*3.6>=spec.top_kmh):
		accel = 0
	var drag := minf(pace/dt,.13+.00075*pace*pace+(.48 if pedal==0 else 0.0))
	var decel := spec.brake if braking else (5.6 if hand else 0.0)
	contacts = 0
	skid = 0
	for i: int in mounts.size():
		var mount := mounts[i]
		var arm := global_basis*mount
		var from := global_position+arm
		var ray := PhysicsRayQueryParameters3D.create(from,from+Vector3.DOWN*.72,1,[get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			continue
		contacts += 1
		var p: Vector3 = hit.position
		var height := from.y-p.y
		var lift := mass*9.8/4+(spec.ride_height-height)*spec.spring-linear_velocity.y*spec.damper
		apply_central_force(Vector3.UP*maxf(lift,0))
		var rear := mount.z>0
		var angle := steer if loss==0 else steer*(.68 if loss==1 else .19)+.18*(left-right)
		if loss>=2:
			angle += .17*smoothstep(2.,9.,pace)*sin(global_position.x*.49+global_position.z*.31)
		var tire := global_basis.x.rotated(Vector3.UP,0.0 if rear else angle)
		var slip := (linear_velocity+angular_velocity.cross(arm)).dot(tire)
		var grip := traction(p)
		var lateral := grip*9.3
		if flat(i):
			lateral *= .22
		if loss>=2 and rear:
			lateral *= .12
		if rear:
			lateral *= .12 if hand else (1.0-_breakaway*absf(throttle)*.91)
			skid = maxf(skid,absf(slip))
		var push := accel*2 if rear and not hand else 0.0
		push = clampf(push,-grip*6.2,grip*6.2)
		push -= signf(speed)*minf(pace/dt,drag+decel*grip)
		var corner := clampf(-slip*9.8,-lateral,lateral)
		apply_force((tire*corner+forward*push)*mass*.25,arm)
	pitch = lerpf(pitch,clampf((speed-_previous)/dt*.009,-.063,.04),dt*6)
	roll = lerpf(roll,clampf(-angular_velocity.y*speed*.011,-.11,.11),dt*5)
	_previous = speed
