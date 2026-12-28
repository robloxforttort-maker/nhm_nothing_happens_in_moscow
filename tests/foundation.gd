extends SceneTree

var failures := 0
var game: Node

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
	print(("ok   " if condition else "FAIL ") + message)

func frames(count: int) -> void:
	for i: int in count:
		await physics_frame

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.physical_keycode = code
	game._input(event)

func run() -> void:
	if FileAccess.file_exists(SaveGame.PATH) or FileAccess.file_exists(Preferences.FILE):
		printerr("Run via tests/check.sh in a fresh data directory")
		quit(1)
		return
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await frames(3)
	check(game.page is Home,"main menu")
	game.settings()
	var settings := game.page as Settings
	settings._capture(0)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_I
	key.pressed = true
	settings._input(key)
	settings.prefs.values.sensitivity = 58
	check(settings.prefs.save() == OK, "write settings")
	game.apply(Preferences.new())
	check(InputMap.action_get_events("move_forward")[0].physical_keycode == KEY_I and is_equal_approx(game.player.sensitivity,0.0029),"load controls")
	game.start(false)
	var player: Walker = game.player
	var clock: WorldClock = game.clock
	var weather: WeatherManager = game.weather
	var district: District = game.district
	var bag: Inventory = game.bag
	var wallet: Wallet = game.wallet
	await frames(10)
	check(player.is_on_floor(),"ground collision")
	player.rotation.y = 0
	var start := player.position
	Input.action_press("move_forward")
	await frames(15)
	var walk := start.z - player.position.z
	Input.action_press("sprint")
	await frames(15)
	Input.action_release("sprint")
	Input.action_release("move_forward")
	check(walk > 0.8 and start.z-player.position.z > 2.4*walk,"walking and sprint")
	Input.action_press("jump")
	await frames(6)
	Input.action_release("jump")
	check(player.position.y > 0.2,"jump")
	await frames(50)
	Input.action_press("crouch")
	await frames(12)
	check(player.capsule.height < 1.2 and player.camera.position.y < 1.1,"crouch")
	Input.action_release("crouch")
	await frames(12)
	check(player.capsule.height > 1.7,"stand")
	player.position = Vector3(10,0,50)
	check(player.test_move(player.global_transform,Vector3.RIGHT*6),"building collision")
	clock.hour = 23.5
	clock.advance(600)
	check(is_equal_approx(clock.hour,0.5) and clock.display()=="00:30","hour and midnight")
	clock.advance(14400)
	check(is_equal_approx(clock.hour,0.5),"four-hour day")
	district.update(player.position,clock.night)
	check(district.lights[0].visible,"night lighting")
	clock.hour = 12
	clock.advance(0)
	district.update(player.position,clock.night)
	check(not district.lights[0].visible,"day lighting")
	weather.advance(2.0)
	check(weather.mode==3,"automatic weather")
	weather.mode = 3
	weather.update(1,clock,player.position)
	check(weather.current.y > 0 and weather.current.y < 1,"weather transition")
	weather.update(50,clock,player.position)
	check(not weather.flakes.emitting and weather.environment.fog_density > 0.035,"fog")
	press(KEY_TAB)
	check(game.page is BagView and game.page.grid.get_child_count()==15,"Tab opens 15 slots")
	game.page._click(3)
	game.page._click(4)
	check(bag.counts[4]==3 and bag.slots[3]=="","merge stacks")
	bag.move(4,14)
	bag.move(14,0)
	check(bag.slots[14]=="tea" and bag.counts[0]==3,"move and swap")
	press(KEY_TAB)
	check(player.active,"Tab closes")
	check(wallet.credit(250) and wallet.spend(100) and not wallet.spend(1500) and not wallet.credit(-1) and wallet.balance==1400,"wallet API")
	press(KEY_F10)
	check(game.page is Developer,"debug panel")
	var count := district.body.get_child_count()
	var sample: Vector3 = district.body.get_child(count-5).position
	game.reload_district()
	check(game.district != district and game.district.body.get_child_count()==count and game.district.body.get_child(count-5).position==sample,"reload same seed")
	press(KEY_F10)
	var pos := player.position
	check(game.save() and game.save(),"write and replace save")
	game.start(false)
	game.start(true)
	check(player.position.is_equal_approx(pos) and is_equal_approx(clock.hour,12) and weather.mode==3,"restore world")
	check(wallet.balance==1400 and bag.counts[0]==3 and bag.slots[14]=="tea","restore belongings")
	press(KEY_ESCAPE)
	check(not player.active,"pause")
	game.home()
	check(game.page is Home and not game.playing,"return to menu")
	await frames(3)
	print("FOUNDATION PASSED" if not failures else "FAILED: %d" % failures)
	quit(1 if failures else 0)
