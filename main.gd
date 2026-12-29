extends Node3D

signal logged(message: String)

enum Screen { HOME, PLAY, PAUSE, BAG, SETTINGS, DEBUG, SHOP, DEAD, FLAT, CONTACT, CHECK, CUSTODY, REGISTER, PORTAL, DOCUMENT }

var district := District.new()
var shift := ShopShift.new()
var player := Walker.new()
var ride := Ride.new()
var clock := WorldClock.new()
var snow := SnowManager.new()
var weather := WeatherManager.new()
var wallet := Wallet.new()
var shops := Shops.new()
const CROWD := preload("res://scenes/street/StreetSpawner.tscn")
const DISPLAY := preload("res://ui/HUD.tscn")
@onready var session: SessionEvents = get_node("/root/GameManager")
var addresses: Addresses
var militia: Militia
var traffic: StreetTraffic
var crowd: CrowdManager
var citizen := Citizen.new()
var bag := Inventory.new()
var prefs := Preferences.new()
var ui := CanvasLayer.new()
var screen := Screen.HOME
var page: Control
var wheel: Control
var hud: CombatHUD
var playing := false
var history := PackedStringArray()
var autosave := 0.0

func _ready() -> void:
	get_tree().auto_accept_quit = false
	add_child(clock)
	add_child(weather)
	add_child(district)
	add_child(snow)
	add_child(shift)
	add_child(player)
	add_child(ride)
	session.player_died.connect(_death,CONNECT_DEFERRED)
	add_child(ui)
	wallet.changed.connect(func(v: int) -> void: record("Баланс • %d ₽" % v))
	bag.changed.connect(func() -> void: record("Инвентарь обновлён"))
	apply(prefs)
	home()
	print("NHM 1.3.2 READY")

func record(message: String) -> void:
	var entry := Time.get_time_string_from_system() + "   " + message
	history.append(entry)
	if history.size()>100:
		history.remove_at(0)
	logged.emit(entry)
	if screen==Screen.PLAY and is_instance_valid(hud):
		hud.notify(message)
	print(entry)

func apply(options: Preferences) -> void:
	prefs = options
	prefs.apply(get_window())
	get_viewport().msaa_3d = Viewport.MSAA_2X if prefs.values.shadows==2 else Viewport.MSAA_DISABLED
	player.sensitivity = prefs.values.sensitivity * 0.00005
	player.camera.far = Preferences.DISTANCES[prefs.values.distance]
	for mesh: MultiMeshInstance3D in district.detail:
		mesh.visibility_range_end = player.camera.far * 0.61 + 20
	district.bays.set_shader_parameter("detailed",prefs.values.materials>0)
	district.pavement.set_shader_parameter("quality",prefs.values.materials)
	for batch: MultiMeshInstance3D in district.architecture:
		batch.visibility_range_end = [72,125,230][prefs.values.architecture]
	for batch: MultiMeshInstance3D in district.vegetation:
		batch.visibility_range_end = [63,111,184][prefs.values.trees]
	clock.sun.shadow_enabled = prefs.values.shadows > 0
	clock.sun.directional_shadow_max_distance = 120 if prefs.values.shadows == 2 else 65
	snow.configure(district,prefs.values.cover,prefs.values.trails)
	weather.set_quality(prefs.values.effects)
	record("Настройки применены")

func reload_district() -> void:
	var wire_visible := district.wire.visible
	remove_child(district)
	district.queue_free()
	district = District.new()
	add_child(district)
	if crowd:
		crowd.paths = district.paths
		crowd.signals = district.signals
		for citizen: StreetActor in get_tree().get_nodes_in_group("street"):
			citizen.steering.paths = district.paths
	district.wire.visible = wire_visible
	apply(prefs)
	record("Район загружен • seed %d" % District.SEED)

func _show(next: Screen, control: Control) -> void:
	if wheel: close_wheel(false)
	if page:
		ui.remove_child(page)
		page.queue_free()
	screen = next
	page = control
	ui.add_child(page)
	if next!=Screen.PLAY:
		page.modulate.a = 0
		page.create_tween().tween_property(page,"modulate:a",1.0,0.19)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	player.active = next == Screen.PLAY
	session.in_play = player.active
	shift.process_mode = Node.PROCESS_MODE_INHERIT if player.active else Node.PROCESS_MODE_DISABLED
	if crowd:
		crowd.process_mode = Node.PROCESS_MODE_INHERIT if player.active else Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if player.active else Input.MOUSE_MODE_VISIBLE
	ride.set_playing(session.in_play)

func _clear_crowd() -> void:
	player.collapse.reset()
	if addresses:
		if addresses.inside: player.camera.make_current()
		addresses.free()
		addresses = null
	if militia:
		militia.free()
		militia = null
	if traffic:
		traffic.free()
		traffic = null
	if crowd:
		remove_child(crowd)
		crowd.queue_free()
		crowd = null

func _death() -> void:
	if player.health.health>0 or not playing:
		return
	# Не перезаписываем последнее сохранение после гибели.
	playing = false
	var fall := FallView.new()
	_show(Screen.DEAD,fall)
	fall.begin(player,_death_menu)

