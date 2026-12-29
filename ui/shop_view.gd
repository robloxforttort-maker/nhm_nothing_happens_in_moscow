class_name ShopView
extends Control

var shops: Shops
var wallet: Wallet
var bag: Inventory
var player: Walker
var message: Label
var balance: Label
var availability: Dictionary[String, Label] = {}

func build(game: Node, store: Shops.Store, close: Callable) -> void:
	shops = game.shops
	wallet = game.wallet
	bag = game.bag
	player = game.player
	var card := Widgets.panel(self,Shops.TITLES[store],760,close)
	var top := Widgets.row(card,"ЕЖЕДНЕВНО     09:00 — 19:00")
	balance = Widgets.label(top,"",20,Widgets.ORANGE)
	if store == Shops.Store.SECOND_HAND:
		for id: String in Shops.PRICES:
			var line := Widgets.row(card)
			var icon := TextureRect.new()
			icon.texture = Inventory.CATALOG[id].icon
			line.add_child(icon)
			Widgets.label(line,Inventory.CATALOG[id].title,17).custom_minimum_size.x = 100
			availability[id] = Widgets.label(line,"",15,Widgets.MUTED)
			availability[id].size_flags_horizontal = SIZE_EXPAND_FILL
			var price: int = Shops.PRICES[id]
			Widgets.button(line,"Купить %d ₽" % price,_trade.bind(id,true),true)
			Widgets.button(line,"Продать %d ₽" % (price / 2),_trade.bind(id,false))
	else:
		var line := Widgets.row(card,"Пистолет   /   отдельный слот")
		availability["pistol"] = Widgets.label(line,"",15,Widgets.MUTED)
		Widgets.button(line,"Купить %d ₽" % Shops.PISTOL_PRICE,_buy_pistol,true)
		var ammo := Widgets.row(card,"Запас   /   12 патронов")
		Widgets.button(ammo,"Купить 60 ₽",_buy_reserve)
	message = Widgets.label(card,"E или Esc   •   Закончить разговор",16)
	_refresh()

func _trade(id: String, buy: bool) -> void:
	message.text = shops.trade(id,buy,bag,wallet)
	_refresh()

func _buy_pistol() -> void:
	message.text = shops.purchase_pistol(player,wallet)
	_refresh()

func _buy_reserve() -> void:
	if not player.arms.has(1):
		message.text = "Сначала приобретите пистолет"
	elif not wallet.spend(60):
		message.text = "Недостаточно денег"
	else:
		player.arms[1].reserve += 12
		message.text = "В запасе %d патронов" % player.arms[1].reserve
	_refresh()

func _refresh() -> void:
	balance.text = "Баланс   %d ₽" % wallet.balance
	for id: String in availability:
		var owned := int(player.arms.has(1)) if id == "pistol" else 0
		for i: int in Inventory.SIZE:
			if bag.slots[i] == id:
				owned += bag.counts[i]
		availability[id].text = "Здесь %d   /   У вас %d" % [shops.stock[id],owned]
