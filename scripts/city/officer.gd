class_name PatrolOfficer
extends RefCounted

enum State { PATROL, INVESTIGATE, SEARCH, APPROACH, COVER, FLANK, ARREST, COMBAT, AID }
var state := State.PATROL
var actor: StreetActor
var unit: Node3D
var station: Node
var shield: Area3D
var gai := false
var warning := false
var seen := false
const RULES := preload("res://resources/response.tres")
var attack := 0.
var challenged := false
var immediate := false
var cooldown := 0.
var search := 0.
var last := Vector3.ZERO
var checking := false
var question := 0.
var side := 1
var visible_time := 0.

func spawn(dept: Node, vehicle: Node3D, where: Vector3, traffic_post: bool, number: int) -> void:
	station = dept
	unit = vehicle
	gai = traffic_post
	side = -1 if number%2==0 else 1
	actor = CrowdManager.GUARD.instantiate() as StreetActor
	actor.serial = 4000+number
	actor.job = Occupation.Role.MILITIA
	actor.position = where
	actor.position.y = .08
	actor.steering.paths = dept.game.district.paths
	dept.add_child(actor)
	actor.remove_from_group("street")
	actor.add_to_group("officers")
	actor.assignment = think
	actor.health.vest = RULES.pistol_hits-1
	actor.weapon.visible = false
	ServiceArt.uniform(actor,gai)
	last = where

func active() -> bool:
	return is_instance_valid(actor) and not actor.rig.fallen

func sight(target: Vector3) -> bool:
	var distance := actor.position.distance_to(target)
	if distance>39: return false
	var dir := actor.position.direction_to(target)
	if distance>=7 and -actor.basis.z.dot(dir)<=.08: return false
	var ride: Ride = station.game.ride
	if not ride.seated: return actor.has_sight(target)
	var ray := PhysicsRayQueryParameters3D.create(actor.position+Vector3.UP*1.44,target,1,[ride.car.get_rid()])
	return actor.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func think(dt: float) -> void:
	var game: Node = station.game
	var player: Walker = game.player
	var target := player.vehicle_target.global_position+Vector3.UP*.16 if player.vehicle_target else player.position+Vector3.UP*1.19
	var distance := actor.position.distance_to(target)
	var eye := actor.position+Vector3.UP*1.44
	var view := sight(target)
	if shield:
		var lowered := state==State.COMBAT or state==State.AID
		var point := Vector3(-.52,-.17,-.26) if lowered else Vector3(-.15,-.02,-.73)
		shield.position = shield.position.move_toward(point,dt*3.)
		shield.rotation.y = move_toward(shield.rotation.y,PI*.42 if lowered else 0.,dt*6.)
	var drawn := player.weapon != null and player.visible
	cooldown = maxf(0,cooldown-dt)
	search += dt
	if player.collapse.body: return
	if not drawn:
		challenged = false
		immediate = false
		attack = 0.
	elif view and not challenged:
		game.record("Бросай оружие!   H — сдаться")
		station.shout("Бросай оружие!")
		challenged = true
		warning = true
		attack = RULES.warning
	if immediate: attack = 0
	else: attack = maxf(0,attack-dt)
	if view and (drawn or station.matches(self,distance) or (warning and seen)):
		seen = true
		visible_time = 3
		last = player.position
		station.observe(last)
	else:
		visible_time -= dt
		if visible_time<=0 and seen:
			seen = false
			search = 0
			challenged = false
			immediate = false
	actor.weapon.visible = (drawn and seen) or unit.has_method("unload")
	if actor.stagger>0:
		actor.stagger -= dt
		actor.rig.torso.rotation.x = -.23*sin(8*actor.stagger)
		return
	if not drawn and not checking and aid(dt): return
	if actor.health.health<70 and actor.position.distance_to(unit.car.position)>3 and fmod(search,5.)<2.:
		state = State.COVER
		WitnessReport.walk(actor,unit.car.position+unit.car.basis.x*side*1.7,1.4,dt)
		return
	if checking and (not seen or not drawn):
		state = State.INVESTIGATE
		station.inspect(self,dt)
		return
	if not seen:
		state = State.PATROL
		if gai and (not station.level or station.gai.inspector==self) and station.post_duty(self,dt): return
		state = State.SEARCH
		var goal := search_point()
		WitnessReport.walk(actor,goal,1.76 if actor.position.distance_to(goal)>1 else 0.,dt)
		return
	if not warning:
		game.record("Милиция! Стойте!   H — сдаться")
		station.shout("Милиция! Стойте!")
		unit.audio.effect("radio")
		warning = true
		cooldown = 1.65
	if view and drawn and distance<24:
		var shelter := cover_point(target)
		var predicted := target+player.velocity.limit_length(7)*(distance/RULES.flight_speed)
		var blocked := _bystander(eye,target) or _bystander(eye,predicted)
		var cycle := fmod(search+actor.serial%3,6.)
		if actor.weapon.reloading or actor.weapon.ammo==0 or (cycle<1.4 and not immediate):
			state = State.COVER
			if actor.weapon.ammo==0: actor.weapon.reload()
			WitnessReport.walk(actor,shelter,2.8,dt)
			return
		if blocked or (side>0 and cycle<3.5 and not immediate):
			state = State.FLANK
			var offset := (target-actor.position).normalized().cross(Vector3.UP)*side
			WitnessReport.walk(actor,last+offset*5.-actor.basis.z*1.5,2.7,dt)
			return
		state = State.COMBAT
		# Короткие выходы в сторону между очередями.
		var move := eye.direction_to(target).cross(Vector3.UP)*side
		actor.velocity = move*(1.22 if cycle<4.9 else -.84)
		actor.move_and_slide()
		actor.rotation.y = atan2(eye.x-target.x,eye.z-target.z)
		actor.rig.animate(dt,0,true)
		if cooldown<=0 and attack<=0:
			actor.weapon.try_fire(eye,eye.direction_to(predicted),actor.ignore)
			immediate = false
			cooldown = randf_range(.85,1.48)
	elif view and not drawn and cooldown<=0 and actor.position.distance_to(player.position)<RULES.baton_range and not game.ride.seated and player.collapse.immune<=0:
		var baton := ServiceArt.block(actor.rig.elbows[1],Vector3(0,-.35,-.18),Vector3(.041,.041,.49),"1a191b")
		var swing := actor.create_tween()
		swing.tween_property(actor.rig.hands[1],"rotation:x",2.2,.12)
		swing.tween_property(actor.rig.hands[1],"rotation:x",.65,.12)
		swing.tween_callback(baton.queue_free)
		player.collapse.begin(player,false)
	elif view and (actor.position.distance_to(player.position)<1.5 or (game.ride.seated and game.ride.car.linear_velocity.length()<.7 and distance<2.8)) and not drawn and cooldown<=0:
		state = State.ARREST
		station.arrest()
	else:
		state = State.APPROACH
		var offset := actor.basis.x*side*clampf((distance-2)*.32,0,3)
		WitnessReport.walk(actor,last+offset,3.22,dt)

