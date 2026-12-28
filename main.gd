extends Node3D

signal logged(message: String)

enum Screen { HOME, PLAY, PAUSE, BAG, SETTINGS, DEBUG, SHOP }

var district := District.new()
var player := Walker.new()
var clock := WorldClock.new()
var weather := WeatherManager.new()
var wallet := Wallet.new()
var shops := Shops.new()
var hint: Label
var bag := Inventory.new()
var prefs := Preferences.new()
var ui := CanvasLayer.new()
var screen := Screen.HOME
var page: Control
var hud: Label
var playing := false
var history := PackedStringArray()
var autosave := 0.0

func _ready() -> void:
	get_tree().auto_accept_quit = false
	add_child(clock)
	add_child(weather)
	add_child(district)
	add_child(player)
	add_child(ui)
	wallet.changed.connect(func(v: int) -> void: record("Баланс • %d ₽" % v))
	bag.changed.connect(func() -> void: record("Инвентарь обновлён"))
	apply(prefs)
	home()

func record(message: String) -> void:
	var entry := Time.get_time_string_from_system() + "   " + message
	history.append(entry)
	if history.size()>100:
		history.remove_at(0)
	logged.emit(entry)
	print(entry)

func apply(options: Preferences) -> void:
	prefs = options
	prefs.apply(get_window())
	player.sensitivity = prefs.values.sensitivity * 0.00005
	player.camera.far = Preferences.DISTANCES[prefs.values.distance]
	for mesh: MultiMeshInstance3D in district.detail:
		mesh.visibility_range_end = player.camera.far * 0.76 + 42
	clock.sun.shadow_enabled = prefs.values.shadows > 0
	clock.sun.directional_shadow_max_distance = 120 if prefs.values.shadows == 2 else 65
	weather.set_quality(prefs.values.effects)
	record("Настройки применены")

func reload_district() -> void:
	var wire_visible := district.wire.visible
	remove_child(district)
	district.queue_free()
	district = District.new()
	add_child(district)
	district.wire.visible = wire_visible
	apply(prefs)
	record("Район загружен • seed %d" % District.SEED)

func _show(next: Screen, control: Control) -> void:
	if page:
		ui.remove_child(page)
		page.queue_free()
	screen = next
	page = control
	ui.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player.active = next == Screen.PLAY
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if player.active else Input.MOUSE_MODE_VISIBLE

func home() -> void:
	if playing and not save():
		return
	playing = false
	player.restore_weapon(-1)
	district.wire.visible = false
	clock.hour = 16.28
	clock.advance(0)
	weather.mode = 2
	weather.current = Vector3(0.15,0.68,0.002)
	player.position = Vector3(-5.3,1.1,46)
	player.rotation.y = -0.68
	player.camera.rotation.x = 0.16
	var menu := Home.new()
	_show(Screen.HOME,menu)
	menu.build(self)

func start(resume: bool) -> void:
	var data := SaveGame.read() if resume else {}
	if resume and data.is_empty():
		record("Ошибка чтения сохранения")
		return
	player.position = data.get("position",Vector3(7.2,0.1,48))
	player.velocity = Vector3.ZERO
	var angles: Vector2 = data.get("rotation",Vector2(-0.86,0.06))
	player.rotation.y = angles.x
	player.camera.rotation.x = angles.y
	clock.hour = data.get("hour",16.12)
	clock.speed = 1
	weather.hours_left = data.get("hours_left",2.0)
	weather.mode = data.get("weather",2)
	weather.current = WeatherManager.STATES[weather.mode]
	bag.restore(data.get("items",[["tea",1],["book",1],["key",1],["apple",2],["apple",1]]))
	wallet.restore(data.get("rubles",1250))
	shops.restore(data.get("stock",{}))
	player.restore_weapon(data.get("ammo",-1))
	playing = true
	autosave = 0
	record("Продолжение" if resume else "Новая игра")
	play()

