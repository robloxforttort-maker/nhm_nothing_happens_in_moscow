class_name WeatherManager
extends Node3D

const NAMES := ["Ясно", "Облачно", "Снегопад", "Туман", "Слабый снег", "Сильный снег", "Метель"]
# Cloud cover, precipitation, extra fog density.
const STATES := [Vector3.ZERO, Vector3(0.85,0,0.004), Vector3(0.93,0.52,0.009), Vector3(0.76,0,0.038),Vector3(0.72,0.22,0.005),Vector3(0.97,0.86,0.017),Vector3(1,1,0.036)]
var mode := 2
var hours_left := 2.0
var current: Vector3 = STATES[2]
var environment := Environment.new()
var sky := ProceduralSkyMaterial.new()
var flakes := GPUParticles3D.new()
var snow_air := ParticleProcessMaterial.new()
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
	mesh.size = Vector2(0.039, 0.039)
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
	flakes.draw_pass_1 = mesh
	flakes.process_material = snow_air
	snow_air.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	snow_air.emission_box_extents = Vector3(14,3,14)
	snow_air.direction = Vector3(0.09,-1,0.05)
	snow_air.spread = 18
	snow_air.initial_velocity_min = 1.42
	snow_air.initial_velocity_max = 3.45
	snow_air.scale_min = 0.31
	snow_air.scale_max = 1.32
	snow_air.gravity = Vector3(0,-0.2,0)
	flakes.visibility_aabb = AABB(Vector3(-38,-38,-38),Vector3.ONE*76)
	flakes.lifetime = 6
	flakes.local_coords = false
	flakes.preprocess = 5
	add_child(flakes)
	set_quality(quality)

func set_quality(level: int) -> void:
	quality = level
	flakes.amount = [7600, 19600, 37000][level]

func advance(hours: float) -> void:
	hours_left -= hours
	while hours_left <= 0.0:
		mode = (mode + 1) % STATES.size()
		hours_left += 2.0

func update(delta: float, clock: WorldClock, eye: Vector3) -> void:
	current = current.lerp(STATES[mode], 1.0 - exp(-delta * 0.32))
	wind_time += delta
	var wind := (0.26+smoothstep(0.68,1,current.y)*1.52)*(0.74+0.48*sin(wind_time*0.81))
	snow_air.gravity = Vector3(wind,-0.27,0.35*sin(wind_time*0.57))
	flakes.amount_ratio = clampf(current.y*1.12,0,1)
	var overcast := Color("182333").lerp(Color("69767e"), clock.daylight)
	sky.sky_top_color = clock.zenith.lerp(overcast, current.x)
	sky.sky_horizon_color = clock.horizon.lerp(overcast.lightened(0.1*clock.daylight), current.x)
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = sky.ground_horizon_color.darkened(0.18)
	environment.fog_light_color = sky.sky_horizon_color
	environment.fog_density = 0.004 + current.z*(1+0.12*sin(eye.x*0.07+wind_time*0.25)*cos(eye.z*0.08))
	environment.ambient_light_color = Color("8593a8").lerp(Color("bec9d2"), clock.daylight)
	environment.ambient_light_energy = 0.16 + clock.daylight * 0.33
	clock.sun.light_energy = clock.sunlight * (1.0 - current.x * 0.84)
	flakes.global_position = eye + Vector3(-wind*4, 7, 0)
	flakes.emitting = current.y > 0.01
	flake_material.albedo_color = Color(1,1,1,sqrt(current.y)*0.96)
