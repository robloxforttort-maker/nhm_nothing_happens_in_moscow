class_name Shops
extends RefCounted

enum Store { NONE, SECOND_HAND, ARMORY }
const PRICES := {"tea":240, "book":60, "key":40, "apple":20}
const PISTOL_PRICE := 950
const DEFAULT_STOCK := {"tea":3, "book":4, "key":2, "apple":8, "pistol":1}
const TITLES := ["", "Комиссионный • Находка", "Оружейный • Беркут"]
const CENTERS := [0.0, 42.5, 57.5]

var stock := DEFAULT_STOCK.duplicate()

func restore(data: Dictionary) -> void:
	for id: String in DEFAULT_STOCK:
		stock[id] = maxi(0, int(data.get(id, DEFAULT_STOCK[id])))

static func nearby(pos: Vector3) -> Store:
	if pos.x >= 16.0 and pos.x < 19.0 and pos.y < 2.5:
		for store: Store in [Store.SECOND_HAND, Store.ARMORY]:
			if absf(pos.z - CENTERS[store]) < 2.3:
				return store
	return Store.NONE

func trade(id: String, buy: bool, bag: Inventory, wallet: Wallet) -> String:
	if not PRICES.has(id):
		return "Этот предмет не принимается"
	var slot := bag.slots.find(id)
	var price: int = PRICES[id]
	if buy:
		if stock[id] == 0:
			return "Товар закончился"
		if slot < 0:
			slot = bag.slots.find("")
		if slot < 0:
			return "Нет свободных ячеек"
		if not wallet.spend(price):
			return "Недостаточно денег"
		bag.slots[slot] = id
		bag.counts[slot] += 1
		stock[id] -= 1
	else:
		if slot < 0:
			return "Нет такого предмета"
		if not wallet.credit(price / 2):
			return "Не удалось зачислить деньги"
		bag.counts[slot] -= 1
		if bag.counts[slot] == 0:
			bag.slots[slot] = ""
		stock[id] += 1
	bag.changed.emit()
	return ("Куплено • " if buy else "Продано • ") + Inventory.CATALOG[id].title

func purchase_pistol(player: Walker, wallet: Wallet) -> String:
	if player.arms.has(1):
		return "Пистолет уже есть"
	if stock.pistol == 0:
		return "Товар закончился"
	if not wallet.spend(PISTOL_PRICE):
		return "Недостаточно денег"
	stock.pistol -= 1
	player.grant(1)
	return "Пистолет получен • удерживайте колесо мыши"

static func open_at(hour: float) -> bool:
	return hour>=9 and hour<19
