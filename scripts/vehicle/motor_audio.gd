class_name MotorAudio
extends Node3D
## Короткие монофонические PCM-буферы. У двигателя и шин отдельные петли.
const RATE := 22050
static var sounds: Dictionary[String,AudioStreamWAV] = {}
var spatial := false
var engine := AudioStreamPlayer3D.new()
var tires := AudioStreamPlayer3D.new()
var squeal := AudioStreamPlayer3D.new()

func _ready() -> void:
	for key: String in ["alarm","horn","tick","siren","whistle","radio","door","start","bump","blast","engine","tires","brake"]:
		if not sounds.has(key):
			sounds[key] = _sample(key)
	for loop: AudioStreamPlayer3D in [engine,tires,squeal]:
		add_child(loop)
		loop.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE if spatial else AudioStreamPlayer3D.ATTENUATION_DISABLED
	engine.stream = sounds.engine
	tires.stream = sounds.tires
	squeal.stream = sounds.brake

func effect(key: String, level := -8.0) -> void:
	var sound := AudioStreamPlayer3D.new()
	add_child(sound)
	sound.stream = sounds[key]
	sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE if spatial else AudioStreamPlayer3D.ATTENUATION_DISABLED
	sound.volume_db = level
	sound.finished.connect(sound.queue_free)
	sound.play()

func running(on: bool) -> void:
	for loop: AudioStreamPlayer3D in [engine,tires,squeal]:
		if on:
			loop.volume_db = -60
			loop.play()
		else:
			loop.stop()

func mix_drive(car: SedanChassis, road_speed := -1.) -> void:
	var pace := car.linear_velocity.length() if road_speed<0 else road_speed
	engine.pitch_scale = maxf(.1,car.rpm/1800)
	engine.volume_db = -11+4*absf(car.throttle) if car.motor_health>0 else -80
	tires.volume_db = linear_to_db(minf(.31,pace*.009+car.skid*.04))
	tires.pitch_scale = .62+pace*.026
	squeal.volume_db = -15 if (car.braking and pace>3) or car.skid>3 else -70

static func _sample(key: String) -> AudioStreamWAV:
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = RATE
	var data := PackedByteArray()
	data.resize(RATE*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1995
	var noise := 0.0
	for i: int in RATE:
		var t := float(i)/RATE
		var a := TAU*t
		noise = lerpf(noise,rng.randf_range(-1,1),.27)
		var value := 0.0
		match key:
			"engine": value = .44*sin(a*60+.2*sin(a*15))+.25*sin(a*120)+.13*sin(a*181)+noise*.12
			"tires": value = noise*(.65+.22*cos(a*17))
			"brake": value = .23*sin(870*a+4*sin(a*13))+noise*.66
			"horn": value = (.28*sin(a*370)+.25*sin(a*459))*clampf((.45-t)*25,0,1)
			"tick": value = .35*sin(a*1030)*exp(-21*t)
			"alarm": value = .42*sin(a*(950 if int(t*6)%2 else 1320))*clampf((1.-t)*20,0,1)
			"siren": value = .42*sin(a*716+45*sin(a*2))
			"whistle": value = .33*sin(a*2460+6*sin(a*13))*clampf((.56-t)*20,0,1)
			"radio": value = noise*(.21+.16*sin(a*19))+.09*sin(a*835)*exp(-19*t)
			"door": value = (.57*sin(a*108)+noise)*exp(-26*t)+noise*exp(-80*absf(t-.14))
			"blast": value = (.7*sin(a*(65-31*t))+noise*1.5)*exp(-4*t)
			"bump": value = (.64*sin(a*(71-55*t))+noise)*exp(-10*t)
			"start": value = (.36*sin(a*(49+46*t))+noise)*(.56+.41*sin(a*11))*(1-t)
		data.encode_s16(i*2,int(clampf(value,-1,1)*30000))
	if key in ["engine","tires","brake","siren"]:
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_end = RATE
	wave.data = data
	return wave