func _death_menu() -> void:
	player.camera.make_current()
	hud = DISPLAY.instantiate() as CombatHUD
	_show(Screen.DEAD,hud)
	hud.show_death(home,start,register)

func home() -> void:
	if playing and not save():
		return
	playing = false
	ride.clear()
	_clear_crowd()
	player.restore_weapon(-1)
	district.wire.visible = false
	clock.hour = 16.28
	clock.advance(0)
	weather.mode = 2
	weather.current = Vector3(0.81,0.82,0.008)
	player.position = Vector3(-5.3,1.1,46)
	player.rotation.y = -0.68
	player.camera.rotation.x = 0.16
	var menu := Home.new()
	_show(Screen.HOME,menu)
	menu.build(self)

func register() -> void:
	var form := PassportView.new()
	_show(Screen.REGISTER,form)
	form.registration(self)

func portal() -> void:
	var window := GosPortal.new()
	_show(Screen.PORTAL,window)
	window.build(self)

func passport() -> void:
	var form := PassportView.new()
	_show(Screen.DOCUMENT,form)
	form.display(citizen,play)

func start(resume: bool, identity: Dictionary = {}) -> void:
	var data := SaveGame.read() if resume else {}
	if resume and data.is_empty():
		record("Ошибка чтения сохранения")
		return
	for prop: Node in get_tree().get_nodes_in_group("discarded"): prop.queue_free()
	citizen.restore(data.get("citizen",{}) if resume else {"passport":identity})
	ride.clear()
	player.position = data.get("position",Vector3(7.2,0.1,48))
	player.velocity = Vector3.ZERO
	var angles: Vector2 = data.get("rotation",Vector2(-0.43,0.035))
	player.rotation.y = angles.x
	player.camera.rotation.x = angles.y
	clock.hour = data.get("hour",16.12)
	clock.speed = 1
	snow.restore(data.get("snow",0.065))
	weather.hours_left = data.get("hours_left",2.0)
	weather.mode = data.get("weather",2)
	weather.current = WeatherManager.STATES[weather.mode]
	bag.restore(data.get("items",[["tea",1],["book",1],["key",1],["apple",2],["apple",1]]))
	wallet.restore(data.get("rubles",1250))
	shops.restore(data.get("stock",{}))
	player.restore_weapon(data.get("ammo",-1))
	if player.arms.has(1): player.arms[1].reserve = data.get("reserve",48)
	if data.get("rifle",-1)>=0:
		player.grant(2)
		player.arms[2].ammo = data.rifle
		player.arms[2].reserve = data.rifle_reserve
	player.health.health = data.get("hp",player.health.max_health)
	player.health.state = HealthComponent.State.ALIVE
	_clear_crowd()
	shift.reset()
	crowd = CROWD.instantiate() as CrowdManager
	crowd.residents = data.get("residents",{})
	crowd.paths = district.paths
	crowd.budget.configure(prefs.values.density)
	crowd.signals = district.signals
	add_child(crowd)
	ride.spawn(player,snow,data.get("vehicle",{}))
	traffic = StreetTraffic.new()
	add_child(traffic)
	traffic.build(self,data.get("traffic",[]))
	militia = Militia.new()
	add_child(militia)
	militia.build(self)
	addresses = Addresses.new()
	add_child(addresses)
	addresses.build(self)
	playing = true
	autosave = 0
	record("Продолжение" if resume else "Новая игра")
	play()

func play() -> void:
	hud = DISPLAY.instantiate() as CombatHUD
	_show(Screen.PLAY,hud)

func custody(fine: int) -> void:
	_show(Screen.CUSTODY,Control.new())
	var panel := Widgets.panel(page,"Задержание   •   ОВД",550,play)
	Widgets.label(panel,"Штраф %d ₽   •   Оружие изъято"%fine)
	Widgets.button(panel,"Выйти из отдела",play,true)

func pause() -> void:
	_show(Screen.PAUSE,Control.new())
	var menu := Widgets.panel(page,"Пауза",430,play)
	Widgets.button(menu,"Вернуться",play,true)
	Widgets.button(menu,citizen.badge(),portal)
	Widgets.button(menu,"Настройки",settings)
	Widgets.button(menu,"Сохранить и выйти в меню",home)
	Widgets.button(menu,"Выход из игры",exit_game)

func settings() -> void:
	var view := Settings.new()
	_show(Screen.SETTINGS,view)
	view.build(pause if playing else home,apply)

func save() -> bool:
	if player.health.health<=0:
		return false
	var success := SaveGame.write(player,clock,weather,bag,wallet,shops,crowd.snapshot() if crowd else {},snow.depth,ride.snapshot(),citizen.snapshot(),traffic.snapshot() if traffic else []) == OK
	record("Игра сохранена" if success else "Ошибка записи сохранения")
	if not success:
		Widgets.label(page,"Ошибка записи сохранения",18,Widgets.ORANGE).position = Vector2(24,90)
	return success

func exit_game() -> void:
	if not playing or save():
		session.in_play = false
		player.active = false
		await get_node("/root/SoundManager").drain()
		get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		exit_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and screen == Screen.PLAY:
		pause()

