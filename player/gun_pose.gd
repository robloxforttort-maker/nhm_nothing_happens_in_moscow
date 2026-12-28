class_name GunPose
extends RefCounted
## Смещение направления относительно камеры и затухающая отдача.
var offset := Vector2.ZERO
var recoil := 0.0
var lift := 0.0
var phase := 0.0
var lowering := 0.0

func move(mouse: Vector2) -> void:
	offset = (offset-mouse).clamp(Vector2(-0.52,-0.33),Vector2(0.52,0.33))

func direction(camera: Camera3D) -> Vector3:
	return camera.global_basis * (Basis.from_euler(Vector3(offset.y,offset.x,0))*Vector3.FORWARD)

func update(gun: Weapon, delta: float, speed: float, free: bool) -> void:
	if not free or gun.blocked:
		offset = offset.lerp(Vector2.ZERO,1-exp(-delta*17))
	phase += delta*(2.0+speed*2.2)
	var motion := minf(speed/4,1.6)*(0.001 if gun.aiming else 0.013)
	var rest := Vector3(0,-0.032,-0.397) if gun.aiming else Vector3(0.17,-0.16,-0.365)
	var tilt := Vector3.ZERO
	lowering = move_toward(lowering,1 if gun.blocked else 0,delta*6)
	if gun.reloading:
		var progress := sin(gun.reload_progress*PI)
		rest += Vector3(-0.09,0.034,0.034)*progress
		tilt = Vector3(0.28,0.43,0.87)*progress
	rest = rest.lerp(Vector3(0.11,-0.22,-0.26),lowering)
	tilt = tilt.lerp(Vector3(-0.58,0.54,-0.29),lowering)
	rest += Vector3(sin(phase)*motion,cos(phase*2)*motion*0.65,0)
	var pivot := Basis.from_euler(Vector3(offset.y,offset.x,0))
	gun.position = gun.position.lerp(pivot*rest,1-exp(-delta*22))
	lift += (-190*recoil-21*lift)*delta
	recoil += lift*delta
	gun.rotation = Vector3(offset.y+recoil,offset.x,0)+tilt

func near_wall(camera: Camera3D) -> bool:
	var start := camera.global_position
	var ray := PhysicsRayQueryParameters3D.create(start,start+direction(camera)*0.53,1)
	return not camera.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
