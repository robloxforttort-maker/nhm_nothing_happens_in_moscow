class_name Glazing
extends RefCounted
## Боковая геометрия импортирована единой деталью. Передняя и задняя створки независимы.
var body: Node3D
var materials: Dictionary[String,ShaderMaterial] = {}
var holes: Dictionary = {}
var open := false

func setup(model: Coachwork) -> void:
	body = model.body
	for id: String in VehicleZone.WINDOWS:
		var pane := body.get_node(id) as MeshInstance3D
		var surface := model.panes.duplicate() as ShaderMaterial
		surface.set_shader_parameter("split",id.begins_with("Side"))
		pane.material_override = surface
		model.finishes.append(surface)
		materials[id] = surface
		holes[id] = PackedVector3Array()

func lower(value: bool) -> void:
	open = value
	materials["SideGlassL"].set_shader_parameter("open_front",value)

func strike(id: String, point: Vector3, direction: Vector3) -> void:
	var local := body.to_local(point)
	if open and id=="SideGlassL" and local.z<.06:
		return
	var marks: PackedVector3Array = holes[id]
	var count := 0
	for other: Vector3 in marks:
		if id.begins_with("Side") and (local.z<.06)!=(other.z<.06):
			continue
		if other.distance_squared_to(local)<.0036:
			return
		count += 1
	if count>=3:
		return
	marks.append(local)
	holes[id] = marks
	_sync(id)
	VehicleEffects.shards(body,point,direction,34 if count==2 else 14)
	body.get_node("/root/SoundManager").play_at("glass",point)

func _sync(id: String) -> void:
	var marks: PackedVector3Array = holes[id]
	var front := 0
	for p: Vector3 in marks:
		if not id.begins_with("Side") or p.z<.06:
			front += 1
	var surface := materials[id]
	surface.set_shader_parameter("gone_front",front>=3)
	surface.set_shader_parameter("gone_back",marks.size()-front>=3)
	surface.set_shader_parameter("count",marks.size())
	var padded := marks.duplicate()
	padded.resize(6)
	surface.set_shader_parameter("strikes",padded)

func restore(saved: Dictionary) -> void:
	for id: String in materials:
		holes[id] = saved.get(id,PackedVector3Array())
		_sync(id)

func shatter(effects: bool) -> void:
	for id: String in materials:
		materials[id].set_shader_parameter("gone_front",true)
		materials[id].set_shader_parameter("gone_back",true)
		if effects:
			var part := body.get_node(id) as MeshInstance3D
			var offset := part.get_aabb().get_center()
			VehicleEffects.shards(body,part.to_global(offset),body.global_basis*offset.normalized(),42)
