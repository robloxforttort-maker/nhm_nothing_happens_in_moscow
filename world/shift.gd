class_name ShopShift
extends Node3D

const JOBS := [Occupation.Role.SELLER,Occupation.Role.CASHIER,Occupation.Role.CLERK]
const STATIONS := [Vector3.ZERO,Vector3.BACK*1.75,Vector3(0.46,0,-3.8)]
var staff: Array[PedestrianRig] = []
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
		for station: int in JOBS.size():
			var job: int = JOBS[station]
			var worker := PedestrianRig.new()
			add_child(worker)
			worker.position = Vector3(20.2,0.03,z) + STATIONS[station]
			worker.rotation.y = PI/2
			worker.build(false,i*12+job)
			Occupation.dress(worker,job)
			RigBatch.merge(worker.hips)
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
		var distance := worker.position.distance_to(eye)
		worker.visible = opened and distance<22
		if worker.visible:
			present += 1
			worker.animate(delta,0,false)
			Occupation.work(worker,JOBS[i%3],distance<4)
			worker.rotation.y = lerp_angle(worker.rotation.y,atan2(worker.position.x-eye.x,worker.position.z-eye.z) if distance<4 else PI/2,delta*4)
