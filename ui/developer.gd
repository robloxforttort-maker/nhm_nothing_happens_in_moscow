class_name Developer
extends Control

var frame_ms := 0.0
var root_game: Node
var stats: Label
var player: Walker
var output: TextEdit

func build(game: Node, close: Callable) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var card := Widgets.panel(self,"Диагностика района",840,close)
	root_game = game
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
	Widgets.button(actions,"Вызвать седан",func() -> void:
		if game.ride.relocate():
			game.record("Седан рядом • "+game.ride.plate+" 77")
		else:
			game.record("Выйдите из машины и найдите свободное место")
	)
	var vehicle := Widgets.row(card)
	Widgets.button(vehicle,"Починить седан",func() -> void:
		game.ride.repair()
	)
	var zones := CheckButton.new()
	zones.text = "Зоны попаданий"
	zones.button_pressed = game.ride.debug_zones
	zones.toggled.connect(func(on: bool) -> void:
		game.ride.debug_zones = on
		game.ride.damage.show_zones(on)
	)
	vehicle.add_child(zones)
	var gear := Widgets.row(card)
	Widgets.button(gear,"Выдать пистолет",func() -> void:
		player.grant(1)
		game.record("Пистолет • удерживайте колесо мыши")
	)
	Widgets.button(gear,"Выдать автомат",func() -> void:
		player.grant(2)
		game.record("Автомат • удерживайте колесо мыши")
	)
	Widgets.button(gear,"Выдать 60 патронов",func() -> void:
		if player.arms.is_empty(): game.record("Сначала получите оружие")
		for gun: Weapon in player.arms.values(): gun.reserve += 60
	)
	var cases := Widgets.row(card)
	Widgets.button(cases,"Свидетель",func() -> void:
		game.militia.crime(player.position,"Стрельба","")
		game.record("Звонков в работе • %d"%game.militia.reports.size())
	)
	Widgets.button(cases,"+ Дело",func() -> void:
		var dept: Militia = game.militia
		dept.confirm(dept.evidence(player.position,"Проверка","тест %d"%dept.victims.size(),true))
	)
	Widgets.button(cases,"Закрыть",func() -> void:
		game.militia.close_case("Проверка")
	)
	Widgets.button(cases,"ДПС",func() -> void:
		game.militia.gai.cooldown = 0
		game.militia.gai.request("Проверка документов",player.position,true)
	)
	Widgets.button(cases,"Смена сигнала",func() -> void:
		game.district.signals.phase = fmod(game.district.signals.phase+14,28)
	)
	output = TextEdit.new()
	output.editable = false
	output.custom_minimum_size.y = 42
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

func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	frame_ms = lerpf(frame_ms,delta*1000,0.18) if frame_ms>0 else delta*1000
	var fps := Engine.get_frames_per_second()
	var active: int = root_game.crowd.budget.active + root_game.shift.present
	stats.text = "%d FPS   /   %.1f мс   /   %.1f МБ   /   отрисовок %d   /   объектов %d   /   NPC %d\n%s    •    %s    •    %s    /    XYZ  %.1f   %.1f   %.1f" % [
		fps,frame_ms,OS.get_static_memory_usage()/1048576.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),active,
		Preferences.PRESETS[root_game.prefs.values.preset],root_game.clock.display(),
		WeatherManager.NAMES[root_game.weather.mode],player.position.x,player.position.y,player.position.z]
	var winter: SnowManager = root_game.snow
	var weather: WeatherManager = root_game.weather
	stats.text += "\nМашин %d   /   Снег %d%%   /   среднее %.1f см   /   +%.1f см в час   /   частиц ≈%d   /   %s   /   %d мкс" % [
		get_tree().get_nodes_in_group("sedan_damage").size(),100*weather.current.y,(winter.mean_factor*winter.depth+winter.mean_bank)*100,winter.rate*100,
		int(weather.flakes.amount*weather.flakes.amount_ratio) if weather.flakes.visible else 0,
		["Низкое","Среднее","Высокое"][weather.quality],winter.cost_us]
