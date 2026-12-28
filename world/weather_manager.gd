class_name WeatherManager
extends Node3D

const NAMES := ["Ясно", "Облачно", "Снегопад", "Туман"]
# Cloud cover, precipitation, extra fog density.
const STATES := [Vector3.ZERO, Vector3(0.85,0,0.004), Vector3(0.89,1,0.009), Vector3(0.76,0,0.038)]
var mode := 2
var hours_left := 2.0
var current: Vector3 = STATES[2]
var environment := Environment.new()
var sky := ProceduralSkyMaterial.new()
var flakes := CPUParticles3D.new()
var flake_material := StandardMaterial3D.new()
var wind_time := 0.0
var quality := 1

func _ready() -> void:
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = sky
	sky.sky_curve = 0.25
	sky.sun_angle_max = 4.0
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.fog_enabled = true
	environment.fog_sky_affect = 0.12
	environment.fog_light_energy = 1.0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.92
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.029, 0.029)
	flake_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flake_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var soft := GradientTexture2D.new()
	soft.width = 32
	soft.height = 32
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5,0.5)
	soft.fill_to = Vector2(0.5,1)
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	flake_material.albedo_texture = soft
	mesh.material = flake_material
	flakes.mesh = mesh
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(9, 2, 9)
	flakes.direction = Vector3(0.25,-1,0.05)
	flakes.spread = 12
	flakes.initial_velocity_min = 1.1
	flakes.initial_velocity_max = 2.2
	flakes.scale_amount_min = 0.3
	flakes.scale_amount_max = 1.1
	flakes.gravity = Vector3(0.05,-0.25,0)
	flakes.lifetime = 6
	flakes.local_coords = false
	flakes.preprocess = 5
	add_child(flakes)
	set_quality(quality)

func set_quality(level: int) -> void:
	quality = level
	flakes.amount = [550, 1900, 4000][level]

func advance(hours: float) -> void:
	hours_left -= hours
	while hours_left <= 0.0:
		mode = (mode + 1) % STATES.size()
		hours_left += 2.0

func update(delta: float, clock: WorldClock, eye: Vector3) -> void:
	current = current.lerp(STATES[mode], 1.0 - exp(-delta * 0.32))
	wind_time += delta
	flakes.gravity = Vector3(0.19*sin(wind_time*0.56)+0.06,-0.21,0.15*cos(wind_time*0.37))
	var overcast := Color("252f40").lerp(Color("889197"), clock.daylight)
	sky.sky_top_color = clock.zenith.lerp(overcast, current.x)
	sky.sky_horizon_color = clock.horizon.lerp(overcast.lightened(0.1*clock.daylight), current.x)
	sky.ground_horizon_color = sky.sky_horizon_color
	environment.fog_light_color = sky.sky_horizon_color
	environment.fog_density = 0.003 + current.z
	environment.ambient_light_color = Color("8593a8").lerp(Color("bec9d2"), clock.daylight)
	environment.ambient_light_energy = 0.18 + clock.daylight * 0.36
	clock.sun.light_energy = clock.sunlight * (1.0 - current.x * 0.84)
	flakes.global_position = eye + Vector3(-2, 6, 0)
	flakes.emitting = current.y > 0.01
	flake_material.albedo_color = Color(1,1,1,current.y * 0.93)
