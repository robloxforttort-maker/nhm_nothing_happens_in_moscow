class_name Preferences
extends RefCounted

const FILE := "user://settings.cfg"
const RESOLUTIONS := [Vector2i(1280,720), Vector2i(1600,900), Vector2i(1920,1080), Vector2i(2560,1440), Vector2i(3840,2160)]
const CAPS := [0, 30, 60, 90, 120, 144]
const DISTANCES := [95, 165, 265]
const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "sprint", "jump", "crouch", "bag"]
const DEFAULT_KEYS := [KEY_W, KEY_S, KEY_A, KEY_D, KEY_SHIFT, KEY_SPACE, KEY_CTRL, KEY_TAB]

var values := {"cover":1,"trails":1,"materials":1,"architecture":1,"trees":1,"density":1, "preset":1, "resolution":0, "fullscreen":0, "vsync":1, "cap":2, "shadows":1,
	"distance":1, "effects":1, "volume":75, "sensitivity":40,
	"developer":int(OS.is_debug_build() or OS.has_feature("nhm_test"))}
var keys: Array = DEFAULT_KEYS.duplicate()

func _init() -> void:
	var config := ConfigFile.new()
	if config.load(FILE) == OK:
		for key: String in values:
			values[key] = config.get_value("video", key, values[key])
		for i: int in keys.size():
			keys[i] = config.get_value("controls", ACTIONS[i], keys[i])

		# Foundation saves could bind the new shop or reload shortcut.
		for i: int in keys.size():
			if keys[i] in [KEY_E,KEY_R,KEY_C,KEY_Q,KEY_P,KEY_G,KEY_H]:
				for replacement: int in DEFAULT_KEYS:
					if replacement not in keys:
						keys[i] = replacement
						break

func save() -> Error:
	var config := ConfigFile.new()
	for key: String in values:
		config.set_value("video", key, values[key])
	for i: int in keys.size():
		config.set_value("controls", ACTIONS[i], keys[i])
	return config.save(FILE)

func apply(view: Window) -> void:
	for i: int in keys.size():
		var action: String = ACTIONS[i]
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var key := InputEventKey.new()
		key.physical_keycode = keys[i]
		InputMap.action_add_event(action, key)
	if DisplayServer.get_name() != "headless":
		view.mode = Window.MODE_FULLSCREEN if values.fullscreen else Window.MODE_WINDOWED
		if not values.fullscreen:
			view.size = RESOLUTIONS[values.resolution]
			view.move_to_center()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = CAPS[values.cap]
	AudioServer.set_bus_volume_linear(0, values.volume / 100.0)
	RenderingServer.directional_shadow_atlas_set_size(4096 if values.shadows == 2 else 2048, true)

const PRESETS := ["Низкий","Средний","Высокий","Ультра","Пользовательский"]
const MATRIX := [[0,0,0],[1,1,1],[2,1,2],[2,2,2]]
func preset(index: int) -> void:
	values.preset = index
	if index<4:
		values.shadows = MATRIX[index][0]
		values.distance = MATRIX[index][1]
		values.effects = MATRIX[index][2]
		for key: String in ["cover","trails","materials","architecture","trees"]:
			values[key] = mini(2,index)
