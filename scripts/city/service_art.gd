class_name ServiceArt
extends RefCounted

static func block(parent: Node3D, at: Vector3, size: Vector3, tint: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	node.mesh = cube
	node.visibility_range_end = 58
	node.position = at
	node.material_override = PedestrianRig.surface(Color(tint))
	parent.add_child(node)
	return node

static func lettering(parent: Node3D, text: String, at: Vector3, size: float, yaw := 0.) -> Label3D:
	var label := Label3D.new()
	label.position = at
	label.text = text
	label.rotation.y = yaw
	label.pixel_size = size
	label.font_size = 48
	label.outline_size = 3
	label.visibility_range_end = 54
	parent.add_child(label)
	return label

static func mark(unit: RoadCar, gai: bool) -> void:
	var root := unit.art.body
	for side: int in [-1,1]:
		block(root,Vector3(side*.807,.733,.01),Vector3(.012,.157,3.72),"204d87")
		lettering(root,"МИЛИЦИЯ     •     "+("ДПС" if gai else "ОВД"),Vector3(.818*side,.739,.04),.0026,side*PI/2)
		lettering(root,"67",Vector3(.817*side,.505,-.41),.005,side*PI/2).modulate = Color("204785")
	var hood := lettering(root,"ГАИ" if gai else "МИЛИЦИЯ",Vector3(0,.929,-1.36),.004,PI)
	hood.rotation.x = -PI/2
	hood.modulate = Color("214b85")
	block(root,Vector3(0,1.485,.1),Vector3(.92,.05,.21),"23282a")
	for s: int in [-1,1]:
		var lamp := block(root,Vector3(.27*s,1.574,.1),Vector3(.35,.133,.19),"000000")
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("df251d" if s>0 else "1548d0")
		mat.emission = mat.albedo_color
		mat.emission_enabled = true
		lamp.material_override = mat
		var blink := lamp.create_tween().set_loops()
		blink.tween_property(mat,"emission_energy_multiplier",4. if s>0 else .1,.25)
		blink.tween_property(mat,"emission_energy_multiplier",.1 if s>0 else 4.,.25)
	if not gai: unit.audio.effect("siren",-14)

static func phone(parent: Node3D, p: Vector3) -> void:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = p
	block(node,Vector3(0,1,0),Vector3(.1,2,.11),"454f55")
	block(node,Vector3(0,1.5,0),Vector3(.54,.86,.29),"396c78")
	block(node,Vector3(0,2,0),Vector3(.79,.084,.74),"bcc5c9")
	block(node,Vector3(-.14,1.5,.185),Vector3(.079,.39,.09),"161a20")
	lettering(node,"ТЕЛЕФОН",Vector3(0,1.82,.154),.0019)

static func uniform(actor: StreetActor, gai: bool) -> void:
	var rig := actor.rig
	for x: float in [-.19,.19]:
		block(rig.torso,Vector3(x,.465,0),Vector3(.096,.024,.19),"5a7282")
	lettering(rig.torso,"ДПС" if gai else "МИЛИЦИЯ",Vector3(0,.31,.236),.00148)
	block(rig.head,Vector3(0,.22,-.175),Vector3(.032,.041,.015),"d2ae57")
	block(rig.torso,Vector3(.137,.35,-.226),Vector3(.064,.089,.035),"212628")
	if gai:
		for i: int in 8:
			block(rig.elbows[1],Vector3(0,-.344,-.058*i),Vector3(.037,.037,.059),"242329" if i%2==0 else "eeeee6")
