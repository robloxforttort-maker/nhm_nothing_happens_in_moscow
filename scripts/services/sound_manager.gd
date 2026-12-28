class_name ProceduralAudio
extends Node
## Пространственные голоса и один раз синтезированные звуки оружия и попаданий.

const RATE := 22050
const LENGTHS := {"shot":0.84, "reload":0.75, "body":0.14, "head":0.22, "armor":0.28}
var samples: Dictionary[String,PackedVector2Array] = {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 1995
	for key: String in LENGTHS:
		samples[key] = _render(key)

func _render(key: String) -> PackedVector2Array:
	var frames := PackedVector2Array()
	var echo := 0.0
	var rumble := 0.0
	for i: int in int(RATE * LENGTHS[key]):
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0,1.0)
		rumble = lerpf(rumble,noise,0.09)
		var value := 0.0
		match key:
			"shot":
				# Резкая атака, низкочастотный удар и короткие отражения от фасадов.
				echo = lerpf(echo,rumble,0.032)
				var transient := noise*exp(-130*t) + rumble*2.8*exp(-33*t)
				var thump := sin(TAU*(87+84*exp(-29*t))*t)*0.84*exp(-19*t)
				value = transient + thump + echo*2.4*exp(-4*t)
				for delay: float in [0.064,0.117,0.203]:
					if t > delay:
						value += rumble*0.44*exp(-14*(t-delay))
			"reload":
				for click: float in [0.0,0.31,0.58,0.65]:
					if t >= click:
						value += (noise+sin(5800*t)*0.4)*exp(-95*(t-click))*0.65
			"body":
				value = (rumble + 0.6*sin(760*t))*exp(-30*t)
			"head":
				value = (noise*0.43+sin(11500*t)*0.33)*exp(-27*t)
			"armor":
				value = noise*0.6*exp(-70*t)+(sin(8700*t)+sin(12730*t))*0.23*exp(-16*t)
		frames.append(Vector2.ONE * tanh(value))
	return frames

const VOICES := [
	preload("res://audio/male_death_01.ogg"), preload("res://audio/male_death_04.ogg"),
	preload("res://audio/male_death_06.ogg"), preload("res://audio/female_death_01.ogg"),
	preload("res://audio/female_death_02.ogg"), preload("res://audio/female_death_03.ogg")
]

func cry(point: Vector3, variant: int, distant: bool = false) -> void:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = VOICES[(3 if variant%3 == 0 else 0)+rng.randi_range(0,2)]
	voice.max_distance = 39
	voice.unit_size = 5
	voice.volume_db = -10 if distant else -4
	add_child(voice)
	voice.global_position = point
	get_tree().create_timer(voice.stream.get_length()+0.1).timeout.connect(_finish.bind(voice))
	voice.play()

func play_at(key: String, point: Vector3) -> void:
	var voice := AudioStreamPlayer3D.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = RATE
	stream.buffer_length = 1.0
	voice.stream = stream
	voice.max_distance = 64.0
	voice.unit_size = 5.0
	voice.volume_db = -3.0 if key == "shot" else -6.0
	add_child(voice)
	voice.global_position = point
	voice.play()
	var playback := voice.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback:
		playback.push_buffer(samples[key])
	get_tree().create_timer(float(LENGTHS[key])+0.13).timeout.connect(_finish.bind(voice))

func _finish(voice: AudioStreamPlayer3D) -> void:
	voice.stop()
	voice.queue_free()

func drain() -> void:
	# Даём микшеру завершить активные потоки до уничтожения дерева сцены.
	if get_child_count() > 0:
		for voice: AudioStreamPlayer3D in get_children():
			voice.stop()
		await get_tree().create_timer(0.15).timeout
