class_name HealthComponent
extends Node
## Health, per-part damage limits and bleeding. Knows nothing about visuals.

signal damaged(part: Part, info: DamageInfo)
signal state_changed(state: State)

enum Part { HEAD, TORSO, ARM, LEG }
enum State { ALIVE, INCAPACITATED, DEAD }

@export var max_health: float = 100.0
## At or below this health the character collapses but is still alive.
@export var incapacitation_health: float = 20.0
@export var head_multiplier: float = 4.0
@export var torso_multiplier: float = 1.0
@export var arm_multiplier: float = 0.55
@export var leg_multiplier: float = 0.65
## Most direct damage all arms (or all legs) can deal. Bleeding is not limited.
@export var limb_damage_limit: float = 45.0
## Health lost per second for each point of damage dealt.
@export var bleed_per_damage: float = 0.03
## Bleeding slows down by this much per second (clotting).
@export var clotting_rate: float = 0.08

var blocking := false
var vest := 0
var helmet := 0
var health: float
var bleeding: float = 0.0
var state: State = State.ALIVE

var _limb_damage: Dictionary[Part, float] = {}


func _ready() -> void:
	health = max_health


func _physics_process(delta: float) -> void:
	tick(delta)


## Advances bleeding. Public so tests can simulate time.
func tick(delta: float) -> void:
	if state == State.DEAD or bleeding <= 0.0:
		return
	_lose_health(bleeding * delta)
	bleeding = maxf(bleeding - clotting_rate * delta, 0.0)


func apply_damage(part: Part, info: DamageInfo) -> void:
	info.absorbed = false
	if state != State.DEAD:
		var amount: float = info.amount * _multiplier(part)
		if blocking and info.kind=="punch": amount *= .2
		if info.kind=="pistol" and not info.source is SedanChassis:
			if part==Part.HEAD and helmet>0:
				helmet -= 1
				amount = 0
				info.absorbed = true
			elif part==Part.TORSO and vest>0:
				vest -= 1
				amount = minf(amount,maxf(0,health-1))
				info.absorbed = true
		if not info.absorbed: bleeding += amount * bleed_per_damage
		if part == Part.ARM or part == Part.LEG:
			var used: float = _limb_damage.get(part, 0.0)
			amount = minf(amount, maxf(limb_damage_limit - used, 0.0))
			_limb_damage[part] = used + amount
		_lose_health(amount)
	damaged.emit(part, info)


func is_part_wounded(part: Part) -> bool:
	return _limb_damage.get(part, 0.0) > 0.0


func _multiplier(part: Part) -> float:
	match part:
		Part.HEAD:
			return head_multiplier
		Part.ARM:
			return arm_multiplier
		Part.LEG:
			return leg_multiplier
	return torso_multiplier


func _lose_health(amount: float) -> void:
	health = maxf(health - amount, 0.0)
	var new_state: State = state
	if health <= 0.0:
		new_state = State.DEAD
	elif health <= incapacitation_health:
		new_state = State.INCAPACITATED
	if new_state != state:
		state = new_state
		state_changed.emit(state)
