class_name StreetTraffic
extends Node3D

signal incident(place: Vector3, kind: String, victim: String)
var cars: Array[RoadCar] = []
var game: Node
var serial := 2000
var transfer := false
var recycle := 0.

func build(owner_game: Node, saved: Array) -> void:
	game = owner_game
	for i: int in 12:
		var center := Vector3(-50 if i%2 else 50,0,50 if i%4<2 else -50)
		var path := circuit(center,i%3!=0)
		var step := (i*5+3)%path.size()
		var amount := [.31,.56,.79][i/4] as float
		var spot := path[step].lerp(path[(step+1)%path.size()],amount)
		var direction := spot.direction_to(path[(step+1)%path.size()])
		if spot.distance_to(game.ride.car.position)<6: spot += direction*9
		var data := {"position":spot,"yaw":atan2(-direction.x,-direction.z)}
		if i<saved.size(): data = saved[i]
		var car := add_car(data)
		car.route = data.get("route",path)
		car.index = data.get("index",(step+1)%path.size())
	for i: int in 2:
		var data := {"position":Vector3(-4.3,.425,38+21*i),"yaw":PI,"parked":true}
		if saved.size()>12+i: data = saved[12+i]
		add_car(data)
	game.session.player_fired.connect(_shot)

func snapshot() -> Array:
	var result := []
	for unit: RoadCar in cars:
		var data := unit.snapshot()
		data.parked = unit.parked
		data.route = unit.route
		data.index = unit.index
		result.append(data)
	return result

func add_car(data: Dictionary, service := false) -> RoadCar:
	var unit := RoadCar.new()
	add_child(unit)
	unit.build(game,data,service)
	if not service: cars.append(unit)
	return unit

static func circuit(center: Vector3, clockwise: bool) -> PackedVector3Array:
	var path := PackedVector3Array()
	var radius := 48. if clockwise else 52.
	for j: int in 4:
		var angle := j*PI*.5*(-1 if clockwise else 1)
		var corner := center+Vector3(-radius,.425,-radius).rotated(Vector3.UP,angle)
		var d := Vector3.FORWARD.rotated(Vector3.UP,angle)
		var next := Vector3.RIGHT.rotated(Vector3.UP,angle)
		if not clockwise:
			d = -Vector3.RIGHT.rotated(Vector3.UP,angle)
			next = Vector3.BACK.rotated(Vector3.UP,angle)
		path.append(corner-d*5)
		path.append(corner+next*5)
	return path

func hidden(p: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera and p.distance_to(camera.global_position)>27 and not camera.is_position_in_frustum(p+Vector3.UP)

func _physics_process(dt: float) -> void:
	if not game or not game.session.in_play: return
	game.district.signals.tick(dt,game.clock.hour,game.player.position)
	recycle -= dt
	for unit: RoadCar in cars:
		unit.tick(dt,game,game.district.signals)
		if recycle<=0 and not unit.parked and unit.car.position.distance_to(game.player.position)>152 and hidden(unit.car.position):
			recycle = .8
			var center := RoadSignals.crossing(game.player.position)
			center += Vector3(50 if center.x<200 else -50,0,50 if center.z<200 else -50)
			var path := circuit(center,unit.paint%2==0)
			for i: int in path.size():
				var a := path[i]
				var b := path[(i+1)%path.size()]
				if a.distance_to(b)<35: continue
				var at := a.lerp(b,randf_range(.22,.78))
				if not hidden(at) or at.distance_to(game.player.position)>86: continue
				if not game.ride._clear_space(at,Vector3(5,.65,5),0): continue
				unit.car.position = at
				unit.car.look_at(b)
				unit.route = path
				unit.index = (i+1)%path.size()
				break

func near() -> RoadCar:
	for unit: RoadCar in cars:
		var local := unit.car.to_local(game.player.position)
		if absf(local.z)<1.6 and absf(local.x)<2.26 and unit.speed<.7 and unit.damage.state<VehicleDamage.Stage.BURNING:
			return unit
	return null

func eject(unit: RoadCar, forced: bool) -> void:
	unit.parked = true
	if not unit.driver or unit.seat_health.health<=0: return
	unit.driver.queue_free()
	unit.driver = null
	unit.damage.occupant.collision_layer = 0
	var actor := CrowdManager.WALKER.instantiate() as StreetActor
	serial += 1
	actor.serial = serial
	actor.position = unit.car.position+unit.car.basis.x*1.55
	actor.position.y = .08
	actor.steering.paths = game.district.paths
	add_child(actor)
	actor.threatened(game.player.position)
	actor._response = 3 if forced and serial%2==0 else 1
	actor._reaction = 9

func _shot() -> void:
	for unit: RoadCar in cars:
		if not unit.parked and unit.car.position.distance_to(game.player.position)<19:
			if unit.speed<2 and unit.paint%2==0: eject(unit,false)
			else: unit.panic = 5

func take(unit: RoadCar) -> void:
	if transfer: return
	transfer = true
	var data := unit.snapshot()
	var last: Dictionary = game.ride.snapshot()
	last.parked = true
	if not unit.parked: eject(unit,true)
	var place := unit.car.position
	var index := cars.find(unit)
	cars.remove_at(index)
	unit.free()
	var parked_car := add_car(last)
	cars.pop_back()
	cars.insert(index,parked_car)
	data.seated = true
	var eye := Camera3D.new()
	add_child(eye)
	eye.global_transform = game.player.camera.global_transform
	game.ride.spawn(game.player,game.snow,data)
	incident.emit(place,"Угон",game.ride.plate)
	parked_car.audio.effect("door")
	eye.make_current()
	var t := create_tween()
	t.tween_property(eye,"global_transform",game.ride.camera.global_transform,.37)
	t.tween_callback(eye.queue_free)
	t.tween_callback(func() -> void:
		transfer = false
		if game.ride.seated: game.ride.camera.make_current()
	)
