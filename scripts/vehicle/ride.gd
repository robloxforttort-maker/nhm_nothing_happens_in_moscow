class_name Ride
extends Node3D
## Единственный пользовательский седан. Посадка не меняет привязки ходьбы.
const START := Vector3(3.85,.425,48)
var car: SedanChassis
var driver: Walker
var model: Coachwork
var mirror: RearView
var sound: MotorAudio
var camera := Camera3D.new()
var seated := false
var chase := false
var playing := false
var paint := 0
var grime := 0.0
var plate := ""
var _velocity := Vector3.ZERO
var _yaw_rate := 0.0
var _look := Vector2.ZERO
var _contact := StreetContact.new()

func _ready() -> void:
	camera.near = .035
	add_child(camera)

func clear() -> void:
	if car:
		_seat(false)
		car.free()
		car = null
	_velocity = Vector3.ZERO
	_yaw_rate = 0

func spawn(player: Walker, snow: SnowManager, data: Dictionary) -> void:
	clear()
	driver = player
	car = SedanChassis.new()
	car.snow = snow
	car.freeze = true
	add_child(car)
	var location: Variant = data.get("position",START)
	if not location is Vector3 or not location.is_finite() or absf(location.x)>250 or absf(location.z)>250 or absf(location.y)>4:
		location = START
	# Старый слот мог быть записан на месте новой парковки.
	if data.is_empty() and driver.position.distance_to(START)<2.8:
		location = START+Vector3.BACK*7
	car.position = location
	car.rotation.y = data.get("yaw",0.0)
	paint = clampi(data.get("paint",randi_range(0,5)),0,5)
	grime = clampf(data.get("grime",randf_range(.21,.92)),0,1)
	plate = data.get("plate","")
	if not MoscowPlate.valid(plate):
		plate = MoscowPlate.generate()
	model = Coachwork.new()
	car.add_child(model)
	model.position.y = -car.spec.ride_height
	model.setup(paint,grime,plate)
	mirror = RearView.new()
	model.body.add_child(mirror)
	sound = MotorAudio.new()
	car.add_child(sound)
	car.impact.connect(func(force: float) -> void: sound.effect("bump",clampf(force-18,-14,0)))
	chase = data.get("chase",false)
	_look = Vector2.ZERO
	_velocity = data.get("velocity",Vector3.ZERO)
	_yaw_rate = data.get("spin",0.0)
	car.gear = clampi(data.get("gear",1),-1,4)
	if car.gear==0:
		car.gear = 1
	car.steer = data.get("steer",0.0)
	_seat(data.get("seated",false))
	model.animate(car,seated,0,0)

func snapshot() -> Dictionary:
	if not car:
		return {}
	return {"position":car.position,"yaw":car.rotation.y,"paint":paint,"grime":grime,
		"plate":plate,"chase":chase,"seated":seated,"gear":car.gear,"steer":car.steer,
		"velocity":_velocity if car.freeze else car.linear_velocity,
		"spin":_yaw_rate if car.freeze else car.angular_velocity.y}

func set_playing(active: bool) -> void:
	playing = active
	if not car:
		return
	driver.active = active and not seated
	var stop := not active or not seated
	if stop!=car.freeze:
		if stop:
			_velocity = car.linear_velocity if seated else Vector3.ZERO
			_yaw_rate = car.angular_velocity.y if seated else 0.0
		car.freeze = stop
		if not stop:
			car.linear_velocity = _velocity
			car.angular_velocity = Vector3.UP*_yaw_rate
			car.sleeping = false
	sound.running(not stop)

func _seat(value: bool) -> void:
	seated = value
	driver.collider.disabled = value
	driver.hurt_shape.disabled = value
	driver.visible = not value
	driver.velocity = Vector3.ZERO
	if value:
		camera.make_current()
		_sync()
	else:
		driver.camera.make_current()
	set_playing(playing)

func near_door() -> bool:
	if not car:
		return false
	var local := car.to_local(driver.position)
	return absf(local.x)<2.45 and absf(local.z)<1.65 and absf(local.y)<1.4

