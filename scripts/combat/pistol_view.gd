extends Node3D
## Модель городского пистолета. Положение деталей задаётся в системе координат оружия.
const STEEL := Color("485363")
const EDGE := Color("878e99")
const BLACK := Color("181e27")
const GRIP := Color("683f30")
const GLOVE := Color("392f2e")
var slide := Node3D.new()
var magazine := Node3D.new()
var glow := OmniLight3D.new()
var flash := Node3D.new()
var gun: Weapon
var cycle := 0.0
static var surfaces: Dictionary[Color,StandardMaterial3D] = {}

func _part(parent: Node3D, at: Vector3, size: Vector3, tint: Color, rounded: bool = false) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	if rounded:
		var mesh := SphereMesh.new()
		mesh.rings = 7
		mesh.radial_segments = 16
		item.mesh = mesh
	else:
		item.mesh = BoxMesh.new()
	if not surfaces.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		if tint in [EDGE,STEEL,BLACK]:
			mat.metallic = 0.62
			mat.roughness = 0.37
		elif tint == Color.ORANGE:
			mat.emission_enabled = true
			mat.emission = tint
			mat.emission_energy_multiplier = 5
		surfaces[tint] = mat
	item.material_override = surfaces[tint]
	item.scale = size
	item.position = at
	parent.add_child(item)
	return item

func _ready() -> void:
	gun = get_parent() as Weapon
	add_child(slide)
	add_child(magazine)
	add_child(flash)
	# Рама, скошенные грани затвора, окно и утопленный ствол.
	_part(self,Vector3(0,-0.023,-0.018),Vector3(0.044,0.024,0.191),BLACK)
	_part(slide,Vector3.ZERO,Vector3(0.046,0.036,0.228),STEEL)
	_part(slide,Vector3(0,0.019,0),Vector3(0.032,0.009,0.227),STEEL)
	_part(slide,Vector3(0,0.024,-0.017),Vector3(0.021,0.002,0.131),BLACK)
	_part(slide,Vector3(0.011,0.021,0.009),Vector3(0.023,0.008,0.044),EDGE)
	for i: int in 2:
		var bore := _part(self,Vector3(0,0.002,-0.116-i*0.002),Vector3.ONE,EDGE if i==0 else BLACK)
		var tube := CylinderMesh.new()
		tube.height = 1
		bore.mesh = tube
		bore.scale = Vector3(0.025,0.005,0.025) if i==0 else Vector3(0.019,0.003,0.019)
		bore.rotation.x = PI/2
	for side: int in [-1,1]:
		_part(slide,Vector3(side*0.019,0.019,0),Vector3(0.01,0.006,0.226),STEEL).rotation.z = -side*0.7
		_part(slide,Vector3(side*0.023,0.014,0),Vector3(0.001,0.002,0.223),EDGE)
		for i: int in 9:
			_part(slide,Vector3(side*0.023,0,0.052+i*0.006),Vector3(0.002,0.031,0.003),BLACK).rotation.x = -0.18
		_part(slide,Vector3(side*0.014,0.029,0.091),Vector3(0.012,0.014,0.016),BLACK)
		_part(slide,Vector3(side*0.013,0.03,0.1),Vector3.ONE*0.005,Color.IVORY,true)
		_part(self,Vector3(side*0.023,-0.021,0.056),Vector3(0.009,0.009,0.04),EDGE)
	_part(slide,Vector3(0,0.029,-0.102),Vector3(0.006,0.013,0.012),BLACK)
	_part(slide,Vector3(0,0.031,-0.095),Vector3.ONE*0.004,Color.ORANGE,true)
	_part(slide,Vector3(0,0,0.115),Vector3(0.032,0.031,0.003),BLACK)
	_part(self,Vector3(0,-0.004,0.122),Vector3(0.016,0.034,0.019),STEEL).rotation.x = 0.32
	# Рукоять, насечки, скоба и магазин.
	_part(self,Vector3(0,-0.085,0.072),Vector3(0.041,0.134,0.062),GRIP).rotation.x = -0.21
	for i: int in 12:
		_part(self,Vector3(0,-0.052-i*0.008,0.065+i*0.0017),Vector3(0.043,0.003,0.057),BLACK)
	_part(magazine,Vector3(0,-0.152,0.087),Vector3(0.046,0.014,0.069),BLACK)
	_part(magazine,Vector3(0,-0.11,0.076),Vector3(0.027,0.073,0.037),STEEL).rotation.x = -0.21
	_part(self,Vector3(0,-0.056,-0.026),Vector3(0.016,0.046,0.008),BLACK)
	_part(self,Vector3(0,-0.077,0.009),Vector3(0.016,0.007,0.076),BLACK)
	_part(self,Vector3(0,-0.048,0.013),Vector3(0.009,0.032,0.01),STEEL).rotation.x = -0.28
	if gun and gun.wielder is Walker:
		_hands()
	flash.position.z = -0.14
	_part(flash,Vector3.ZERO,Vector3(0.06,0.056,0.135),Color.ORANGE,true)
	glow.light_color = Color("ffb865")
	glow.light_energy = 3
	glow.omni_range = 2.4
	flash.add_child(glow)
	flash.visible = false
	if gun:
		gun.fired.connect(_fire)

func _hands() -> void:
	_part(self,Vector3(0.026,-0.087,0.097),Vector3(0.092,0.126,0.109),GLOVE,true)
	_part(self,Vector3(0.075,-0.15,0.204),Vector3(0.105,0.12,0.31),BLACK,true).rotation = Vector3(0.44,0.42,0)
	_part(self,Vector3(-0.038,-0.061,0.069),Vector3(0.041,0.042,0.119),GLOVE,true).rotation.x = 0.23
	for i: int in 3:
		_part(self,Vector3(-0.005,-0.089-0.021*i,0.043),Vector3(0.097,0.027,0.05),GLOVE,true)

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
