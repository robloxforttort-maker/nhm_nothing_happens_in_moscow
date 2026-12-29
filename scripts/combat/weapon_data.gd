class_name WeaponData
extends Resource
## Configuration of one projectile weapon. A new gun is a new .tres file.

@export var display_name: String = "Weapon"
@export var damage: float = 25.0
## Minimum time between shots, seconds.
@export var fire_interval: float = 0.2
@export var automatic: bool = false
@export var magazine_size: int = 12
@export var reload_time: float = 1.5
@export var max_range: float = 100.0
## Random deviation from the aim direction, degrees.
@export var spread_degrees: float = 0.5
## Rays per shot: 1 for pistols and rifles, more for shotguns.
@export var pellets: int = 1
## Visual model. It is shown at the Weapon node's origin, barrel along -Z.
@export var model_scene: PackedScene
