class_name Coachwork
extends Node3D
const COLORS := ["e6e1d4","842532","c0a582","243956","375748","dfab39"]
const MODEL := preload("res://scenes/vehicle/sedan.scn")
var body := MODEL.instantiate() as Node3D
var wheels: Array[Node3D] = []
var spin := 0.0
var sag := PackedFloat32Array([0,0,0,0])
var far := false

const STREET := preload("res://scenes/vehicle/street.webp")
var finishes: Array[ShaderMaterial] = []
var panes: ShaderMaterial
var _last_light := -1.0
var _inside := false

func _finish(shader: Shader) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = shader
	surface.set_shader_parameter("street",STREET)
	finishes.append(surface)
	return surface

func setup(color: int, grime: float, registration: String) -> void:
	add_child(body)
	var enamel := _finish(preload("res://scenes/vehicle/paint.gdshader"))
	enamel.set_shader_parameter("enamel",Color(COLORS[color]))
	enamel.set_shader_parameter("grime",grime)
	panes = _finish(preload("res://scenes/vehicle/windows.gdshader"))
	var mirror := _finish(preload("res://scenes/vehicle/windows.gdshader"))
	mirror.set_shader_parameter("silver",true)
	var optic := _finish(preload("res://scenes/vehicle/optics.gdshader"))
	var chrome := _finish(preload("res://scenes/vehicle/optics.gdshader"))
	chrome.set_shader_parameter("reflector",true)
	var surfaces := {"Enamel":enamel,"Salt":enamel,"Glass":panes,"MirrorFace":mirror,"Optic":optic}
	for part: MeshInstance3D in body.get_children():
		# Тени корпуса и крыши достаточны для мелких деталей и салона.
		if part.name not in ["Shell","Roof","Hood","Boot","FarBody","FarWheels"]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for index: int in part.mesh.get_surface_count():
			var mat := part.mesh.surface_get_material(index)
			if surfaces.has(mat.resource_name):
				part.set_surface_override_material(index,surfaces[mat.resource_name])
			elif mat.resource_name=="Chrome" and part.name in ["Lights","Mirrors"]:
				part.set_surface_override_material(index,chrome)
	var shadow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.55,4.62)
	shadow.mesh = plane
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position.y = .039
	var contact := ShaderMaterial.new()
	contact.shader = preload("res://scenes/vehicle/contact.gdshader")
	shadow.material_override = contact
	add_child(shadow)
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

func animate(car: SedanChassis, seated: bool, distance: float, dt: float, road_speed := -1.) -> void:
	if far!=(distance> (30 if far else 36)):
		_lod(not far)
	if far:
		return
	var environment := get_world_3d().environment
	if environment and absf(environment.ambient_light_energy-_last_light)>.003:
		_last_light = environment.ambient_light_energy
		for surface: ShaderMaterial in finishes:
			surface.set_shader_parameter("daylight",clampf((_last_light-.13)*3.1,.13,1.1))
	var eye := get_viewport().get_camera_3d()
	var inside := seated and eye and eye.global_position.distance_to(car.global_position)<1.6
	if inside!=_inside:
		_inside = inside
		for id: String in VehicleZone.WINDOWS:
			var glass := (body.get_node(id) as MeshInstance3D).material_override as ShaderMaterial
			if glass:
				glass.set_shader_parameter("inside",inside)
	var speed := car.linear_velocity.dot(-car.global_basis.z)
	if road_speed>=0: speed = road_speed
	body.get_node("Snow").visible = not seated
	for i: int in 4:
		sag[i] = move_toward(sag[i],.095 if car.flat(i) else 0.,dt*.16)
	body.position.y = -(sag[0]+sag[1]+sag[2]+sag[3])*.25
	body.rotation = Vector3(car.pitch+(sag[2]+sag[3]-sag[0]-sag[1])*.206,0,car.roll+(sag[0]+sag[2]-sag[1]-sag[3])*.37)
	body.get_node("Speed").rotation.z = 2.3-4.6*absf(speed)*3.6/160
	body.get_node("RPM").rotation.z = 2.3-(4.6*car.rpm/8000 if seated else 0.0)
	body.get_node("Wheel").rotation.z = car.steer*5.5
	spin = fmod(spin-speed*dt/car.spec.radius,TAU)
	for i: int in wheels.size():
		var wheel := wheels[i]
		wheel.basis = body.basis.inverse()*Basis.from_scale(Vector3(1,1-sag[i]/car.spec.radius,1))*Basis(Vector3.UP,car.steer if i<2 else 0.0)*Basis(Vector3.RIGHT,spin)
		wheel.position = body.basis.inverse()*(car.mounts[i]+Vector3.UP*(car.spec.radius-sag[i])-body.position)
