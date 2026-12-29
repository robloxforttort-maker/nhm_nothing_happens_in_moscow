class_name RoadCar
extends Node3D

var car := SedanChassis.new()
var art := Coachwork.new()
var audio := MotorAudio.new()
var damage := VehicleDamage.new()
var route := PackedVector3Array()
var index := 0
var speed := 0.
var desired := 9.
var stuck := 0.
var passing := 0.
var horn := 0.
var panic := 0.
var parked := false
var patrol := false
var ramming := false
var plate := ""
var paint := 0
var grime := 0.
var driver: PedestrianRig
var contact := StreetContact.new()
var delay := 0.
var cruising := false
var delivery := false
var seat_health := HealthComponent.new()

func build(game: Node, data: Dictionary, service := false) -> void:
	patrol = service
	plate = data.get("plate",MoscowPlate.generate())
	paint = data.get("paint",randi_range(0,5))
	grime = data.get("grime",randf_range(.17,.86))
	desired = randf_range(7.5,12.8)
	parked = data.get("parked",false)
	car.freeze = true
	car.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	car.snow = game.snow
	add_child(car)
	car.position = data.position
	car.rotation.y = data.get("yaw",0.)
	car.add_child(art)
	art.position.y = -car.spec.ride_height
	art.setup(paint,grime,plate)
	audio.spatial = true
	car.add_child(audio)
	car.add_child(damage)
	car.add_child(seat_health)
	damage.setup(car,art,game.player,data.get("damage",{}))
	if not parked:
		driver = PedestrianRig.new()
		car.add_child(driver)
		driver.build(false,paint+1)
		Occupation.dress(driver,Occupation.Role.RESIDENT)
		driver.position = Vector3(-.34,-.83,.11)
		driver.scale = Vector3.ONE*.89
		for i: int in 2:
			driver.legs[i].rotation.x = 1.6
			driver.knees[i].rotation.x = -1.45
			driver.hands[i].rotation.x = .84
			driver.elbows[i].rotation.x = .79
		damage.occupant.health = seat_health
		damage.occupant.position = Vector3(-.34,.55,.04)
		damage.occupant.collision_layer = 4
		seat_health.damaged.connect(_driver_hit)

func _driver_hit(_part: int, hit: DamageInfo) -> void:
	parked = true
	if driver:
		driver.torso.rotation.x = -.67
	if hit.source==damage.driver:
		get_parent().incident.emit(car.position,"Ранение водителя",plate)

func snapshot() -> Dictionary:
	return {"position":car.position,"yaw":car.rotation.y,"plate":plate,"paint":paint,"grime":grime,"damage":damage.snapshot(),"parked":true}

func obstacle(distance: float, offset := 0.) -> Object:
	var space := get_world_3d().direct_space_state
	for x: float in [0.,-.73,.73]:
		var a := car.position+car.basis.x*(x+offset)+Vector3.UP*.21
		var ray := PhysicsRayQueryParameters3D.create(a,a-car.basis.z*(distance+2.1),3,[car.get_rid()])
		var hit := space.intersect_ray(ray)
		if hit: return hit.collider
	return null

func tick(dt: float, game: Node, signals: RoadSignals) -> void:
	var range_m := car.position.distance_to(game.player.position)
	damage.advance(dt)
	var on := not parked and damage.state<VehicleDamage.Stage.BURNING and car.motor_health>0
	if on and range_m<40 and not audio.engine.playing: audio.running(true)
	if (not on or range_m>=40) and audio.engine.playing: audio.running(false)
	if driver: driver.visible = not (patrol and parked) and range_m<24 and damage.state<VehicleDamage.Stage.BURNING
	if damage.state>=VehicleDamage.Stage.BURNING: return
	delay += dt
	if range_m>64 and delay<(.08 if patrol else .18): return
	dt = delay
	delay = 0
	var d := -car.basis.z
	var target := desired if on and not route.is_empty() else 0.
	panic = maxf(0,panic-dt)
	horn -= dt
	if target>0:
		if panic>0: target *= 1.3
		var point := route[index]
		if car.position.distance_to(point)<maxf(1.,speed*dt+1.3):
			if index==route.size()-1 and delivery:
				parked = true
				target = 0
			index = (index+1)%route.size()
			point = route[index]
		var gap := RoadSignals.crossing(car.position)-car.position
		var stop := gap.dot(d)
		var waiting := not patrol and absf(gap.dot(car.basis.x))<4 and stop>12 and stop<26 and signals.aspect(RoadSignals.axis(d))==0
		if waiting: target = minf(target,maxf(0,(stop-14.3)*1.35))
		var ahead := obstacle(1.35+speed*speed*.066+speed*.28)
		if ramming and ahead==game.ride.car:
			if game.militia.pursuit.bump(game.ride,car,speed,audio,2.1):
				speed = 0
				target = 0
			elif game.militia.pursuit.ram_delay<=0: ahead = null
		if ahead:
			if ahead is StreetActor and not ahead.employee:
				ahead.yielding_until = .8
				ahead.curb = car.basis.x*signf((car.position-RoadSignals.crossing(car.position)).dot(car.basis.x))
			target = 0
			stuck += dt
			if not waiting and stuck>1.8 and horn<=0 and range_m<35:
				audio.effect("horn")
				horn = 5
			if not waiting and stuck>4 and ahead is SedanChassis and not obstacle(10,-2.6):
				passing = 1.9
				stuck = 0
		else: stuck = 0
		if passing>0:
			passing -= dt
			point = car.position+d*5-car.basis.x*2.6
			target = 3. if not obstacle(.25) else 0.
		var turn := car.position.direction_to(point)
		car.rotation.y = rotate_toward(car.rotation.y,atan2(-turn.x,-turn.z),dt*minf(2.1,speed*.25+.3))
	car.braking = target<speed-1
	speed = move_toward(speed,target,dt*(10. if car.braking else 2.7))
	var motion := -car.basis.z*speed
	if on and speed>0:
		contact.check(car,dt,motion)
		car.position += motion*dt
	car.rpm = 840+speed*159
	if range_m<40:
		audio.mix_drive(car,speed)
		if game.snow.surface(car.position)!="asphalt": audio.tires.pitch_scale *= .71
	art.animate(car,on,range_m,dt,speed)
