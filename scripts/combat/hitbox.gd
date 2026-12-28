class_name Hitbox
extends Area3D
## A shootable body part that forwards hits to a HealthComponent.

@export var part: HealthComponent.Part = HealthComponent.Part.TORSO
@export var health: HealthComponent


func take_hit(info: DamageInfo) -> void:
	health.apply_damage(part, info)
