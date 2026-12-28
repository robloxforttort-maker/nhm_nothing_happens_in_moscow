extends Node3D
## Геометрия из Blender. Подвижные группы имеют общий локальный центр.
var slide: Node3D
var magazine: Node3D
var glow := OmniLight3D.new()
var flash := MeshInstance3D.new()
var gun: Weapon
var cycle := 0.0

func _ready() -> void:
	gun = get_parent() as Weapon
	var model := preload("res://scenes/weapons/nhm_prop.scn").instantiate()
	add_child(model)
	slide = model.get_node("Slide")
	magazine = model.get_node("Magazine")
	model.get_node("Hands").visible = gun!=null and gun.wielder is Walker
	add_child(flash)
	flash.position.z = -0.15
	var mat := StandardMaterial3D.new()
	mat.emission_enabled = true
	mat.emission = Color("ffab45")
	mat.emission_energy_multiplier = 5
	flash.mesh = SphereMesh.new()
	flash.material_override = mat
	flash.scale = Vector3(.047,.052,.11)
	glow.light_color = Color("ffb865")
	glow.light_energy = 3
	glow.omni_range = 2.4
	flash.add_child(glow)
	flash.visible = false
	if gun:
		gun.fired.connect(_fire)

func _fire() -> void:
	cycle = 0.11
	flash.visible = true

func _physics_process(delta: float) -> void:
	if not gun:
		return
	cycle = maxf(0,cycle-delta)
	flash.visible = cycle>0.07
	slide.position.z = 0.035 if gun.ammo==0 and gun.reload_progress<0.82 else 0.037*sin(PI*cycle/0.11)
	var travel := sin(PI*clampf((gun.reload_progress-0.12)/0.61,0,1))
	magazine.position = Vector3(0,-0.19,0.046)*travel
