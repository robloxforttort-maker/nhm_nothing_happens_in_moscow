extends RefCounted
## Дежурная часть. Ориентировка задаёт район поиска, а огонь и задержание
## по-прежнему требуют прямой видимости у конкретного сотрудника.
const RULES := preload("res://resources/response.tres")
var focus := Vector3.ZERO
var sweep := 0
var refresh := 0.
var previous := 0
var contact := 0.
var unseen := 0.
var ram_delay := 0.
var impacts := 0

static func road(point: Vector3) -> Vector3:
	var cross := RoadSignals.crossing(point)
	if absf(point.x-cross.x)<absf(point.z-cross.z):
		return Vector3(cross.x,0,clampf(point.z,-240,240))
	return Vector3(clampf(point.x,-240,240),0,cross.z)

# Сначала выходим на поперечную улицу, затем на нужную продольную.
static func waypoint(at: Vector3, goal: Vector3) -> Vector3:
	var a := road(at)
	var b := road(goal)
	var corner := RoadSignals.crossing(at)
	var end := RoadSignals.crossing(goal)
	var vertical := absf(at.x-corner.x)<absf(at.z-corner.z)
	var end_vertical := absf(goal.x-end.x)<absf(goal.z-end.z)
	if absf(a.x-b.x)<.1 and absf(a.x-corner.x)<.1: return b
	if absf(a.z-b.z)<.1 and absf(a.z-corner.z)<.1: return b
	if vertical!=end_vertical:
		corner = Vector3(a.x,0,b.z) if vertical else Vector3(b.x,0,a.z)
		if at.distance_to(corner)>4: return corner
		return b
	if vertical: corner.z = end.z
	else: corner.x = end.x
	if at.distance_to(corner)>4: return corner
	return end if at.distance_to(end)>4 else b

func update(dept: Node, dt: float) -> void:
	ram_delay -= dt
	contact -= dt
	refresh -= dt
	var level: int = dept.level
	if previous!=level:
		previous = level
		refresh = 0
		sweep = 0
		contact = 0
		unseen = 0
	if not level or refresh>0: return
	var game: Node = dept.game
	var ride: Ride = game.ride
	var actual: Vector3 = ride.car.position if ride.seated else game.player.position
	unseen += RULES.search_interval
	refresh = RULES.search_interval
	sweep += 1
	# Федеральная ориентировка периодически уточняет квартал даже без вызова.
	focus = dept.last_seen
	if level==3:
		focus = actual.snapped(Vector3(12,1,12))
		if ride.seated and not dept.files.get("removed",[]).has(ride.plate):
			focus = actual+ride.car.linear_velocity.limit_length(22)*.7
	for patrol: RoadCar in dept.teams+[dept.gai.mobile]:
		if patrol.parked or patrol.car.position.distance_to(actual)>68: continue
		var at := patrol.car.position+Vector3.UP*.96
		var ray := PhysicsRayQueryParameters3D.create(at,actual+Vector3.UP*.87,1,[patrol.car.get_rid(),ride.car.get_rid()])
		if patrol.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			unseen = 0
			focus = actual
			contact = refresh+.4
			dept.observe(actual)
			break
	for agent: PatrolOfficer in dept.officers:
		if not agent.active() or agent.checking or agent.seen: continue
		if agent.last.distance_to(focus)>12: agent.search = 0
		agent.last = focus

func sector(index: int) -> Vector3:
	if index==0 or contact>0: return focus
	# После местного обхода экипажи последовательно проверяют все 25 перекрёстков.
	if previous<3 and unseen>20:
		var cell := (int(unseen/12.)+index*7)%25
		var row := cell/5
		var column := cell%5 if row%2==0 else 4-cell%5
		return Vector3((column-2)*100,0,(row-2)*100)
	var radius := 26. if previous==3 else minf(190.,40.+floorf(sweep/5.)*38.)
	var offset := Vector3.RIGHT.rotated(Vector3.UP,PI*.5*(index+sweep/5))*radius
	return (focus+offset).clamp(Vector3(-239,0,-239),Vector3(239,0,239))

func steer(unit: RoadCar, index: int, game: Node) -> void:
	var ride: Ride = game.ride
	var target := sector(index)
	var spot := unit.car.position
	var close := ride.seated and spot.distance_to(ride.car.position)<35
	if close and (previous==3 or contact>0):
		target = ride.car.position+ride.car.linear_velocity.limit_length(18)*.23
	var point := waypoint(spot,target)
	if spot.distance_to(point)<5 and not close:
		point = waypoint(spot,sector(index+1))
	if close and target.distance_to(point)<5: point = target
	unit.delivery = false
	unit.desired = RULES.patrol_speed if previous==3 or contact>0 else 12.
	if -unit.car.basis.z.dot(spot.direction_to(point))<.65: unit.desired = 4.
	unit.route = PackedVector3Array([Vector3(point.x,.425,point.z)])
	unit.index = 0
	if unit.has_meta("crew"): unit.set_meta("crew",focus)
	unit.ramming = previous==3 and ride.seated and not ride.boarding and (ride.car.linear_velocity.length()>1. or unit.speed>5.)

# Импульс только при физическом контакте с занятым автомобилем.
func bump(ride: Ride, source: Node3D, speed: float, sound: MotorAudio, length: float) -> bool:
	if previous!=3 or not ride.seated or ride.boarding or ram_delay>0 or speed<4: return false
	var forward := -source.basis.z
	var space := source.get_world_3d().direct_space_state
	for side: float in [0.,-.72,.72]:
		var at := source.position+Vector3.UP*(.7-source.position.y)+source.basis.x*side
		var query := PhysicsRayQueryParameters3D.create(at,at+forward*(length+.32),3,[source.get_rid()])
		var hit := space.intersect_ray(query)
		if not hit or hit.collider!=ride.car: continue
		var closing := speed-ride.car.linear_velocity.dot(forward)
		if closing<2.: return false
		var impulse := forward*clampf(closing*.65,2.,RULES.ram_push)*ride.car.mass
		ride.car.apply_impulse(impulse,(hit.position-ride.car.position).slide(Vector3.UP)*.56)
		ride.damage._crash(hit.position,minf(closing,11.))
		sound.effect("bump",-4)
		impacts += 1
		ram_delay = RULES.ram_pause
		return true
	return false
