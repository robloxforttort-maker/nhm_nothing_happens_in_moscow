class_name WorldClock
extends Node3D

const SECONDS_PER_HOUR := 600.0
var hour := 15.6
var speed := 1.0
var sun := DirectionalLight3D.new()
var sunlight := 0.0
var daylight := 0.0
var night := 0.0
var horizon := Color.WHITE
var zenith := Color.WHITE

func _ready() -> void:
	add_child(sun)
	sun.directional_shadow_max_distance = 85
	sun.shadow_bias = 0.04
	update_light()

func advance(delta: float) -> void:
	hour = fposmod(hour + delta * speed / SECONDS_PER_HOUR, 24)
	update_light()

func display() -> String:
	var minutes := int(hour * 60.0)
	return "%02d:%02d" % [minutes / 60, minutes % 60]

func update_light() -> void:
	var phase := (hour - 12.0) * TAU / 24.0
	var altitude := cos(phase) * 0.92 - 0.36
	sun.rotation = Vector3(-altitude, -phase - 1.95, 0)
	daylight = smoothstep(-0.24, 0.22, altitude)
	night = 1.0 - smoothstep(0.04, 0.27, altitude)
	var dusk := 1.0 - smoothstep(0.0, 0.43, absf(altitude))
	horizon = Color("243354").lerp(Color("d2ebff"), daylight).lerp(Color("ffba92"), dusk * 0.78)
	zenith = Color("081129").lerp(Color("578aca"), daylight)
	sun.light_color = Color("fff5df").lerp(Color("ffac74"), dusk)
	sunlight = smoothstep(-0.02, 0.21, altitude) * 0.78
