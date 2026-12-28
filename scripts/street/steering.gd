class_name StreetSteering
extends RefCounted
var paths: Footpaths
var _way := PackedVector2Array()
var _index := 0
var _refresh := 0.0
var _goal := Vector3.INF
var _avoid := Vector3.ZERO
var _scan := 0.0

func steer(actor: CharacterBody3D, goal: Vector3, dt: float) -> Vector3:
	var here := actor.global_position
	var direct := (goal-here).slide(Vector3.UP)
	if paths == null or direct.length()<1.1:
		return direct.normalized()
	_refresh -= dt
	_scan -= dt
	if _refresh<=0 or _goal.distance_to(goal)>2.5:
		_goal = goal
		_refresh = 0.85
		_way = paths.path(here,goal)
		_index = 1
	var point := Vector2(here.x,here.z)
	while _index<_way.size() and point.distance_to(_way[_index])<0.45:
		_index += 1
	if _index<_way.size():
		var step := _way[_index]-point
		direct = Vector3(step.x,0,step.y)
	# Соседей обходим справа, не меняя глобальную цель.
	if _scan<=0:
		_scan = 0.18
		_avoid = Vector3.ZERO
		for other: StreetActor in actor.get_tree().get_nodes_in_group("street"):
			if other==actor or other.rig.fallen:
				continue
			var gap := here-other.global_position
			if gap.length_squared()<1.85 and direct.dot(gap)<0:
				_avoid += (Vector3.UP.cross(gap).normalized()+gap.normalized()*0.25)*(1.5-gap.length())
	return (direct.normalized()+_avoid).normalized()
