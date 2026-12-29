class_name WitnessReport
extends RefCounted

var caller: StreetActor
var phone: Vector3
var time_left := 0.
var refuge: Vector3
var stops: Array[Vector3] = []
var leg_time := 0.
var hide_time := .8
var covered := false
var details: Dictionary
var running := false

static func walk(actor: StreetActor, goal: Vector3, pace: float, dt: float) -> void:
	var dir := actor.steering.steer(actor,goal,dt)
	if actor.health.health<80 and actor.job==Occupation.Role.MILITIA:
		pace *= .59+.22*sin(actor.rig.phase*2.)
	actor.velocity = dir*pace
	actor.move_and_slide()
	if dir.length()>.1:
		actor.rotation.y = lerp_angle(actor.rotation.y,atan2(-dir.x,-dir.z),minf(1,dt*9))
	actor.rig.animate(dt,pace,false)

func begin(person: StreetActor, booth: Vector3, evidence: Dictionary) -> void:
	caller = person
	caller.mode = StreetActor.Mode.FLEE
	phone = booth
	details = evidence
	running = true
	time_left = randf_range(10,20)
	caller.assignment = approach
	refuge = caller.position+caller.position.direction_to(evidence.place)*-2.5
	var best := 10.
	for vehicle: RoadCar in caller.session.player.get_parent().traffic.cars:
		if not vehicle.parked: continue
		var dist := caller.position.distance_to(vehicle.car.position)
		if dist<best:
			best = dist
			refuge = vehicle.car.position+evidence.place.direction_to(vehicle.car.position)*2.6

	# Выбираем укрытия вдоль пути. У каждого есть предел времени на обход.
	var route := caller.position.direction_to(phone)
	for vehicle: RoadCar in caller.session.player.get_parent().traffic.cars:
		if not vehicle.parked: continue
		var point: Vector3 = vehicle.car.position+evidence.place.direction_to(vehicle.car.position)*2.6
		point.y = .08
		var along := (point-caller.position).dot(route)
		if along<4 or along>caller.position.distance_to(phone)-2: continue
		if point.distance_to(caller.position+route*along)<5: stops.append(point)
	stops.sort_custom(func(a: Vector3,b: Vector3) -> bool: return a.distance_to(phone)>b.distance_to(phone))

func watched() -> bool:
	var eye := caller.get_viewport().get_camera_3d()
	return eye and eye.is_position_in_frustum(caller.position+Vector3.UP) and caller.has_sight(eye.global_position)

func approach(dt: float) -> void:
	if not covered:
		hide_time -= dt
		covered = hide_time<=0
		walk(caller,refuge,3.,dt)
		return
	if not stops.is_empty():
		leg_time += dt
		if caller.position.distance_to(stops[0])<1. or leg_time>3.:
			stops.pop_front()
			leg_time = 0.
		else:
			walk(caller,stops[0],3.38,dt)
			return
	if caller.position.distance_to(phone)>1.35:
		walk(caller,phone,3.38,dt)
	else:
		caller.velocity = Vector3.ZERO
		caller.rig.animate(dt,0,false)
		if watched(): return
		caller.rig.hands[0].rotation.x = .69
		caller.rig.elbows[0].rotation.x = 1.92

func update(dt: float) -> bool:
	if not running: return false
	if not is_instance_valid(caller) or caller.rig.fallen:
		stop()
		return false
	if not covered or caller.position.distance_to(phone)>1.35 or watched(): return false
	time_left -= dt
	if time_left>0: return false
	stop()
	return true

func stop() -> void:
	running = false
	if is_instance_valid(caller): caller.assignment = Callable()

