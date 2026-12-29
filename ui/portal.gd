class_name GosPortal
extends Control

const NEWS := """МОСКОВСКИЕ ВЕСТИ      •      22 декабря 1995 года

ВОЙНА В ЧЕЧНЕ
Боевые действия продолжаются с 11 декабря 1994 года. После штурма Грозного конфликт распространился на другие районы. В июне в Будённовске произошёл захват заложников. В декабре сообщалось о боях за Гудермес.

ВЫБОРЫ В ГОСУДАРСТВЕННУЮ ДУМУ
17 декабря состоялись выборы депутатов Государственной думы. Продолжается обсуждение итогов голосования.

ЭКОНОМИКА
На фоне инфляции москвичи следят за ростом цен. В этом году введён валютный коридор, ограничивающий колебания курса рубля. В обращении появились новые банкноты."""
var body := RichTextLabel.new()
var game: Node
var mail: Button

func build(owner_game: Node) -> void:
	game = owner_game
	var background := ColorRect.new()
	background.color = Color("006665e9")
	add_child(background)
	background.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var box := PanelContainer.new()
	var style := Widgets.style(Color("c4c4bc"),7)
	style.set_corner_radius_all(0)
	box.add_theme_stylebox_override("panel",style)
	center.add_child(box)
	var font := preload("res://ui/fonts/OpenSans-CondBold.ttf").duplicate() as FontFile
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	box.theme = Theme.new()
	box.theme.default_font = font
	box.theme.default_font_size = 19
	var list := Widgets.column(box,7)
	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel",Widgets.style(Color("00067a"),4))
	list.add_child(banner)
	var title := Widgets.row(banner)
	Widgets.label(title,"  ▣   ГосПортал     •     Москва    /    Узел  077",18).size_flags_horizontal = SIZE_EXPAND_FILL
	_button(title," × ",game.play)
	var tabs := Widgets.row(list)
	_button(tabs,"Личное дело",_file)
	mail = _button(tabs,"Сообщения   (%d)"%game.citizen.unread,_mail)
	_button(tabs,"Новости",func() -> void: _text(NEWS,true))
	_button(tabs,"Паспорт",game.passport)
	list.add_child(body)
	body.custom_minimum_size = Vector2(738,388)
	body.add_theme_stylebox_override("normal",Widgets.style(Color("f8f5e8"),16))
	body.add_theme_color_override("default_color",Color("181718"))
	Widgets.label(list,"  Связь установлена     │     Снежный район     │     Выход  —  Esc",16,Color("252526"))
	_file()

func _button(bar: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	var style := Widgets.style(Color("c2c2bf"),7)
	style.set_corner_radius_all(0)
	style.shadow_size = 1
	style.shadow_offset = Vector2(1,1)
	style.border_color = Color.WHITE
	for state: String in ["normal","hover","pressed","focus"]:
		button.add_theme_stylebox_override(state,style)
		button.add_theme_color_override("font_"+state+"_color",Color("000673"))
	button.add_theme_color_override("font_color",Color.BLACK)
	button.pressed.connect(action)
	bar.add_child(button)
	return button

func _text(text: String, paper := false) -> void:
	body.add_theme_font_override("normal_font",preload("res://ui/fonts/ptserifcaption/PT_Serif-Caption-Web-Regular.ttf") if paper else get_child(1).get_child(0).theme.default_font)
	body.add_theme_font_size_override("normal_font_size",16 if paper else 20)
	body.text = text
	body.scroll_to_line(0)

func _file() -> void:
	var person: Citizen = game.citizen
	var list := PackedStringArray()
	for id: int in game.player.arms:
		var gun: Weapon = game.player.arms[id]
		list.append(("%s • %d / %d"%["автомат" if id==2 else "пистолет",gun.ammo,gun.reserve]))
	var equipment := "нет" if list.is_empty() else ", ".join(list)
	_text("ЛИЧНОЕ ДЕЛО\n\n%s\n\nСредства    %d ₽\nОружие    %s\n\n%s"%[person.identity(),game.wallet.balance,equipment,person.record.get("summary","Правонарушений не зарегистрировано")])
	if person.record.has("archive"): body.text += "\n\nАРХИВ\n"+str(person.record.archive)

func _mail() -> void:
	game.citizen.unread = 0
	mail.text = "Сообщения"
	_text("\n\n".join(game.citizen.messages))