func play() -> void:
	_show(Screen.PLAY,Control.new())
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud = Widgets.label(page,"",17)
	hud.position = Vector2(24,22)
	hud.add_theme_stylebox_override("normal",Widgets.style(Color("091523d9")))
	hint = Widgets.label(page,"",15)
	if player.weapon:
		var reticle := Widgets.label(page,"+",18)
		reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	hint.position = Vector2(24,650)
	hint.add_theme_stylebox_override("normal",Widgets.style(Color("091523aa")))

func pause() -> void:
	_show(Screen.PAUSE,Control.new())
	var menu := Widgets.panel(page,"Пауза",430,play)
	Widgets.button(menu,"Вернуться",play,true)
	Widgets.button(menu,"Настройки",settings)
	Widgets.button(menu,"Сохранить и выйти в меню",home)
	Widgets.button(menu,"Выход из игры",exit_game)

func settings() -> void:
	var view := Settings.new()
	_show(Screen.SETTINGS,view)
	view.build(pause if playing else home,apply)

func save() -> bool:
	var success := SaveGame.write(player,clock,weather,bag,wallet,shops) == OK
	record("Игра сохранена" if success else "Ошибка записи сохранения")
	if not success:
		Widgets.label(page,"Ошибка записи сохранения",18,Widgets.ORANGE).position = Vector2(24,90)
	return success

func exit_game() -> void:
	if not playing or save():
		get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		exit_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == Screen.PLAY:
		pause()

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		match screen:
			Screen.PLAY: pause()
			Screen.BAG, Screen.PAUSE, Screen.DEBUG, Screen.SHOP: play()
			Screen.SETTINGS:
				if playing:
					pause()
				else:
					home()
	elif (event.keycode == KEY_F10 or event.physical_keycode == KEY_F10) and prefs.values.developer:
		if screen == Screen.DEBUG:
			play()
		elif screen == Screen.PLAY:
			var dev := Developer.new()
			_show(Screen.DEBUG,dev)
			dev.build(self,play)
	elif event.physical_keycode == KEY_E and screen in [Screen.PLAY, Screen.SHOP]:
		if screen == Screen.SHOP:
			play()
		else:
			var store := Shops.nearby(player.position)
			if store != Shops.Store.NONE:
				var shop := ShopView.new()
				_show(Screen.SHOP,shop)
				shop.build(self,store,play)
	elif event.is_action_pressed("bag"):
		if screen == Screen.BAG:
			play()
		elif screen == Screen.PLAY:
			var view := BagView.new()
			_show(Screen.BAG,view)
			view.build(bag,play)
	else:
		return
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if screen in [Screen.PLAY,Screen.DEBUG]:
		clock.advance(delta)
		if screen == Screen.PLAY:
			var before := weather.mode
			weather.advance(delta * clock.speed / WorldClock.SECONDS_PER_HOUR)
			if before != weather.mode:
				record("Погода • " + WeatherManager.NAMES[weather.mode])
	else:
		clock.advance(0)
	var eye := player.camera.global_position
	weather.update(delta if playing else 0.0,clock,eye)
	weather.flakes.visible = not (eye.x > 12 and eye.x < 24 and eye.z > 35 and eye.z < 65)
	district.update(eye,clock.night)
	if screen == Screen.PLAY:
		hud.text = "%s    /    %s      •      %d ₽" % [clock.display(),WeatherManager.NAMES[weather.mode],wallet.balance]
		var store := Shops.nearby(player.position)
		hint.text = OS.get_keycode_string(prefs.keys[-1])+"   Инвентарь      Esc   Меню"
		if store != Shops.Store.NONE:
			hint.text = "E   Поговорить    /    " + Shops.TITLES[store]
		if player.weapon:
			hud.text += "     •     Пистолет   %d / %d" % [player.weapon.ammo,player.weapon.data.magazine_size]
		autosave += delta
		if autosave >= 60:
			autosave = 0
			save()
