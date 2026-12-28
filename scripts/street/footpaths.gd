class_name Footpaths
extends RefCounted
## Одна метровая сетка на район. Радиус пешехода учитывается при разметке препятствий.
var grid := AStarGrid2D.new()

func build(body: StaticBody3D) -> void:
	grid.region = Rect2i(-249,-249,499,499)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for collider: CollisionShape3D in body.get_children():
		var half := (collider.shape as BoxShape3D).size/2
		var p := collider.position
		if p.y-half.y>1.98 or p.y+half.y<0.05:
			continue
		var a := Vector2i(ceili(p.x-half.x-0.4),ceili(p.z-half.z-0.4))
		var b := Vector2i(floori(p.x+half.x+0.4),floori(p.z+half.z+0.4))
		grid.fill_solid_region(Rect2i(a,b-a+Vector2i.ONE))

func nearest(p: Vector3) -> Vector2i:
	var id := Vector2i(roundi(p.x),roundi(p.z)).clamp(Vector2i(-248,-248),Vector2i(248,248))
	for r: int in 10:
		for x: int in range(-r,r+1):
			for y: int in range(-r,r+1):
				var cell := id+Vector2i(x,y)
				if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):
					return cell
	return id

func path(start: Vector3, goal: Vector3) -> PackedVector2Array:
	return grid.get_point_path(nearest(start),nearest(goal),true)
