class_name Npc
extends CharacterBody3D
## Visual and physical reaction of a humanoid to its HealthComponent.

const MAX_WOUNDS: int = 12
const FALL_TIME: float = 0.7

## Length of the back-and-forth stroll in metres. 0 means standing still.
@export var walk_distance: float = 0.0
@export var walk_speed: float = 1.2

var _start: Vector3
var _walk_sign: float = 1.0
var _puddle: MeshInstance3D
var _wounds: int = 0
var _is_down: bool = false

@onready var health: HealthComponent = $Health
@onready var _body: Node3D = $Body
@onready var _collision: CollisionShape3D = $Collision


func _ready() -> void:
	_start = global_position
	health.damaged.connect(_on_damaged)
	health.state_changed.connect(_on_state_changed)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	var forward: Vector3 = -global_basis.z
	var speed: float = 0.0
	if not _is_down and walk_distance > 0.0:
		var walked: float = (global_position - _start).dot(forward)
		if walked >= walk_distance:
			_walk_sign = -1.0
		elif walked <= 0.0:
			_walk_sign = 1.0
		speed = walk_speed * _walk_sign * _speed_factor()
	velocity.x = forward.x * speed
	velocity.z = forward.z * speed
	move_and_slide()
	_grow_puddle(delta)


func _speed_factor() -> float:
	var factor: float = lerpf(0.5, 1.0, health.health / health.max_health)
	if health.is_part_wounded(HealthComponent.Part.LEG):
		factor *= 0.4
	return factor


func _on_damaged(part: HealthComponent.Part, info: DamageInfo) -> void:
	BloodEffects.spawn_burst(get_parent(), info.position, -info.direction)
	_add_wound(part, info.position)
	if not _is_down:
		var tween: Tween = create_tween()
		tween.tween_property(_body, "rotation:x", 0.12, 0.05)
		tween.tween_property(_body, "rotation:x", 0.0, 0.2)


func _add_wound(part: HealthComponent.Part, point: Vector3) -> void:
	if _wounds >= MAX_WOUNDS:
		return
	for child: Node in _body.get_children():
		var hitbox := child as Hitbox
		if hitbox and hitbox.part == part:
			var wound: MeshInstance3D = BloodEffects.create_wound()
			hitbox.add_child(wound)
			wound.global_position = point
			_wounds += 1
			return


func _on_state_changed(_state: HealthComponent.State) -> void:
	if _is_down:
		return
	_is_down = true
	# The collision capsule is upright, so a fallen body stops blocking others.
	collision_layer = 0
	var tween: Tween = create_tween()
	tween.tween_property(_body, "rotation:x", PI / 2.0, FALL_TIME) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_body, "position:y", 0.14, FALL_TIME)
	tween.tween_callback(_start_puddle)


func _start_puddle() -> void:
	_puddle = BloodEffects.spawn_puddle(get_parent() as Node3D, _body.to_global(Vector3.UP))


func _grow_puddle(delta: float) -> void:
	if _puddle and _puddle.scale.x < 1.0:
		var size: float = minf(_puddle.scale.x + delta * 0.15, 1.0)
		_puddle.scale = Vector3(size, 1.0, size)
