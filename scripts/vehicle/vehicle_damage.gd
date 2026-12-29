class_name VehicleDamage
extends Node3D

enum Stage { INTACT, IGNITED, BURNING, WRECK }
var car: SedanChassis
var model: Coachwork
var driver: Walker
var occupant := Hitbox.new()
var seated := false
var glazing := Glazing.new()
var panels := BodyDamage.new()
var zones: Array[VehicleZone] = []
var state := Stage.INTACT
var remaining := 0.0
var smoke: CPUParticles3D
var flame: CPUParticles3D
var light := OmniLight3D.new()
var _blackened := false
var _air := 0.0

func setup(chassis: SedanChassis, art: Coachwork, player: Walker, saved: Dictionary) -> void:
	car = chassis
	model = art
	driver = player
	panels.model = model
	add_to_group("sedan_damage")
	glazing.setup(model)
	for id: String in ["Shell","Roof","Hood","Boot","FrontBumper","RearBumper","Grille","Lights","Tail",
			"FrontDoorL","FrontDoorR","RearDoorL","RearDoorR","FrontWingL","FrontWingR","RearWingL","RearWingR",
			"Windshield","RearGlass","SideGlassL","SideGlassR"]:
		var part := model.body.get_node(id) as MeshInstance3D
		var surface := part.mesh.create_trimesh_shape()
		surface.backface_collision = true
		panels.zones[id] = _zone(part,id,surface)
	for i: int in model.wheels.size():
		var tire := CylinderShape3D.new()
		tire.radius = car.spec.radius
		tire.height = .19
		var wheel := _zone(model.wheels[i],"Tire%d"%i,tire)
		wheel.rotation.z = PI/2
	var reservoir := BoxShape3D.new()
	reservoir.size = Vector3(.065,.19,.26)
	_zone(model.body,"Reservoir",reservoir).position = Vector3(.794,.699,.968)
	occupant.collision_layer = 0
	occupant.collision_mask = 0
	occupant.health = player.health
	occupant.part = HealthComponent.Part.TORSO
	var torso := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .208
	capsule.height = .78
	torso.shape = capsule
	occupant.add_child(torso)
	add_child(occupant)
	smoke = VehicleEffects.plume(self,Vector3(0,.48,-1.28),false)
	flame = VehicleEffects.plume(self,Vector3(.5,.37,1.22),true)
	light.light_color = Color("ff6720")
	light.omni_range = 4
	light.position = Vector3(.5,.65,1.2)
	add_child(light)
	car.crashed.connect(_crash)
	car.flats = int(saved.get("flats",0)) & 15
	car.motor_health = clampf(saved.get("motor",100.),0,100)
	state = clampi(saved.get("stage",0),0,3) as Stage
	remaining = saved.get("remaining",0.)
	panels.restore(saved)
	glazing.restore(saved.get("holes",{}))
	if state>=Stage.BURNING:
		glazing.shatter(false)
		car.position.y = car.spec.ride_height
	_refresh()

func _zone(parent: Node3D, id: String, shape: Shape3D) -> VehicleZone:
	var zone := VehicleZone.new()
	zone.setup(id,shape)
	parent.add_child(zone)
	zone.struck.connect(_strike)
	zones.append(zone)
	return zone

func snapshot() -> Dictionary:
	return {"flats":car.flats,"motor":car.motor_health,"stage":state,"remaining":remaining,
		"marks":panels.marks,"dents":panels.dents,"lamps":panels.lamps,"holes":glazing.holes}

func seat(on: bool, outside: bool) -> void:
	seated = on
	occupant.position = Vector3(-1.01 if outside else -.35,.55,.02)
	occupant.collision_layer = 4 if on else 0
	glazing.lower(outside)

func show_zones(on: bool) -> void:
	for zone: VehicleZone in zones:
		zone.debug(on)

