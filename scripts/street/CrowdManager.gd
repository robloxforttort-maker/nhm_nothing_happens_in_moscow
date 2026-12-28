class_name CrowdManager
extends Node3D
@onready var session: SessionEvents = get_node("/root/GameManager")

const WALKER := preload("res://scenes/street/NPC.tscn")
const GUARD := preload("res://scenes/street/NPC_Armed.tscn")
var _refresh := 0.0
var far_models := MultiMesh.new()
var used := 0
var budget := PopulationBudget.new()
var paths: Footpaths
var residents: Dictionary = {}
var _serial := 0

func _ready() -> void:
	# Три улицы, по два тротуара и три отрезка между перекрёстками.
	for street: int in [-100,0,100]:
		for side: int in [-1,1]:
			for z: int in [19,47,80]:
				var start := Vector3(street + 8.15*side,0,z)
				var guard := side == 1 and z != 47
				var cover := Vector3(street+4,0,z)
				if z == 47:
					_spawn(start-Vector3.BACK*6,start-Vector3.BACK*2,false,cover)
				else:
					_spawn(start,start+Vector3.BACK*6,guard,cover)
				_spawn(start+Vector3.BACK*9,start+Vector3.BACK*12,false,cover)
	# Дополнительные прохожие вдоль домов и во дворах возле скамеек.
	for x: int in [-50,50]:
		for z: int in [-50,50,150]:
			_spawn(Vector3(x-12,0,z),Vector3(x+12,0,z),false,Vector3.ZERO)
			_spawn(Vector3(x-8,0,z-42),Vector3(x+8,0,z-42),false,Vector3.ZERO)
	# Длинные маршруты вдоль витрин и в соседних кварталах. Старые номера сохранены.
	for street: int in [0,-100,100,-200,200]:
		for side: int in [-1,1]:
			for section: int in [0,-100,100,-200]:
				if budget.density==0 and (street!=0 or section!=0):
					continue
				var count := (4 if street==0 else 2)+(1 if budget.density==2 else 0)
				for i: int in count:
					var z := section+14.0+fmod(i*23+abs(street)*0.07+side*4+90,74)
					var lane := Vector3(street+side*(7.17+0.79*(i%2)),0,z)
					_spawn(lane,Vector3(lane.x,0,section+(84 if z<section+50 else 14)),false,Vector3.ZERO)
	for side: int in [-1,1]:
		for z: int in [32,38,46,53,60,68]:
			_spawn(Vector3(side*7.1,0,z),Vector3(side*7.9,0,92-z),false,Vector3.ZERO)
	# Один пакет дальних силуэтов на весь район, обновление около четырёх раз в секунду.
	var group := MultiMeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	group.material_override = material
	group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far_models.mesh = BoxMesh.new()
	far_models.transform_format = MultiMesh.TRANSFORM_3D
	far_models.use_colors = true
	far_models.instance_count = get_child_count()*4
	group.multimesh = far_models
	add_child(group)
	_update_distance()

func _spawn(a: Vector3,b: Vector3,guard: bool,cover: Vector3) -> void:
	_serial += 1
	if budget.density==0 and _serial%3==0 and not guard:
		return
	var actor := (GUARD if guard else WALKER).instantiate() as StreetActor
	actor.serial = _serial
	actor.steering.paths = paths
	actor.job = Occupation.Role.GUARD if guard else (Occupation.Role.JANITOR if _serial%11==0 else Occupation.Role.RESIDENT)
	actor.route = PackedVector3Array([a,b])
	actor.shelter = cover
	actor.position = a
	var saved: Variant = residents.get(_serial)
	if saved is Vector3 and saved.is_finite() and saved.distance_to(a)<90:
		actor.position = saved
	if _serial>48 and paths:
		var cell := paths.nearest(actor.position)
		var placed := false
		for attempt: int in 12:
			var point := Vector3(cell.x,0,cell.y)
			var clear := point.distance_to(session.player.position)>1.4
			for other: StreetActor in get_children():
				if other.position.distance_squared_to(point)<1.65:
					clear = false
					break
			if clear:
				placed = true
				actor.position = point
				break
			cell = paths.nearest(point+Vector3.BACK*2)
		if not placed:
			actor.free()
			return
	add_child(actor)

func _process(delta: float) -> void:
	_refresh -= delta
	if _refresh <= 0:
		_refresh = 0.28
		_update_distance()

func _update_distance() -> void:
	used = 0
	var group: Array[StreetActor] = []
	for child: Node in get_children():
		if child is StreetActor and not child.rig.fallen:
			group.append(child)
	budget.adjust(Engine.get_frames_per_second())
	budget.select(group,session.player.global_position)
	for child: Node in get_children():
		var actor := child as StreetActor
		if actor == null or actor.rig.fallen:
			continue
		var distance := actor.global_position.distance_to(session.player.global_position)
		if actor.rig.detailed.visible or distance >= 130:
			continue
		var at := actor.transform
		_piece(at,Vector3.UP*1.25,Vector3(0.62,0.7,0.36),actor.rig.trim)
		_piece(at,Vector3.UP*1.8,Vector3(0.29,0.35,0.31),actor.rig.skin)
		for side: int in [-1,1]:
			_piece(at,Vector3(side*0.15,0.47,0),Vector3(0.18,0.94,0.21),PedestrianRig.METAL)
	far_models.visible_instance_count = used

func _piece(at: Transform3D, offset: Vector3, size: Vector3, tint: Color) -> void:
	far_models.set_instance_transform(used,at*Transform3D(Basis.from_scale(size),offset))
	far_models.set_instance_color(used,tint)
	used += 1

func snapshot() -> Dictionary:
	var data := residents.duplicate()
	for child: Node in get_children():
		if child is StreetActor and not child.rig.fallen:
			data[child.serial] = child.position
	return data
