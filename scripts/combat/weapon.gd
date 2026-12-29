class_name Weapon
extends Node3D
## Projectile weapon. It does not read input: its owner calls it.

signal ammo_changed(ammo: int, magazine_size: int)
signal fired
signal reload_started

const HIT_MASK: int = 1 | 4 # world | hitboxes

@export var data: WeaponData

# Отрицательный резерв сохраняет бесконечный запас на полигоне.
var reserve := -1
var wielder: Node3D
var aiming := false
var blocked := false
var motion_spread := 0.0
var reload_progress: float:
	get:
		return 1.0 - _reload_left / data.reload_time if reloading else 0.0
var ammo: int = 0
var reloading: bool = false

var _cooldown: float = 0.0
var _reload_left: float = 0.0


func _ready() -> void:
	equip(data)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if reloading and not blocked:
		_reload_left -= delta
		if _reload_left <= 0.0:
			reloading = false
			var refill := data.magazine_size - ammo
			if reserve >= 0:
				refill = mini(refill,reserve)
				reserve -= refill
			ammo += refill
			ammo_changed.emit(ammo, data.magazine_size)


## Replaces the current weapon. The magazine starts full.
func equip(new_data: WeaponData) -> void:
	data = new_data
	ammo = data.magazine_size
	reloading = false
	_cooldown = 0.0
	for child: Node in get_children():
		child.queue_free()
	if data.model_scene:
		add_child(data.model_scene.instantiate())
	ammo_changed.emit(ammo, data.magazine_size)


func reload() -> void:
	if blocked or reloading or reserve == 0 or ammo == data.magazine_size:
		return
	reloading = true
	_reload_left = data.reload_time
	reload_started.emit()


## Shoots from `origin` along `direction`. Returns false if it could not fire.
func try_fire(origin: Vector3, direction: Vector3, exclude: Array[RID] = []) -> bool:
	if blocked or reloading or _cooldown > 0.0:
		return false
	if ammo <= 0:
		reload()
		return false
	var paths: Array[Vector3] = []
	for pellet: int in data.pellets: paths.append(_apply_spread(direction.normalized()))
	if wielder is StreetActor and wielder.job==Occupation.Role.MILITIA:
		var player: Walker = wielder.session.player
		if not player.weapon or not player.visible: return false
		for path: Vector3 in paths:
			var ray := PhysicsRayQueryParameters3D.create(origin,origin+path*origin.distance_to(player.position),4,exclude)
			ray.collide_with_areas = true
			var first := get_world_3d().direct_space_state.intersect_ray(ray)
			if first and first.collider is Hitbox and first.collider.health!=player.health: return false
	ammo -= 1
	_cooldown = data.fire_interval
	for path: Vector3 in paths:
		preload("res://scripts/combat/flight.gd").new().launch(self,origin,path,exclude)
	ammo_changed.emit(ammo, data.magazine_size)
	fired.emit()
	return true


func _apply_spread(direction: Vector3) -> Vector3:
	var side: Vector3 = direction.cross(Vector3.UP)
	if side.length_squared() < 0.001:
		side = direction.cross(Vector3.RIGHT)
	var angle: float = deg_to_rad(data.spread_degrees + motion_spread if data.spread_degrees>0 else 0) * sqrt(randf()) * (0.25 if aiming else 1.0)
	var tilted: Vector3 = direction.rotated(side.normalized(), angle)
	return tilted.rotated(direction, randf() * TAU)


func _cast_bullet(origin: Vector3, direction: Vector3, exclude: Array[RID], step := -1.) -> bool:
	var query := PhysicsRayQueryParameters3D.create(
			origin, origin + direction * (data.max_range if step<0 else step), HIT_MASK, exclude)
	query.collide_with_areas = true
	# Окна пропускают луч дальше. Не меняем общий список исключений оружия.
	var skipped := exclude.duplicate() if step<0 else exclude
	for hop: int in 10:
		query.exclude = skipped
		var result := get_world_3d().direct_space_state.intersect_ray(query)
		if result.is_empty():
			return false
		var target: Object = result.collider
		if target is SedanChassis:
			# Вместо габаритной коробки луч встретит точную поверхность детали.
			skipped.append(result.rid)
			continue
		var hit := DamageInfo.new(data.damage,result.position,direction)
		hit.source = wielder
		if data.automatic: hit.kind = "rifle"
		if target is VehicleZone and target.take_hit(hit,result.normal):
			skipped.append(result.rid)
			continue
		if target is Hitbox:
			if wielder is StreetActor and wielder.job==Occupation.Role.MILITIA and target.health!=wielder.session.player.health:
				return true
			target.take_hit(hit)
		elif target is StaticBody3D:
			var mark := ServiceArt.block(target,target.to_local(result.position+result.normal*.003),Vector3(.036,.036,.009),"282522")
			mark.look_at(mark.global_position+result.normal,Vector3.RIGHT if absf(result.normal.y)>.98 else Vector3.UP)
			mark.create_tween().tween_interval(12.).finished.connect(mark.queue_free)
		return true
	return true
