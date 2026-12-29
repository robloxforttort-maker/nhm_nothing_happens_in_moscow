class_name Coachwork
extends Node3D
const COLORS := ["e6e1d4","842532","c0a582","243956","375748","dfab39"]
const MODEL := preload("res://scenes/vehicle/sedan.scn")
var body := MODEL.instantiate() as Node3D
var wheels: Array[Node3D] = []
var spin := 0.0
var far := false

func setup(color: int, grime: float, registration: String) -> void:
	add_child(body)
	var enamel := StandardMaterial3D.new()
	enamel.albedo_color = Color(COLORS[color])
	enamel.metallic = .31
	enamel.roughness = .22+.14*grime
	for part: MeshInstance3D in body.get_children():
		# Тени корпуса и крыши достаточны для мелких деталей и салона.
		if part.name not in ["Shell","Roof","Hood","Boot","FarBody","FarWheels"]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for index: int in part.mesh.get_surface_count():
			var mat := part.mesh.surface_get_material(index)
			if mat.resource_name=="Enamel":
				part.set_surface_override_material(index,enamel)
			elif mat.resource_name in ["Salt","Oxide"]:
				var dirt := mat.duplicate() as StandardMaterial3D
				dirt.albedo_color = enamel.albedo_color.lerp(dirt.albedo_color,grime)
				part.set_surface_override_material(index,dirt)
	for id: String in ["FrontLeft","FrontRight","RearLeft","RearRight"]:
		wheels.append(body.get_node(id))
	for side: int in [-1,1]:
		var plate := MoscowPlate.new()
		body.add_child(plate)
		plate.position = Vector3(0,.666 if side>0 else .364,2.032 if side>0 else -2.101)
		plate.rotation.y = 0 if side>0 else PI
		plate.build(registration)
	_lod(false)

func _lod(distant: bool) -> void:
	far = distant
	for part: Node3D in body.get_children():
		part.visible = String(part.name).begins_with("Far")==far

func animate(car: SedanChassis, seated: bool, distance: float, dt: float) -> void:
	if far!=(distance> (30 if far else 36)):
		_lod(not far)
	if far:
		return
	var speed := car.linear_velocity.dot(-car.global_basis.z)
	body.get_node("Snow").visible = not seated
	body.rotation = Vector3(car.pitch,0,car.roll)
	body.get_node("Speed").rotation.z = 2.3-4.6*absf(speed)*3.6/160
	body.get_node("RPM").rotation.z = 2.3-(4.6*car.rpm/8000 if seated else 0.0)
	body.get_node("Wheel").rotation.z = car.steer*5.5
	spin = fmod(spin-speed*dt/car.spec.radius,TAU)
	for i: int in wheels.size():
		var wheel := wheels[i]
		wheel.basis = body.basis.inverse()*Basis(Vector3.UP,car.steer if i<2 else 0.0)*Basis(Vector3.RIGHT,spin)
		wheel.position = body.basis.inverse()*(car.mounts[i]+Vector3.UP*car.spec.radius)
