extends RefCounted

static func door(art: Coachwork, side: int) -> Tween:
	var suffix := "L" if side<0 else "R"
	var panel := art.body.get_node("FrontDoor"+suffix) as Node3D
	var window := art.body.get_node("SideGlass"+suffix) as MeshInstance3D
	var pivot := Vector3(.81*side,0,-.806)
	var original := panel.transform
	var finish := window.material_override as ShaderMaterial
	finish.set_shader_parameter("open_front",true)
	var turn := func(angle: float) -> void:
		var rotation := Basis(Vector3.UP,angle*side)
		panel.transform = Transform3D(rotation,pivot-rotation*pivot)*original
	var t := panel.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_method(turn,0.,1.12,.23)
	t.tween_interval(.44)
	t.tween_method(turn,1.12,0.,.23)
	t.tween_callback(func() -> void: finish.set_shader_parameter("open_front",false))
	return t

static func leave(person: StreetActor, art: Coachwork, side: int) -> void:
	var end := person.position
	person.position = art.body.to_global(Vector3(.37*side,-.41,.02))
	person.set_physics_process(false)
	person.collision_layer = 0
	var t := door(art,side)
	var step := person.create_tween()
	step.tween_interval(.19)
	step.tween_property(person,"position",art.body.to_global(Vector3(1.03*side,-.14,.14)),.22)
	step.tween_property(person,"position",end,.27)
	step.parallel().tween_method(func(progress: float) -> void:
		if not person.rig.fallen:
			for leg: Node3D in person.rig.legs: leg.rotation.x = (1.-progress)*1.21
	,0.,1.,.26)
	t.finished.connect(func() -> void:
		if is_instance_valid(person) and not person.rig.fallen:
			person.collision_layer = 2
			person.set_physics_process(true))
