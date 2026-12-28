class_name Weapon
extends Node3D
## Generic hitscan weapon. It does not read input: its owner calls it.

signal ammo_changed(ammo: int, magazine_size: int)
signal fired

const HIT_MASK: int = 1 | 4 # world | hitboxes

@export var data: WeaponData

var ammo: int = 0
var reloading: bool = false

var _cooldown: float = 0.0
var _reload_left: float = 0.0


func _ready() -> void:
	equip(data)


func _physics_process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	if reloading:
		_reload_left -= delta
		if _reload_left <= 0.0:
			reloading = false
			ammo = data.magazine_size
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
	if reloading or ammo == data.magazine_size:
		return
	reloading = true
	_reload_left = data.reload_time


## Shoots from `origin` along `direction`. Returns false if it could not fire.
func try_fire(origin: Vector3, direction: Vector3, exclude: Array[RID] = []) -> bool:
	if reloading or _cooldown > 0.0:
		return false
	if ammo <= 0:
		reload()
		return false
	ammo -= 1
	_cooldown = data.fire_interval
	for i: int in data.pellets:
		_cast_bullet(origin, _apply_spread(direction.normalized()), exclude)
	ammo_changed.emit(ammo, data.magazine_size)
	fired.emit()
	return true


func _apply_spread(direction: Vector3) -> Vector3:
	var side: Vector3 = direction.cross(Vector3.UP)
	if side.length_squared() < 0.001:
		side = direction.cross(Vector3.RIGHT)
	var angle: float = deg_to_rad(data.spread_degrees) * sqrt(randf())
	var tilted: Vector3 = direction.rotated(side.normalized(), angle)
	return tilted.rotated(direction, randf() * TAU)


func _cast_bullet(origin: Vector3, direction: Vector3, exclude: Array[RID]) -> void:
	var query := PhysicsRayQueryParameters3D.create(
			origin, origin + direction * data.max_range, HIT_MASK, exclude)
	query.collide_with_areas = true
	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return
	var hitbox := result["collider"] as Hitbox
	if hitbox:
		var point: Vector3 = result["position"]
		hitbox.take_hit(DamageInfo.new(data.damage, point, direction))
