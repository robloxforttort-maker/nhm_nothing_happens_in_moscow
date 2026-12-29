class_name ShopShift
extends Node3D

const JOBS := [Occupation.Role.SELLER,Occupation.Role.CASHIER,Occupation.Role.CLERK]
const STATIONS := [Vector3.ZERO,Vector3.BACK*1.75,Vector3(0.46,0,-3.8)]
var staff: Array[StreetActor] = []
var shutters: Array[StaticBody3D] = []
var opened := true
var present := 0

var threats: Dictionary = {}
var buttons: Array[MeshInstance3D] = []
var doors: Array[Node3D] = []

func _ready() -> void:
	var session: SessionEvents = get_node("/root/GameManager")
	session.aim_threat.connect(alarm_for)
	session.player_fired.connect(heard)
	for i: int in [1,2]:
		var z: float = Shops.CENTERS[i]
		buttons.append(ServiceArt.block(self,Vector3(19.48,1.095,z+1.2),Vector3(.15,.094,.15),"e22019"))
		var hinge := AnimatableBody3D.new()
		hinge.sync_to_physics = false
		var panel := CollisionShape3D.new()
		var leaf := BoxShape3D.new()
		leaf.size = Vector3(.13,2.34,1.5)
		panel.shape = leaf
		panel.position = Vector3(0,1.17,.75)
		hinge.add_child(panel)
		add_child(hinge)
		hinge.position = Vector3(23.8,0,z+1.85)
		ServiceArt.block(hinge,Vector3(0,1.17,.75),Vector3(.13,2.34,1.5),"564638")
		ServiceArt.block(hinge,Vector3(-.112,1.13,1.29),Vector3(.16,.065,.19),"b39c67")
		doors.append(hinge)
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
	threats.clear()
	for hinge: Node3D in doors: hinge.rotation.y = 0
	for button: MeshInstance3D in buttons: button.position.y = 1.095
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
	if delta>0:
		for index: int in threats: respond(index,delta)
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
			if worker._reaction>0 or threats.has(i/3):
				continue
			worker.rig.animate(delta,0,false)
			Occupation.work(worker.rig,JOBS[i%3],distance<4)
			worker.rotation.y = lerp_angle(worker.rotation.y,atan2(worker.position.x-eye.x,worker.position.z-eye.z) if distance<4 else PI/2,delta*4)

func available(store: Shops.Store,hour: float) -> bool:
	if store==Shops.Store.NONE or not Shops.open_at(hour):
		return false
	var seller := staff[(store-1)*3]
	return not threats.has(store-1) and is_instance_valid(seller) and not seller.rig.fallen and seller._reaction<=0

func heard() -> void:
	for person: StreetActor in staff:
		if person.position.distance_to(person.session.player.position)<10 and person.has_sight(person.session.player.camera.global_position):
			alarm_for(person)

func alarm_for(person: StreetActor) -> void:
	if not staff.has(person) or not opened: return
	var index := staff.find(person)/3
	if not threats.has(index): threats[index] = 0.

func respond(index: int, dt: float) -> void:
	var cashier := staff[index*3+1]
	if cashier.rig.fallen: return
	var player := cashier.session.player
	var watched := player.weapon and player.weapon.aiming and cashier.has_sight(player.camera.global_position) and -player.camera.global_basis.z.dot(player.camera.global_position.direction_to(cashier.position+Vector3.UP))>.8
	var stage: float = threats[index]
	var z: float = Shops.CENTERS[index+1]
	if stage<1.:
		cashier.rig.animate(dt,0,false)
		cashier.rig.hips.position.y = .51
		cashier.rig.torso.rotation.x = -.32
		if watched: return
		cashier.rig.hands[0].rotation.x = 1.42
		threats[index] += dt
		if threats[index]>=1.:
			threats[index] = 1.
			var button := buttons[index]
			button.position.y -= .044
			var sound := AudioStreamPlayer3D.new()
			button.add_child(sound)
			sound.stream = MotorAudio.sounds.alarm
			sound.finished.connect(sound.queue_free)
			sound.play()
			var dept: Node = player.get_parent().militia
			dept.pending.append(dept.evidence(Vector3(16,0,z),"Тревога в магазине","",true))
			doors[index].create_tween().tween_property(doors[index],"rotation:y",1.55,.44)
		return
	if stage>=4: return
	var goal := Vector3(21,0,z+2.6) if stage==1 else Vector3(25,0,z+2.6)
	if stage==3: goal = Vector3(27,0,z-4)
	if cashier.position.distance_to(goal)<.38:
		threats[index] = stage+1
	else:
		WitnessReport.walk(cashier,goal,2.95,dt)
