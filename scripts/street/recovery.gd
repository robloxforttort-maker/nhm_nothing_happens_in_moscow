class_name ProneMotion
extends RefCounted
## Суставы остаются физическими. Конечности не телепортируются через преграды.
var age := 0.0
var next_voice := 1.7
var efforts := 0
var voice: AudioStreamPlayer3D
var escape := Vector3.ZERO
var _breath := 0

func advance(dt: float, rig: PedestrianRig, hp: float, variant: int, listener: Vector3, assisted: bool) -> void:
	age += dt
	if age<0.85 or rig.hips.global_position.distance_squared_to(listener)>35*35:
		return
	var chest := rig.torso.get_parent() as RigidBody3D
	var head := rig.head.get_parent() as RigidBody3D
	var strength := clampf(hp/75,0.16,1)
	var phase := age*3.8+variant
	chest.apply_torque(chest.global_basis.x*sin(phase)*1.9)
	head.apply_torque(head.global_basis.y*sin(phase*0.53)*0.25)
	if age>=next_voice:
		_breath += 1
		next_voice = age+2.6+fmod(variant*1.37+age,2.5)
		var audio := rig.get_node("/root/SoundManager") as ProceduralAudio
		voice = audio.strain(head.global_position,variant,_breath%3==1 and not assisted)
	if assisted or age>25 or hp<12 or age<1.5:
		return
	var beat := fmod(age-1.5,2.7)
	if beat>0.88:
		return
	var index := int((age-1.5)/2.7)%2
	var arm := rig.elbows[index].get_parent() as RigidBody3D
	var thigh := rig.legs[1-index].get_parent() as RigidBody3D
	var push := sin(PI*beat/0.88)*strength
	arm.apply_torque(arm.global_basis.x*push*3)
	thigh.apply_torque(thigh.global_basis.x*push*7)
	if efforts<=int((age-1.5)/2.7):
		efforts += 1
		var ray := PhysicsRayQueryParameters3D.create(chest.global_position,chest.global_position+escape*1.1,1)
		if not chest.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			escape = escape.rotated(Vector3.UP,PI*0.5)
		chest.apply_central_impulse((escape*23+Vector3.UP*10)*strength)
		arm.apply_central_impulse(escape*strength*3)

func stop() -> void:
	if is_instance_valid(voice):
		voice.stop()
