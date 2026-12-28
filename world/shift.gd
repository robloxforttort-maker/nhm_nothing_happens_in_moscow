class_name ShopShift
extends Node3D

const JOBS := [Occupation.Role.SELLER,Occupation.Role.CASHIER,Occupation.Role.CLERK]
const STATIONS := [Vector3.ZERO,Vector3.BACK*1.75,Vector3(0.46,0,-3.8)]
var staff: Array[StreetActor] = []
var shutters: Array[StaticBody3D] = []
var opened := true
var present := 0

func _ready() -> void:
	for i: int in [1,2]:
		var z: float = Shops.CENTERS[i]
		var door := StaticBody3D.new()
		add_child(door)
		door.position = Vector3(12.18,1.25,z)
		var collision := CollisionShape3D.new()
		var size := Vector3(0.16,2.5,2.14)
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		door.add_child(collision)
		var gate := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		gate.mesh = box
		gate.material_override = PedestrianRig.surface(Color("4a5152"))
		door.add_child(gate)
		shutters.append(door)
	reset()

func reset() -> void:
	for person: StreetActor in staff:
		if is_instance_valid(person):
			person.free()
	staff.clear()
	for i: int in [1,2]:
		var z: float = Shops.CENTERS[i]
		for station: int in JOBS.size():
			var job: int = JOBS[station]
			var worker := CrowdManager.WALKER.instantiate() as StreetActor
			worker.employee = true
			worker.job = job
			worker.serial = i*12+job
			worker.position = Vector3(20.2,0.03,z) + STATIONS[station]
			worker.rotation.y = PI/2
			add_child(worker)
			staff.append(worker)

func update(delta: float,hour: float,eye: Vector3) -> void:
	opened = Shops.open_at(hour)
	present = 0
	for door: StaticBody3D in shutters:
		# Если покупатель остался внутри, выпускать его после закрытия.
		var closed := not opened and not (eye.x>11.48 and eye.x<24 and absf(eye.z-door.position.z)<7.5)
		door.visible = closed
		door.collision_layer = 1 if closed else 0
	for i: int in staff.size():
		var worker := staff[i]
		if not is_instance_valid(worker) or worker.rig.fallen:
			continue
		var distance := worker.position.distance_to(eye)
		worker.visible = opened and distance<32
		worker.collision_layer = 2 if opened else 0
		if worker.zones[0].collision_layer!=(4 if opened else 0):
			for zone: Hitbox in worker.zones:
				zone.collision_layer = 4 if opened else 0
		if worker.visible:
			present += 1
			if worker._reaction>0:
				continue
			worker.rig.animate(delta,0,false)
			Occupation.work(worker.rig,JOBS[i%3],distance<4)
			worker.rotation.y = lerp_angle(worker.rotation.y,atan2(worker.position.x-eye.x,worker.position.z-eye.z) if distance<4 else PI/2,delta*4)

func available(store: Shops.Store,hour: float) -> bool:
	if store==Shops.Store.NONE or not Shops.open_at(hour):
		return false
	var seller := staff[(store-1)*3]
	return is_instance_valid(seller) and not seller.rig.fallen and seller._reaction<=0