func _strike(id: String, hit: DamageInfo, normal: Vector3) -> void:
	if state>=Stage.BURNING:
		return
	if id in VehicleZone.WINDOWS:
		glazing.strike(id,hit.position,hit.direction)
		return
	if id.begins_with("Tire"):
		car.flats |= 1<<int(id.right(1))
		return
	var p := model.body.to_local(hit.position)
	panels.puncture(p,model.body.global_basis.inverse()*normal)
	if id=="Reservoir":
		ignite()
	elif id in ["Lights","Tail"]:
		panels.lamp_hit(p)
	elif p.z<-.94:
		car.motor_health = maxf(0,car.motor_health-hit.amount*.94)
	_refresh()

func _crash(point: Vector3, strength: float) -> void:
	if state>=Stage.BURNING or strength<3:
		return
	var p := model.body.to_local(point)
	var depth := minf(.54,(strength-2.5)*.025)
	panels.crush(p,depth)
	if p.z<-.8:
		car.motor_health = maxf(0,car.motor_health-depth*145)
	_refresh()

func ignite() -> void:
	if state!=Stage.INTACT:
		return
	state = Stage.IGNITED
	remaining = car.spec.ignition_delay
	_refresh()

func _refresh() -> void:
	var burning := state in [Stage.IGNITED,Stage.BURNING]
	flame.emitting = burning
	light.visible = burning
	smoke.emitting = (car.motor_health<=55 and state!=Stage.WRECK) or burning
	smoke.visible = smoke.emitting
	flame.visible = flame.emitting
	if state>=Stage.BURNING and not _blackened:
		_blackened = true
		car.motor_health = 0
		var charred := StandardMaterial3D.new()
		charred.albedo_color = Color("211f20")
		charred.roughness = 1.
		for part: Node3D in model.body.get_children():
			if part is MeshInstance3D and not String(part.name) in VehicleZone.WINDOWS:
				part.material_override = charred
		flame.position = Vector3(0,.62,-.2)
		flame.emission_box_extents = Vector3(.63,.12,1.65)

func advance(dt: float) -> void:
	if state==Stage.INTACT or state==Stage.WRECK:
		return
	remaining -= dt
	light.light_energy = 2.3+sin(remaining*29)*.7
	if _air>0:
		_air -= dt
		if _air<=0:
			car.freeze = true
			car.position.y = car.spec.ride_height
			car.linear_velocity = Vector3.ZERO
	if remaining>.00001:
		return
	if state==Stage.IGNITED:
		_explode()
	else:
		state = Stage.WRECK
		_refresh()

func _explode() -> void:
	state = Stage.BURNING
	remaining = car.spec.burn_seconds
	glazing.shatter(true)
	_refresh()
	VehicleEffects.flash(self)
	car.freeze = false
	car.sleeping = false
	car.linear_velocity = Vector3.UP*4.9
	_air = 1.08
	for audio: Node in car.get_children():
		if audio is MotorAudio:
			audio.running(false)
			audio.effect("blast",0)
	for group: String in ["street","staff","officers","contacts"]:
		for person: StreetActor in get_tree().get_nodes_in_group(group):
			if person.visible:
				_blast(person.health,person.rig.hips.global_position)
	if seated:
		driver.health.apply_damage(HealthComponent.Part.TORSO,DamageInfo.new(driver.health.max_health,driver.position,Vector3.UP))
	else:
		_blast(driver.health,driver.global_position+Vector3.UP)
	for nearby: VehicleDamage in get_tree().get_nodes_in_group("sedan_damage"):
		if nearby!=self and global_position.distance_to(nearby.global_position)<car.spec.blast_radius:
			nearby.ignite()

func _blast(health: HealthComponent, point: Vector3) -> void:
	var amount := 135.*maxf(0,1.-global_position.distance_to(point)/car.spec.blast_radius)
	if amount>0 and health.health>0:
		var hit := DamageInfo.new(amount,point,global_position.direction_to(point))
		hit.source = car
		hit.kind = "blast"
		health.apply_damage(HealthComponent.Part.TORSO,hit)
