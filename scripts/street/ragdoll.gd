class_name StreetRagdoll
extends RefCounted
## Переносим суставы из текущей позы в физику без копирования мешей.
static func drop(rig: PedestrianRig, hit: DamageInfo, motion: Vector3) -> void:
	rig.fallen = true
	rig.detailed.visible = true
	var pelvis := _body(rig,rig.hips,Vector3.ZERO,Vector3(0.4,0.22,0.28),10,motion)
	var chest := _body(rig,rig.torso,Vector3.UP*0.25,Vector3(0.48,0.55,0.34),22,motion)
	_joint(pelvis,chest,0.48)
	var skull := _body(rig,rig.head,Vector3.UP*0.14,Vector3(0.28,0.32,0.28),5,motion)
	_joint(chest,skull,0.58)
	for i: int in 2:
		var arm := _body(rig,rig.hands[i],Vector3.DOWN*0.15,Vector3(0.16,0.32,0.18),3,motion)
		var forearm := _body(rig,rig.elbows[i],Vector3.DOWN*0.19,Vector3(0.14,0.39,0.14),2,motion)
		_joint(chest,arm,1.38)
		_hinge(arm,forearm,0,2.3)
		var thigh := _body(rig,rig.legs[i],Vector3.DOWN*0.21,Vector3(0.19,0.42,0.22),8,motion)
		var shin := _body(rig,rig.knees[i],Vector3.DOWN*0.24,Vector3(0.17,0.5,0.21),5,motion)
		_joint(pelvis,thigh,0.98)
		_hinge(thigh,shin,-2.35,0.04)
		thigh.angular_velocity = thigh.global_basis.x * (1.8+i*0.5)
		shin.angular_velocity = -shin.global_basis.x * 2.8
	# Перенос веса и подгибание коленей вместо отбрасывания за грудь.
	var side := -1.0 if rig.to_local(hit.position).x < 0 else 1.0
	var lean := rig.global_basis * Vector3(side*0.31,0,-0.48)
	chest.angular_velocity = rig.global_basis * Vector3(-0.85,0,-side*0.65)
	chest.linear_velocity += lean + hit.direction.normalized()*0.18
	pelvis.linear_velocity += Vector3.DOWN*1.1 - lean*0.35

static func _body(rig: Node3D, bone: Node3D, offset: Vector3, size: Vector3, mass: float, motion: Vector3) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = mass
	var cloth := PhysicsMaterial.new()
	cloth.friction = 0.23
	body.physics_material_override = cloth
	body.collision_layer = 0
	body.collision_mask = 1
	body.angular_damp = 1.5
	body.linear_velocity = motion
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.position = offset
	collider.shape = shape
	body.add_child(collider)
	body.transform = rig.global_transform.affine_inverse()*bone.global_transform
	rig.add_child(body)
	bone.reparent(body,true)
	return body

static func _link(a: RigidBody3D,b: RigidBody3D,joint: Joint3D) -> void:
	a.add_child(joint)
	joint.global_position = b.global_position
	joint.node_a = joint.get_path_to(a)
	joint.node_b = joint.get_path_to(b)

static func _joint(a: RigidBody3D,b: RigidBody3D,limit: float) -> void:
	var joint := ConeTwistJoint3D.new()
	joint.rotation.z = PI/2
	joint.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN,limit)
	joint.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN,0.35)
	_link(a,b,joint)

static func _hinge(a: RigidBody3D,b: RigidBody3D,low: float,high: float) -> void:
	var joint := HingeJoint3D.new()
	joint.rotation.y = PI/2
	joint.set_flag(HingeJoint3D.FLAG_USE_LIMIT,true)
	joint.set_param(HingeJoint3D.PARAM_LIMIT_LOWER,low-b.rotation.x+a.rotation.x)
	joint.set_param(HingeJoint3D.PARAM_LIMIT_UPPER,high-b.rotation.x+a.rotation.x)
	_link(a,b,joint)