func _clear_space(point: Vector3, size: Vector3, yaw: float, exclude: Array[RID]) -> bool:
	var shape := BoxShape3D.new()
	shape.size = size
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(Vector3.UP,yaw),point)
	query.collision_mask = 3
	query.exclude = exclude
	return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func relocate() -> bool:
	if seated:
		return false
	for distance: float in [4.1,6.7,9.5]:
		for axis: Vector3 in [-driver.basis.z,driver.basis.z,driver.basis.x,-driver.basis.x]:
			var at := driver.position+axis*distance
			at.y = car.spec.ride_height
			if maxf(absf(at.x),absf(at.z))>247 or (at.x>10 and at.x<26 and at.z>32 and at.z<68):
				continue
			if _clear_space(at+Vector3.UP*.4,Vector3(1.9,1.48,4.45),driver.rotation.y,[car.get_rid()]):
				spawn(driver,car.snow,{"position":at,"yaw":driver.rotation.y})
				return true
	return false

func interact() -> String:
	if not seated:
		if near_door():
			_look = Vector2.ZERO
			_seat(true)
			sound.effect("door")
			sound.effect("start")
		return ""
	if car.linear_velocity.length()>.7:
		return "Сначала остановитесь"
	for side: int in [-1,1]:
		var point := car.to_global(Vector3(side*1.51,0,-.26))
		point.y = maxf(.08,car.snow.amount(point)+.02)
		var ray := PhysicsRayQueryParameters3D.create(car.position+Vector3.UP*.6,point+Vector3.UP,1,[car.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		if _clear_space(point+Vector3.UP*.91,Vector3(.75,1.8,.75),0,[driver.get_rid()]):
			driver.position = point
			driver.rotation.y = car.rotation.y+side*PI/2
			driver.camera.rotation.x = -.19
			_seat(false)
			sound.effect("door")
			return ""
	return "Двери заблокированы"

func _unhandled_input(event: InputEvent) -> void:
	if playing and seated and event is InputEventMouseMotion:
		_look -= event.screen_relative*driver.sensitivity
		_look.y = clampf(_look.y,-.65,.42)
		if not chase:
			_look.x = clampf(_look.x,-1.63,1.63)

func switch_view() -> void:
	chase = not chase
	_look = Vector2.ZERO
	_sync()

func _sync() -> void:
	driver.position = car.position-Vector3.UP*car.spec.ride_height
	camera.far = driver.camera.far
	if chase:
		var anchor := car.position+Vector3.UP*.83
		var offset := Vector3(0,1.73,6.15).rotated(Vector3.RIGHT,_look.y)
		var end := anchor+offset.rotated(Vector3.UP,car.rotation.y+_look.x)
		var ray := PhysicsRayQueryParameters3D.create(anchor,end,1,[car.get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			end = hit.position+end.direction_to(anchor)*.19
		camera.position = end
		camera.look_at(anchor)
		camera.fov = 67
	else:
		camera.position = car.to_global(Vector3(-.35,.779,.146))
		camera.rotation = Vector3(-.215+_look.y,car.rotation.y+_look.x,car.roll*.39)
		camera.fov = 79

func _physics_process(dt: float) -> void:
	if not seated or not playing:
		return
	var pedal := Input.get_axis("move_back","move_forward")
	var turn := Input.get_axis("move_right","move_left")
	car.drive(dt,pedal,turn,Input.is_action_pressed("jump"))
	_contact.check(car,dt)
	_sync()
	sound.mix_drive(car)

func _process(dt: float) -> void:
	if car and playing:
		model.animate(car,seated,car.position.distance_to(driver.position),dt)
		mirror.visible = seated and not chase
		if mirror.visible:
			mirror.refresh(dt)

func dashboard() -> String:
	var label := "R" if car.gear<0 else str(car.gear)
	var key := InputMap.action_get_events("jump")[0] as InputEventKey
	var brake_key := "Пробел" if key.physical_keycode==KEY_SPACE else OS.get_keycode_string(key.physical_keycode)
	return "%03d км/ч   •   %s     C   Камера     %s   Ручник     E   Выйти" % [roundi(car.linear_velocity.length()*3.6),label,brake_key]
