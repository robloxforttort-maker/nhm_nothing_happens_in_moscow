class_name SessionEvents
extends Node
## События текущего сеанса. Интерфейс не обращается к внутренностям ИИ.

signal hit_confirmed(point: Vector3, amount: float, killed: bool)
signal player_damaged
signal player_died
signal player_fired
signal aim_threat(target: StreetActor)
signal offence(place: Vector3, kind: String, victim: String)

var player: Walker
var in_play := false

func register_player(actor: Walker) -> void:
	player = actor
	actor.health.damaged.connect(_on_damage)

func _on_damage(_part: HealthComponent.Part, _hit: DamageInfo) -> void:
	player_damaged.emit()
	if player.health.state == HealthComponent.State.DEAD and in_play:
		in_play = false
		player_died.emit()
