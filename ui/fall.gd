class_name FallView
extends Control

func begin(player: Walker, done: Callable) -> void:
	var eye := Camera3D.new()
	var view := get_viewport().get_camera_3d()
	add_child(eye)
	eye.global_transform = view.global_transform
	eye.near = .03
	eye.fov = view.fov
	eye.make_current()
	if player.weapon:
		var dropped := RigidBody3D.new()
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(.06,.13,.24)
		col.shape = box
		dropped.add_child(col)
		add_child(dropped)
		dropped.global_transform = eye.global_transform.translated_local(Vector3(.17,-.25,-.55))
		dropped.angular_velocity = Vector3(1,2,5)
		player.weapon.reparent(dropped,false)
		player.weapon.transform = Transform3D.IDENTITY
		player.weapon = null
	var red := ColorRect.new()
	add_child(red)
	red.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://ui/vignette.gdshader")
	red.material = mat
	mat.set_shader_parameter("intensity",.9)
	var fade := ColorRect.new()
	fade.color = Color(0,0,0,0)
	add_child(fade)
	fade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var t := create_tween()
	t.tween_property(eye,"global_position:y",player.global_position.y+.16,.74).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(eye,"rotation:z",1.31,.78)
	t.tween_property(fade,"color:a",1.,.63)
	t.tween_callback(done)
