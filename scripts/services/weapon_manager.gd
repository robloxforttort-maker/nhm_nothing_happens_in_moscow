class_name WeaponFactory
extends Node
## Отдельные копии ресурса исключают взаимное изменение разброса игрока и стражей.

func pistol(actor: Node3D, mount: Node3D, offset: Vector3, hostile: bool) -> Weapon:
	var weapon := Weapon.new()
	var template := load("res://resources/weapons/pistol.tres") as WeaponData
	weapon.data = template.duplicate()
	weapon.wielder = actor
	weapon.position = offset
	if hostile:
		weapon.data.damage = 12
		weapon.data.spread_degrees = 2.0
	else:
		weapon.reserve = 48
	mount.add_child(weapon)
	weapon.fired.connect(_on_shot.bind(weapon,hostile))
	weapon.reload_started.connect(_on_reload.bind(weapon))
	return weapon

func _on_shot(weapon: Weapon, hostile: bool) -> void:
	get_node("/root/SoundManager").play_at("shot",weapon.global_position)
	if not hostile:
		get_node("/root/GameManager").player_fired.emit()

func _on_reload(weapon: Weapon) -> void:
	get_node("/root/SoundManager").play_at("reload",weapon.global_position)
