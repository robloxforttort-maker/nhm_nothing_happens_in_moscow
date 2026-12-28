class_name PopulationBudget
extends RefCounted
## Плотность определяет состав при загрузке. Бюджет меняет частоту расчётов, не удаляя людей.
const LIMITS := [12,22,32]
var density := 1
var active := 0
var cap := 22
var _samples := 0

func configure(level: int) -> void:
	density = clampi(level,0,2)
	cap = LIMITS[density]

func adjust(fps: int) -> void:
	_samples += 1
	if _samples<12 or fps<=0:
		return
	_samples = 0
	if fps<36:
		cap = maxi(8,cap-2)
	elif fps>53:
		cap = mini(LIMITS[density],cap+1)

func select(actors: Array[StreetActor],eye: Vector3) -> void:
	actors.sort_custom(func(a: StreetActor,b: StreetActor) -> bool:
		return a.global_position.distance_squared_to(eye)<b.global_position.distance_squared_to(eye))
	active = 0
	for actor: StreetActor in actors:
		var d := actor.global_position.distance_to(eye)
		actor.set_distance(d)
		actor.reduced = false
		if actor.is_physics_processing():
			if active>=cap:
				actor.reduced = true
			else:
				active += 1
