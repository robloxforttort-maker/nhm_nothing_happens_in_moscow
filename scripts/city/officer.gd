class_name PatrolOfficer
extends RefCounted

var actor: StreetActor
var unit: RoadCar
var station: Node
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

func spawn(dept: Node, vehicle: RoadCar, where: Vector3, traffic_post: bool, number: int) -> void:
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
	var drawn := player.weapon != null and player.visible
	cooldown = maxf(0,cooldown-dt)
	search += dt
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
		if visible_time<=0: seen = false
	actor.weapon.visible = drawn and seen
	if checking and (not seen or not drawn):
		station.inspect(self,dt)
		return
	if gai and not seen and station.post_duty(self,dt): return
	if not seen:
		var goal := last+Vector3(cos(floor(search/4)+side)*7,0,sin(floor(search/4)+side)*7)
		WitnessReport.walk(actor,goal,1.56 if actor.position.distance_to(goal)>1 else 0.,dt)
		return
	if not warning:
		game.record("Милиция! Стойте!   H — сдаться")
		station.shout("Милиция! Стойте!")
		unit.audio.effect("radio")
		warning = true
		cooldown = 1.65
	if view and drawn and distance<24:
		var shelter := unit.car.position+unit.car.basis.z*side*2.55 if is_instance_valid(unit) else last
		var blocked := _bystander(eye,target)
		if blocked or (actor.weapon.reloading and actor.position.distance_to(shelter)<9):
			var move := shelter if not blocked else actor.position+actor.basis.x*side*2.
			WitnessReport.walk(actor,move,2.4,dt)
			return
		actor.velocity = Vector3.ZERO
		actor.rotation.y = atan2(eye.x-target.x,eye.z-target.z)
		actor.rig.animate(dt,0,true)
		if cooldown<=0 and attack<=0:
			actor.weapon.try_fire(eye,eye.direction_to(target),actor.ignore)
			cooldown = randf_range(.85,1.48)
	elif view and distance<2.3 and not drawn and cooldown<=0:
		station.arrest()
	else:
		WitnessReport.walk(actor,last,3.22,dt)

func _bystander(origin: Vector3, target: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(origin,target,4,actor.ignore)
	query.collide_with_areas = true
	var result := actor.get_world_3d().direct_space_state.intersect_ray(query)
	if not result or not result.collider is Hitbox: return false
	return result.collider.health!=station.game.player.health
