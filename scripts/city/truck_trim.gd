extends RefCounted
const Art := preload("res://scripts/city/field_art.gd")
const Batch := preload("res://scripts/city/service_mesh.gd")
const DARK := "242720"
const PAINT := "58603e"
const RIM := "8d9378"

static func build(car: Node3D, doors: Array[Node3D]) -> void:
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://scenes/vehicle/windows.gdshader")
	glass.set_shader_parameter("street",Coachwork.STREET)
	var shadow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.55,4.62)
	shadow.mesh = plane
	shadow.scale = Vector3(1.58,1,1.7)
	shadow.position.y = .052
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/vehicle/contact.gdshader")
	shadow.material_override = mat
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(shadow)
	var registration := MoscowPlate.generate()
	for side: int in [-1,1]:
		var plate := MoscowPlate.new()
		car.add_child(plate)
		plate.build(registration)
		plate.position = Vector3(0,.81,-3.56) if side<0 else Vector3(-.53,1.01,3.56)
		plate.rotation.y = PI if side<0 else 0.
		var door := doors[0 if side<0 else 1]
		ServiceArt.block(door,Vector3(side*.042,.658,.58),Vector3(.019,.52,.98),DARK).material_override = glass
		ServiceArt.block(door,Vector3(side*.056,.11,.43),Vector3(.01,.306,.81),"303724")
		ServiceArt.lettering(door,"ОМОН",Vector3(side*.068,.105,.43),.0045,side*PI/2)
		var pane := ServiceArt.block(car,Vector3(.49*side,2.195,-2.066),Vector3(.89,.507,.028),DARK)
		pane.rotation.x = -.1
		pane.material_override = glass
		ServiceArt.block(car,Vector3(.49*side,2.017,-2.115),Vector3(.57,.023,.03),DARK).rotation.z = .087
		ServiceArt.block(car,Vector3(.61*side,2.11,-2.114),Vector3(.017,.26,.02),DARK).rotation.z = -.7
		for h: float in [1.93,2.46]:
			ServiceArt.block(car,Vector3(.49*side,h,-2.076),Vector3(.95,.05,.044),PAINT)
			ServiceArt.block(car,Vector3(1.151*side,h,-1.911),Vector3(.46,.026,.026),DARK).rotation.z = side*(2.72-h)*.7
		ServiceArt.block(car,Vector3(side*1.354,2.26,-1.914),Vector3(.161,.314,.063),DARK)
		ServiceArt.block(car,Vector3(side*1.354,2.26,-1.877),Vector3(.14,.291,.022),"9fa6a4")
		for j: int in 3:
			Art.round_part(car,Vector3(side*.96,1.21,-3.342-j*.042),Vector3.ONE*(.36-.059*j)*Vector3(1,1,.34),[DARK,RIM,"f7e8bb"][j])
		Art.round_part(car,Vector3(side*1.012,1.51,-3.295),Vector3(.14,.11,.12),"ed972c")
		for i: int in 4:
			ServiceArt.block(car,Vector3(side*.96,1.104+.068*i,-3.49),Vector3(.39,.012,.024),DARK)
		for z: float in [-1.95,.59,3.19]:
			ServiceArt.block(car,Vector3(side*1.04,.67,z),Vector3(.4,.79,.05),DARK)
		for z: float in [1.19,2.57]:
			ServiceArt.block(car,Vector3(0,.57,z),Vector3(2.,.21,.22),DARK)
		for j: int in 4:
			ServiceArt.block(car,Vector3(side*1.206,1.2+j*.112,1.38),Vector3(.075,.1,4.27),PAINT if j%2 else "41472d")
		for j: int in 7:
			var z := -.59+j*.64
			ServiceArt.block(car,Vector3(side*1.252,1.4,z),Vector3(.045,.53,.074),DARK)
			Art.round_part(car,Vector3(side*1.279,1.52,z),Vector3(.02,.041,.041),RIM)
		ServiceArt.block(car,Vector3(side*.71,1.43,-3.344),Vector3(.043,.82,.045),RIM)
		for i: int in 6:
			ServiceArt.block(car,Vector3(side*.758,1.655,-3.09+i*.118),Vector3(.018,.21,.055),DARK).rotation.x = .18
		ServiceArt.block(car,Vector3(side*.83,.85,-3.56),Vector3(.105,.325,.13),DARK)
		ServiceArt.block(car,Vector3(side*.45,2.602,-1.96),Vector3(.1,.079,.107),"e0a13f")
	for y: float in [1.048,1.81]: ServiceArt.block(car,Vector3(0,y,-3.36),Vector3(1.4,.033,.032),RIM)
	ServiceArt.block(car,Vector3(0,1.878,-2.691),Vector3(.039,.052,1.34),RIM)
	ServiceArt.block(car,Vector3(0,1.7,-3.374),Vector3(.26,.096,.023),"acaf9d")
	ServiceArt.block(car,Vector3(-.81,2.97,-.89),Vector3(.011,1.18,.011),DARK).rotation.x = .095
	# Тент провисает между дугами. Край крыши закруглён, сзади оставлен проём.
	if Batch.cache.has("carrier"):
		Batch.combine(car,"carrier",165.)
		return
	for k: int in 36:
		var z := -.695+k*.118
		var sag := .045*sin(k*PI/6.)
		for i: int in range(-5,6):
			var x := i*.212
			var h := 3.23-.19*x*x-.12*pow(absf(x),6.)+sag
			var rib := ServiceArt.block(car,Vector3(x,h,z),Vector3(.256,.092,.134),"757555" if k%6 else "626446")
			rib.rotation.z = -.32*x-.6*pow(absf(x),5.)*signf(x)
			rib.rotation.x = -.18*cos(k*PI/6.)
	Batch.combine(car,"carrier",165.)

static func tread(wheel: Node3D, side: int) -> void:
	if Batch.cache.has("wheel%d"%side):
		Batch.combine(wheel,"wheel%d"%side,46.)
		return
	for i: int in 26:
		var angle := TAU*i/26
		for half: int in [-1,1]:
			var lug := ServiceArt.block(wheel,Vector3(sin(angle)*.487,half*.238,cos(angle)*.487),Vector3(.081,.486,.049),"31322e")
			lug.rotation.y = angle
			lug.rotate_object_local(Vector3.BACK,half*.18)
	for i: int in 8:
		var angle := TAU*i/8
		Art.round_part(wheel,Vector3(sin(angle)*.18,-side*.643,cos(angle)*.18),Vector3(.032,.085,.032),"a29c83")
	Batch.combine(wheel,"wheel%d"%side,46.)