func cover_point(threat: Vector3) -> Vector3:
	var obstacle: Node3D = unit.car
	var best := actor.position.distance_squared_to(obstacle.position)
	for car: RoadCar in station.game.traffic.cars:
		var cost := actor.position.distance_squared_to(car.car.position)
		if car.parked and cost<best:
			best = cost
			obstacle = car.car
	var away := threat.direction_to(obstacle.position)
	away.y = 0
	var depth := 3.6 if obstacle is AnimatableBody3D else 2.3
	var edge := absf(obstacle.basis.z.dot(away))*depth+absf(obstacle.basis.x.dot(away))*1.3
	var goal := obstacle.position+away.normalized()*edge+away.cross(Vector3.UP)*side*.76
	goal.y = .08
	return goal

func aid(dt: float) -> bool:
	for ally: PatrolOfficer in station.officers:
		var patient := ally.actor
		if not is_instance_valid(patient) or patient.carried or patient.mode!=StreetActor.Mode.DOWN or patient.health.bleeding<=0: continue
		var pelvis := patient.rig.hips.get_parent() as RigidBody3D
		if not pelvis or pelvis.global_position.distance_to(actor.position)>9: continue
		state = State.AID
		var refuge: Vector3 = unit.car.position+unit.car.basis.x*side*1.75
		if actor.position.distance_to(pelvis.global_position)>1.65:
			WitnessReport.walk(actor,pelvis.global_position,2.,dt)
		elif actor.position.distance_to(refuge)>1.:
			patient.attending = 1
			WitnessReport.walk(actor,refuge,1.2,dt)
			pelvis.apply_central_force((actor.position+Vector3.UP*.65-pelvis.global_position)*370.-pelvis.linear_velocity*55.)
		else:
			patient.health.bleeding = 0
		return true
	return false

func search_point() -> Vector3:
	if unit.has_method("unload") and search<8:
		return unit.car.to_global(Vector3(side*2.1,0,actor.serial%5*2.-4.))
	if search<4: return last
	var stage := (int(search/5)+actor.serial)%4
	var point := last+Vector3(side*10,0,8 if stage==1 else -8)
	if stage==0 and station.game.addresses.door.distance_to(last)<35:
		point = station.game.addresses.door
	elif stage==2:
		for car: RoadCar in station.game.traffic.cars:
			if car.parked and car.car.position.distance_to(last)<35:
				point = car.car.position+Vector3.RIGHT*side*2
				break
	elif stage==3: point = last+Vector3(side*23,0,14)
	var cell := actor.steering.paths.nearest(point)
	return Vector3(cell.x,.08,cell.y)

func _bystander(origin: Vector3, target: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(origin,target,4,actor.ignore)
	query.collide_with_areas = true
	var result := actor.get_world_3d().direct_space_state.intersect_ray(query)
	if not result or not result.collider is Hitbox: return false
	return result.collider.health!=station.game.player.health
