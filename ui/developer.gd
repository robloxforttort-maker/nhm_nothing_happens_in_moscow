class_name Developer
extends Control

var stats: Label
var player: Walker
var output: TextEdit

func build(game: Node, close: Callable) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var card := Widgets.panel(self,"Разработчик",720,close)
	player = game.player
	stats = Widgets.label(card,"",16,Widgets.ORANGE)
	var clock: WorldClock = game.clock
	var weather: WeatherManager = game.weather
	var wallet: Wallet = game.wallet
	_number(card,"Время суток, ч",clock.hour,23.99,0.01,func(v: float) -> void:
		clock.hour = v
		game.record("Время • " + clock.display())
	)
	_number(card,"Скорость часов ×",clock.speed,3600,0.1,func(v: float) -> void:
		clock.speed = v
		game.record("Скорость × " + str(v))
	)
	Widgets.choice(card,"Погода",WeatherManager.NAMES,weather.mode,func(v: int) -> void:
		weather.mode = v
		game.record("Погода • " + WeatherManager.NAMES[v])
	)
	_number(card,"Баланс, ₽",wallet.balance,999999999,1,func(v: float) -> void: wallet.restore(int(v)))
	var actions := Widgets.row(card)
	var check := CheckButton.new()
	check.text = "Коллизии"
	check.button_pressed = game.district.wire.visible
	check.toggled.connect(func(on: bool) -> void: game.district.wire.visible = on)
	actions.add_child(check)
	Widgets.button(actions,"Перезагрузить район",game.reload_district)
	var gear := Widgets.row(card)
	Widgets.button(gear,"Выдать пистолет",func() -> void:
		if player.weapon:
			game.record("Пистолет уже экипирован")
		else:
			player.equip_pistol()
			game.record("Пистолет выдан")
	)
	Widgets.button(gear,"Выдать 60 патронов",func() -> void:
		if player.weapon:
			player.weapon.reserve += 60
			game.record("Резерв • %d патронов" % player.weapon.reserve)
		else:
			game.record("Сначала выдайте пистолет")
	)
	Widgets.label(card,"ЖУРНАЛ СИСТЕМ",15,Widgets.MUTED)
	output = TextEdit.new()
	output.editable = false
	output.custom_minimum_size.y = 130
	card.add_child(output)
	output.text = "\n".join(game.history)
	output.scroll_vertical = output.get_line_count()
	game.logged.connect(_append)

func _append(message: String) -> void:
	output.text += "\n" + message
	output.scroll_vertical = output.get_line_count()

func _number(parent: Node, title: String, value: float, limit: float, step: float, callback: Callable) -> void:
	var spin := SpinBox.new()
	spin.max_value = limit
	spin.step = step
	spin.value = value
	spin.custom_minimum_size.x = 190
	spin.value_changed.connect(callback)
	Widgets.row(parent,title).add_child(spin)

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	stats.text = "%d FPS     /     %.1f МБ     /     XYZ  %.1f   %.1f   %.1f" % [
		Engine.get_frames_per_second(), OS.get_static_memory_usage()/1048576.0,
		player.position.x,player.position.y,player.position.z]
