class_name SaveGame
extends RefCounted

const PATH := "user://district.cfg"

static func write(player: Walker, clock: WorldClock, weather: WeatherManager, bag: Inventory, wallet: Wallet, shops: Shops, residents: Dictionary = {}, snow_depth := 0.065, vehicle: Dictionary = {}, citizen: Dictionary = {}, traffic: Array = []) -> Error:
	var data := ConfigFile.new()
	data.set_value("world","traffic",traffic)
	data.set_value("world","citizen",citizen)
	data.set_value("world","vehicle",vehicle)
	data.set_value("world","snow",snow_depth)
	data.set_value("world","residents",residents)
	data.set_value("world","position",player.position)
	data.set_value("world","rotation",Vector2(player.rotation.y,player.camera.rotation.x))
	data.set_value("world","hour",clock.hour)
	data.set_value("world","weather",weather.mode)
	data.set_value("world","hours_left",weather.hours_left)
	data.set_value("world","items",bag.snapshot())
	data.set_value("world","rubles",wallet.balance)
	data.set_value("world","stock",shops.stock)
	data.set_value("world","ammo",player.arms[1].ammo if player.arms.has(1) else -1)
	data.set_value("world","reserve",player.arms[1].reserve if player.arms.has(1) else 0)
	data.set_value("world","rifle",player.arms[2].ammo if player.arms.has(2) else -1)
	data.set_value("world","rifle_reserve",player.arms[2].reserve if player.arms.has(2) else 0)
	data.set_value("world","hp",player.health.health)
	var result := data.save(PATH + ".tmp")
	if result != OK:
		return result
	return DirAccess.rename_absolute(PATH + ".tmp", PATH)

static func read() -> Dictionary:
	var data := ConfigFile.new()
	if data.load(PATH) != OK:
		return {}
	var result := {"hours_left":clampf(data.get_value("world","hours_left",2.0),0.01,2.0)}
	var traffic: Variant = data.get_value("world","traffic",[])
	result["traffic"] = traffic if traffic is Array else []
	var citizen: Variant = data.get_value("world","citizen",{})
	result["citizen"] = citizen if citizen is Dictionary else {}
	var vehicle: Variant = data.get_value("world","vehicle",{})
	result["vehicle"] = vehicle if vehicle is Dictionary else {}
	var residents: Variant = data.get_value("world","residents",{})
	result["residents"] = residents if residents is Dictionary else {}
	result["snow"] = clampf(data.get_value("world","snow",0.065),0,SnowManager.MAX_DEPTH)
	result["hp"] = clampf(data.get_value("world","hp",100.0),0.01,100.0)
	result["reserve"] = maxi(0,data.get_value("world","reserve",48))
	result["stock"] = data.get_value("world","stock",{})
	result["rifle"] = clampi(data.get_value("world","rifle",-1),-1,30)
	result["rifle_reserve"] = maxi(0,data.get_value("world","rifle_reserve",0))
	result["ammo"] = data.get_value("world","ammo",-1)
	if not result.stock is Dictionary or not result.ammo is int:
		return {}
	for field: String in ["position","rotation","hour","weather","items","rubles"]:
		if not data.has_section_key("world",field):
			return {}
		result[field] = data.get_value("world",field)
	if not (result.position is Vector3 and result.rotation is Vector2 and result.items is Array
			and result.hour is float and result.weather is int and result.rubles is int):
		return {}
	if result.weather < 0 or result.weather >= WeatherManager.NAMES.size() or not result.position.is_finite():
		return {}
	return result
