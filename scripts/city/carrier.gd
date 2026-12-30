extends Node3D
const Trim := preload("res://scripts/city/truck_trim.gd")
const Art := preload("res://scripts/city/field_art.gd")
const RULES := preload("res://resources/response.tres")
var car := AnimatableBody3D.new()
var audio := MotorAudio.new()
var wheels: Array[Node3D] = []
var doors: Array[Node3D] = []
var destination: Vector3
var objective: Vector3
var parked := false
var disabled := false
var age := 0.
var integrity := 220.
var crew := 0
var beacon: MeshInstance3D
var station: Node
var blocked := 0.
var mobile := false
var diverted := false
var pace := 0.
var cooldown := 0.
var stopped_time := 0.

func box(x: float,y: float,z: float,w: float,h: float,d: float,tint: String) -> MeshInstance3D:
	var piece := ServiceArt.block(car,Vector3(x,y,z),Vector3(w,h,d),tint)
	piece.visibility_range_end = 160
	return piece

func build(dept: Node, start: Vector3, stop: Vector3, point: Vector3) -> void:
	station = dept
	destination = stop
	objective = point
	car.sync_to_physics = false
	add_child(car)
	car.position = start
	car.look_at(stop)
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.43,2.41,6.76)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 1.74
	car.add_child(collision)
	var zone := VehicleZone.new()
	var hull := shape.duplicate() as BoxShape3D
	hull.size += Vector3.ONE*.04
	zone.setup("Truck",hull)
	car.add_child(zone)
	zone.position = collision.position
	zone.struck.connect(_damage)
	audio.spatial = true
	car.add_child(audio)
	audio.running(true)
	audio.effect("siren",-9)
	var olive := "535a3b"
	var dark := "282b26"
	box(0,.82,0,1.6,.4,6.74,dark)
	box(0,1.29,1.37,2.39,.55,4.28,olive)
	box(0,2.19,-.71,2.34,1.43,.06,"747354")
	box(0,2.91,1.37,2.34,.13,4.22,"747354")
	for side: int in [-1,1]:
		box(side*1.135,2.19,1.37,.07,1.43,4.22,"747354")

	box(0,1.43,-1.38,2.11,.88,1.38,olive)
	box(0,2.13,-1.38,1.98,.71,1.29,"344451")
	box(0,2.52,-1.38,2.16,.127,1.43,olive)
	box(0,2.14,-2.05,.058,.75,.07,olive)
	box(0,1.44,-2.66,1.51,.85,1.34,olive)
	box(0,1.85,-2.66,1.58,.088,1.38,"68704b")
	box(0,.804,-3.46,2.46,.2,.18,dark)
	for i: int in 11: box(-.6+i*.12,1.41,-3.341,.061,.638,.03,"171b18")
	for s: int in [-1,1]:
		box(s*.97,1.37,-2.72,.49,.17,1.29,olive)
		box(s*.98,1.02,-1.42,.46,.14,1.01,dark)
		box(s*.98,2.12,-2.04,.065,.76,.08,olive)
		box(s*1.19,2.13,-1.93,.116,.25,.101,dark)
		box(s*1.16,1.69,1.32,.083,.086,4.27,"4e5237")
		for j: int in 7:
			box(s*1.171,2.17,-.59+j*.64,.036,1.32,.062,"646548")
			box(s*1.19,1.57,-.59+j*.64,.025,.39,.034,dark).rotation.x = (-.65 if j%2 else .65)
		for z: float in [-2.51,1.19,2.57]:
			var wheel := Art.round_part(car,Vector3(s*1.026,.57,z),Vector3(1.12,.412,1.12),"1c1e20",true)
			wheels.append(wheel)
			Art.round_part(car,Vector3(s*1.243,.57,z),Vector3(.61,.076,.61),olive,true)
			Art.round_part(car,Vector3(s*1.291,.57,z),Vector3(.265,.062,.265),dark,true)
			Trim.tread(wheel,s)
		box(s*.94,1.003,3.513,.225,.125,.058,"ae3124")
		var hinge := Node3D.new()
		car.add_child(hinge)
		hinge.position = Vector3(s*1.076,1.46,-1.96)
		doors.append(hinge)
		ServiceArt.block(hinge,Vector3(0,0,.59),Vector3(.083,.753,1.18),olive)
		ServiceArt.block(hinge,Vector3(0,.65,.59),Vector3(.071,.62,1.17),"344451")
		ServiceArt.block(hinge,Vector3(s*.05,.219,.96),Vector3(.056,.04,.177),dark)
	var gate := Node3D.new()
	car.add_child(gate)
	gate.position = Vector3(0,1.12,3.54)
	doors.append(gate)
	for j: int in 4: ServiceArt.block(gate,Vector3(0,.09+j*.154,0),Vector3(2.36,.144,.08),olive)
	beacon = Art.round_part(car,Vector3(0,2.68,-1.48),Vector3(.218,.255,.218),"194fff")
	beacon.material_override = beacon.material_override.duplicate()
	var mat := beacon.material_override as StandardMaterial3D
	mat.emission = Color("2069ff")
	mat.emission_enabled = true
	Trim.build(car,doors)

func _damage(_id: String, info: DamageInfo, _normal: Vector3) -> void:
	integrity -= info.amount
	if integrity<=0 and not disabled:
		disabled = true
		age = 0
		stop()
		VehicleEffects.flash(car)
		VehicleEffects.plume(car,Vector3(0,1.9,-2.61),false).emitting = true

func stop() -> void:
	parked = true
	audio.running(false)
	for sound: Node in audio.get_children():
		if sound is AudioStreamPlayer3D: sound.stop()