func close_wheel(confirm: bool) -> void:
	if confirm and not player.collapse.body: player.select_slot(wheel.selection)
	wheel.free()
	wheel = null

func _input(event: InputEvent) -> void:
	if screen==Screen.PLAY:
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_MIDDLE:
			if event.pressed and not wheel and not ride.boarding and not player.collapse.body and not is_instance_valid(player.carried):
				wheel = preload("res://ui/wheel.gd").new()
				wheel.game = self
				ui.add_child(wheel)
			elif not event.pressed and wheel: close_wheel(true)
			get_viewport().set_input_as_handled()
			return
		if wheel:
			wheel.handle(event)
			get_viewport().set_input_as_handled()
			return
		if ride.boarding: return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if player.collapse.body and screen==Screen.PLAY: return
	if event.keycode == KEY_ESCAPE:
		match screen:
			Screen.PLAY: pause()
			Screen.FLAT: addresses.leave()
			Screen.CONTACT: play()
			Screen.BAG, Screen.PAUSE, Screen.DEBUG, Screen.SHOP, Screen.PORTAL, Screen.DOCUMENT: play()
			Screen.REGISTER: home()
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
	elif event.physical_keycode==KEY_X and screen==Screen.PLAY and not ride.seated:
		player.discard()
	elif event.physical_keycode==KEY_H and screen==Screen.PLAY:
		militia.surrender()
	elif event.physical_keycode==KEY_G and screen in [Screen.PLAY,Screen.PORTAL]:
		if screen==Screen.PLAY: portal()
		else: play()
	elif event.physical_keycode==KEY_P and screen in [Screen.PLAY,Screen.DOCUMENT]:
		if screen==Screen.PLAY: passport()
		else: play()
	elif event.physical_keycode == KEY_Q and screen==Screen.PLAY and ride.seated:
		var message := ride.toggle_window()
		if not message.is_empty(): record(message)
	elif event.physical_keycode == KEY_C and screen==Screen.PLAY and ride.seated:
		ride.switch_view()
	elif event.physical_keycode == KEY_E and screen in [Screen.PLAY, Screen.SHOP]:
		if screen == Screen.SHOP:
			play()
		else:
			var store := Shops.nearby(player.position)
			if not ride.seated and player.assist(): return
			if addresses.nearby():
				addresses.use()
				return
			if ride.seated or (store==Shops.Store.NONE and ride.near_door()):
				var warning := ride.interact()
				if not warning.is_empty(): record(warning)
			elif store==Shops.Store.NONE and traffic.near():
				traffic.take(traffic.near())
			elif shift.available(store,clock.hour):
				var shop := ShopView.new()
				_show(Screen.SHOP,shop)
				shop.build(self,store,play)
	elif event.is_action_pressed("bag") and not ride.seated:
		if screen == Screen.BAG:
			play()
		elif screen == Screen.PLAY:
			var view := BagView.new()
			_show(Screen.BAG,view)
			view.build(bag,play,passport,citizen.document)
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
	var eye := ride.camera.global_position if ride.seated and not ride.leaning else player.camera.global_position
	weather.update(delta if playing else 0.0,clock,eye)
	if screen in [Screen.PLAY,Screen.DEBUG]:
		snow.advance(delta*clock.speed/WorldClock.SECONDS_PER_HOUR,weather.current.y)
	snow.follow(player)
	weather.flakes.visible = not (eye.x > 12 and eye.x < 24 and eye.z > 35 and eye.z < 65)
	shift.update(delta if screen==Screen.PLAY else 0,clock.hour,eye)
	district.bays.set_shader_parameter("hour",clock.hour)
	district.update(eye,clock.night)
	if screen == Screen.PLAY:
		hud.status = "%s    /    %s      •      %d ₽" % [clock.display(),WeatherManager.NAMES[weather.mode],wallet.balance]
		hud.status += "    /    "+citizen.badge()
		var store := Shops.nearby(player.position)
		hud.hint = OS.get_keycode_string(prefs.keys[-1])+"   Инвентарь      Esc   Меню"
		if ride.seated:
			hud.hint = "E   "+addresses.nearby() if addresses.nearby() else ride.dashboard()
		elif is_instance_valid(player.carried): hud.hint = "E   Опустить раненого"
		elif player.nearby_prop(): hud.hint = "E   Подобрать оружие"
		elif store != Shops.Store.NONE:
			hud.hint = "E   Поговорить    /    " + Shops.TITLES[store] if shift.available(store,clock.hour) else ("Продавец недоступен" if shift.opened else "Закрыто   /   ежедневно с 09:00 до 19:00")
		elif addresses.nearby():
			hud.hint = "E   "+addresses.nearby()
		elif ride.near_door():
			hud.hint = "Седан уничтожен" if ride.damage.state>=VehicleDamage.Stage.BURNING else "E   Сесть в седан"
		elif traffic.near():
			hud.hint = "E   Занять автомобиль"
		elif ride.car.position.distance_to(player.position)<5:
			hud.hint = "Седан рядом   •   Подойдите к боковой двери"
		autosave += delta
		if autosave >= 60:
			autosave = 0
			save()
