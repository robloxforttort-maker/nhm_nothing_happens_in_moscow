extends SceneTree
## Also runs as an external script against the exported Windows executable.

var failures := 0
var game: Node

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, title: String) -> void:
	if not condition:
		failures += 1
	print(("ok   " if condition else "FAIL ") + title)

func press(code: Key, repeat := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.echo = repeat
	event.pressed = true
	root.push_input(event)
	event.pressed = false
	root.push_input(event)

func run() -> void:
	if FileAccess.file_exists("user://district.cfg") or FileAccess.file_exists("user://settings.cfg"):
		printerr("Use an empty user data directory")
		quit(1)
		return
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	game.start(false)
	await physics_frame
	var player: CharacterBody3D = game.player
	var shops: RefCounted = game.shops
	var bag: RefCounted = game.bag
	var wallet: RefCounted = game.wallet
	var graphical := DisplayServer.get_name() != "headless"
	check(game.prefs.values.developer == 1,"developer mode defaults on for test builds")
	game.prefs.values.developer = 0
	game.prefs.save()
	game.settings()
	check(game.page.prefs.values.developer == 0,"developer setting persisted")
	game.play()
	press(KEY_F10)
	check(player.active,"disabled F10 ignored")
	game.prefs.values.developer = 1
	game.prefs.save()
	press(KEY_F10,true)
	check(player.active,"key repeat ignored")
	press(KEY_F10)
	check(not player.active and game.page.has_method("_number"),"F10 opens developer panel")
	if graphical:
		check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE,"cursor released")
	for button: Button in game.page.find_children("*","Button",true,false):
		if button.text == "Выдать пистолет":
			button.pressed.emit()
	check(not player.weapon and player.arms.has(1) and not player.arms[1].visible,"F10 grants holstered pistol")
	for button: Button in game.page.find_children("*","Button",true,false):
		if button.text=="Выдать 60 патронов":
			button.pressed.emit()
	player.select_slot(1)
	check(player.weapon.reserve==108 and player.weapon.ammo==12,"F10 adds reserve only")
	press(KEY_F10)
	check(player.active,"F10 closes developer panel")
	if graphical:
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED,"cursor recaptured")
	if graphical:
		Input.action_press("fire")
		await physics_frame
		await physics_frame
		Input.action_release("fire")
		check(player.weapon.ammo==11,"city controller delegates fire")
	game.start(false)
	check(not player.weapon,"new game clears equipment")
	press(KEY_E)
	check(player.active,"cannot trade away from counter")
	for z: float in [42.5,57.5]:
		player.position = Vector3(10,0.03,z)
		check(not player.test_move(player.global_transform,Vector3.RIGHT*7),"walk through door %s" % z)
		player.position.x = 17
		check(player.test_move(player.global_transform,Vector3.RIGHT*2),"counter collision %s" % z)
		press(KEY_E)
		check(game.page.has_method("_trade"),"E opens shop %s" % z)
		if z == 42.5:
			game.page._trade("tea",true)
			check(wallet.balance==1010 and bag.counts[0]==2 and shops.stock.tea==2,"buy into stack")
			game.page._trade("apple",false)
			check(wallet.balance==1020 and bag.counts[3]==1 and shops.stock.apple==9,"sell item")
			var original: Array = bag.snapshot()
			bag.slots.fill("book")
			bag.counts.fill(1)
			game.page._trade("key",true)
			check(wallet.balance==1020 and shops.stock.key==2,"reject full inventory")
			game.page._trade("apple",false)
			check(wallet.balance==1020 and shops.stock.apple==9,"cannot sell unowned item")
			bag.restore([])
			game.page._trade("book",true)
			check(bag.slots[0]=="book" and wallet.balance==960,"buy into empty slot")
			bag.restore(original)
		else:
			game.page._buy_pistol()
			check(not player.weapon and player.arms.has(1) and wallet.balance==10 and shops.stock.pistol==0,"armory purchase")
			game.page._buy_pistol()
			check(wallet.balance==10,"no duplicate charge")
			game.page._buy_reserve()
			check(wallet.balance==10 and player.arms[1].reserve==48,"reject unfunded ammo purchase")
			wallet.credit(60)
			game.page._buy_reserve()
			check(wallet.balance==10 and player.arms[1].reserve==60,"restock reserve")
		press(KEY_E)
		check(player.active,"E closes shop")
	shops.trade("book",true,bag,wallet)
	check(wallet.balance==10 and shops.stock.book==3,"insufficient funds")
	player.select_slot(1)
	player.weapon.ammo = 7
	player.weapon.reserve = 19
	player.health.health = 68.0
	check(game.save(),"patch save")
	game.start(false)
	game.start(true)
	check(not player.weapon,"load holstered")
	player.select_slot(1)
	check(player.weapon and player.weapon.ammo==7 and shops.stock.pistol==0,"restore equipment")
	check(player.weapon.reserve==19 and player.health.health==68,"restore health and reserve")
	check(wallet.balance==10 and bag.counts[0]==2 and shops.stock.tea==2 and shops.stock.apple==9,"restore trade")
	var legacy := ConfigFile.new()
	legacy.load("user://district.cfg")
	legacy.erase_section_key("world","stock")
	legacy.erase_section_key("world","ammo")
	legacy.erase_section_key("world","reserve")
	legacy.erase_section_key("world","hp")
	legacy.save("user://district.cfg")
	game.start(true)
	check(not player.weapon and player.health.health==100 and shops.stock.tea==3 and wallet.balance==10,"legacy save")
	await process_frame
	print("PATCH PASSED" if failures==0 else "PATCH FAILED")
	quit(1 if failures else 0)