func advance(dt: float) -> void:
	age += dt
	if disabled: return
	beacon.material_override.emission_energy_multiplier = 2.+sin(age*16)*2
	if parked: return
	var ride: Ride = station.game.ride
	var hunt: RefCounted = station.pursuit
	stopped_time = stopped_time+dt if ride.seated and ride.car.linear_velocity.length()<1. else 0.
	if not mobile and stopped_time>1.5 and car.position.distance_to(ride.car.position)<17:
		stop()
		unload()
		return
	var chase: bool = station.level==3 and ride.seated and not ride.boarding and (not mobile or stopped_time<1.5)
	cooldown -= dt
	var goal := destination
	if chase or objective.distance_to(hunt.focus)>45.: diverted = true
	if mobile or diverted:
		objective = hunt.focus
		var slot: int = station.trucks.find(self)
		var target: Vector3 = objective
		if mobile and not chase:
			var axis := Vector3.RIGHT.rotated(Vector3.UP,(slot+hunt.sweep/6)*PI*.5)
			target = (RoadSignals.crossing(objective)+axis*43.).clamp(Vector3(-236,0,-236),Vector3(236,0,236))
		if chase and car.position.distance_to(ride.car.position)<34:
			target = ride.car.position+ride.car.linear_velocity.limit_length(18)*.17
		goal = hunt.waypoint(car.position,target)
		if chase and target.distance_to(goal)<5: goal = target
		if mobile and not chase and car.position.distance_to(target)<6:
			goal = target
	goal.y = 0
	var heading := car.position.direction_to(goal)
	var angle := atan2(-heading.x,-heading.z)
	var gap := absf(angle_difference(car.rotation.y,angle))
	var desired := RULES.truck_speed if chase or mobile else 13.
	if gap>.38: desired = 4. if gap<1.5 else 0.
	if mobile and not chase and car.position.distance_to(goal)<4: desired = 0.
	car.rotation.y = rotate_toward(car.rotation.y,angle,dt*1.47)
	var ahead := -car.basis.z
	var space := get_world_3d().direct_space_state
	var brake := cooldown>0
	for side: float in [0.,-1.,1.]:
		var front := car.position+Vector3.UP*.67+car.basis.x*side
		var ray := PhysicsRayQueryParameters3D.create(front,front+ahead*(4.+pace*.48),3,[car.get_rid()])
		var hit := space.intersect_ray(ray)
		if not hit: continue
		if chase and hit.collider==ride.car and hunt.ram_delay<=0:
			if hunt.bump(ride,car,pace,audio,3.55):
				cooldown = 1.1
				brake = true
			continue
		brake = true
		if hit.collider is StreetActor and blocked<.01: hit.collider.panic(car.position,false)
		break
	blocked = blocked+dt if brake else 0.
	pace = 0. if brake else move_toward(pace,desired,dt*6.)
	car.position += ahead*pace*dt
	audio.engine.volume_db = -12.
	audio.engine.pitch_scale = .53+pace*.041
	audio.tires.volume_db = linear_to_db(maxf(.0001,pace*.009))
	for wheel: Node3D in wheels: wheel.rotate_object_local(Vector3.UP,dt*pace/.56)
	var final_stop: Vector3 = hunt.road(objective) if diverted else destination
	if not mobile and not chase and (blocked>1.35 or car.position.distance_to(final_stop)<4):
		stop()
		unload()

func unload() -> void:
	if crew>0: return
	audio.effect("door")
	for i: int in 3:
		doors[i].create_tween().tween_property(doors[i],"rotation",Vector3(1.6,0,0) if i==2 else Vector3(0,1.26 if i else -1.26,0),.44)
	for i: int in RULES.capacity:
		if station.headcount()>=RULES.officer_limit: break
		var agent := PatrolOfficer.new()
		var side := 1 if i%2 else -1
		var start := Vector3(side*.57,.76,-1.28) if i<2 else Vector3((i-3)*.63,1.56,2.42)
		agent.spawn(station,self,car.to_global(start),false,station.serial_next())
		station.officers.append(agent)
		crew += 1
		agent.last = objective
		var person := agent.actor
		person.position = car.to_global(start)
		person.rotation.y = car.rotation.y + (PI if i>=2 else -side*PI/2)
		person.rig.hips.position.y = .44
		for leg: Node3D in person.rig.legs: leg.rotation.x = 1.28
		person.collision_layer = 0
		person.set_physics_process(false)
		Art.uniform(person)
		if i==2 or i==3: agent.shield = Art.shield(person)
		person.health.helmet = RULES.helmet_hits
		var gun := load("res://resources/weapons/rifle.tres").duplicate() as WeaponData
		gun.damage = 14
		person.weapon.equip(gun)
		person.weapon.visible = true
		var step := Vector3(side*1.36,.58,-1.21) if i<2 else Vector3(0,.93,3.95)
		var end := Vector3(side*2.,.06,-1.) if i<2 else Vector3((i-3)*1.51,.06,4.85)
		var tween := person.create_tween()
		tween.tween_interval(.4+maxi(0,i-1)*.46)
		tween.tween_property(person,"position",car.to_global(step),.41)
		for leg: Node3D in person.rig.legs: tween.parallel().tween_property(leg,"rotation:x",.2,.41)
		tween.tween_property(person.rig.hips,"position:y",.9,.42)
		tween.parallel().tween_property(person,"position",car.to_global(end),.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(_land.bind(person))

func _land(person: StreetActor) -> void:
	if person.rig.fallen: return
	person.collision_layer = 2
	person.set_physics_process(true)
	for civilian: StreetActor in get_tree().get_nodes_in_group("street"):
		if not civilian.armed and civilian.position.distance_to(person.position)<12: civilian.panic(person.position,false)
