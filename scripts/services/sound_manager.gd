class_name ProceduralAudio
extends Node
## Импульсные эффекты без файлов. Синтез выполняется один раз, воспроизведение позиционное.

const RATE := 22050
const LENGTHS := {"shot":0.46, "reload":0.75, "body":0.14, "head":0.22, "armor":0.28, "cry":0.63}
var samples: Dictionary[String,PackedVector2Array] = {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 1995
	for key: String in LENGTHS:
		samples[key] = _render(key)

func _render(key: String) -> PackedVector2Array:
	var frames := PackedVector2Array()
	var phase := 0.0
	var rumble := 0.0
	for i: int in int(RATE * LENGTHS[key]):
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0,1.0)
		rumble = lerpf(rumble,noise,0.09)
		var value := 0.0
		match key:
			"cry":
				# Голосовая огибающая с меняющейся высотой и формантами гласного.
				var pitch := 176+135*sin(PI*pow(t/0.63,0.58))+6*sin(42*t)
				phase += TAU*pitch/RATE
				var vowel := 0.0
				for n: int in range(1,14):
					var hz := pitch*n
					var gain := exp(-pow((hz-790)/185,2))+0.6*exp(-pow((hz-1230)/230,2))
					vowel += sin(phase*n)*(gain+0.32/n)
				value = (vowel*0.34+noise*0.08)*smoothstep(0,0.045,t)*(1-smoothstep(0.16,0.62,t))
			"shot":
				value = noise*exp(-90*t) + (rumble*1.6 + sin(510*t)*0.4)*exp(-14*t)
				if t > 0.088:
					value += noise*0.13*exp(-19*(t-0.088))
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

func play_at(key: String, point: Vector3) -> void:
	var voice := AudioStreamPlayer3D.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = RATE
	stream.buffer_length = 1.0
	voice.stream = stream
	if key == "cry":
		voice.pitch_scale = rng.randf_range(0.89,1.12)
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
