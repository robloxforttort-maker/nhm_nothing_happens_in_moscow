class_name ProceduralAudio
extends Node
## Пространственные голоса и один раз синтезированные звуки оружия и попаданий.

const RATE := 22050
const LENGTHS := {"fresh":0.39,"packed":0.3,"ice":0.24,"asphalt":0.2,"shot":1.16, "reload":0.75, "body":0.14, "head":0.22, "armor":0.28, "glass":0.48}
var samples: Dictionary[String,PackedVector2Array] = {}
var breathing := PackedVector2Array()
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 1995
	var limiter := AudioEffectLimiter.new()
	limiter.ceiling_db = -1.
	AudioServer.add_bus_effect(0,limiter)
	for key: String in LENGTHS:
		samples[key] = _render(key)
	# Два неровных выдоха с шумом и тихим голосовым тоном.
	var air := 0.0
	for i: int in int(RATE*1.9):
		var t := float(i)/RATE
		air = lerpf(air,rng.randf_range(-1,1),0.24)
		var wave := sin(TAU*109*t+sin(t*24)*2.1)
		var env := pow(absf(sin(PI*t/0.95)),1.6)
		breathing.append(Vector2.ONE*env*(air*0.45+wave*0.055)*(0.76+0.24*sin(t*38)))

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
			"fresh","packed","ice","asphalt":
				var profile: int = ["fresh","packed","ice","asphalt"].find(key)
				var hit := t+0.01
				var pulse := exp(-hit*(13+profile*7))+0.45*exp(-absf(t-0.094)*45)
				var crunch := noise*(0.15+0.49*pow(absf(sin(91*t)),4))
				value = ([crunch,rumble*1.1+crunch*0.5,0.25*noise+sin(t*5120)*0.16,rumble*0.8][profile]+0.31*sin(t*473))*pulse
			"shot":
				# Резкая атака, низкочастотный удар и короткие отражения от фасадов.
				echo = lerpf(echo,rumble,0.032)
				var transient := noise*exp(-130*t) + rumble*2.8*exp(-33*t)
				var thump := sin(TAU*(87+84*exp(-29*t))*t)*0.84*exp(-19*t)
				value = .045*sin(TAU*3120*t)*exp(-3*t) + transient*1.24 + thump*1.46 + echo*3.9*exp(-3.1*t) + noise*0.55*exp(-46*t)
				for delay: float in [0.044,0.085,0.133,0.24,0.36]:
					if t > delay:
						value += rumble*0.79*exp(-13*(t-delay))*exp(-delay*3)
			"reload":
				for click: float in [0.0,0.31,0.58,0.65]:
					if t >= click:
						value += (noise+sin(5800*t)*0.4)*exp(-95*(t-click))*0.65
			"body":
				value = (rumble + 0.6*sin(760*t))*exp(-30*t)
			"head":
				value = (noise*0.43+sin(11500*t)*0.33)*exp(-27*t)
			"glass":
				value = noise*.85*exp(-54*t)
				for i_chip: int in 8:
					var age := t-.005*i_chip*i_chip
					if age>=0:
						value += (.19*sin(TAU*(2137+437*i_chip)*age)+.11*noise)*exp(-31*age)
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
	voice.volume_db = -1.5 if key=="shot" else (-15 if key in ["fresh","packed","ice","asphalt"] else -6)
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
	# Игровой цикл перед вызовом уже остановлен.
	# Даём микшеру завершить активные потоки до уничтожения дерева сцены.
	if get_child_count() > 0:
		for voice: AudioStreamPlayer3D in get_children():
			voice.stop()
		await get_tree().create_timer(0.15).timeout

func strain(point: Vector3, variant: int, moan: bool) -> AudioStreamPlayer3D:
	var sound := AudioStreamPlayer3D.new()
	add_child(sound)
	sound.global_position = point
	sound.unit_size = 4
	sound.max_distance = 16
	if moan:
		sound.stream = VOICES[4 if variant%3==0 else 1]
		sound.pitch_scale = 0.79
		sound.volume_db = -10
		sound.attenuation_filter_cutoff_hz = 1350
		sound.play()
	else:
		var stream := AudioStreamGenerator.new()
		stream.mix_rate = RATE
		stream.buffer_length = 2.1
		sound.stream = stream
		sound.play()
		var playback := sound.get_stream_playback() as AudioStreamGeneratorPlayback
		if playback:
			playback.push_buffer(breathing)
	get_tree().create_timer(2.35).timeout.connect(_finish.bind(sound))
	return sound
