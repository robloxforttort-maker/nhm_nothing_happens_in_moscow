class_name Widgets
extends RefCounted

const ORANGE := Color("d6a568")
const MUTED := Color("b9bfbd")
const INK := Color("101619f5")
const TILE := Color("2a3336eb")

static func style(color: Color, padding := 12) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(3)
	box.set_border_width_all(1)
	box.border_color = Color("c1cbc91b")
	box.set_content_margin_all(padding)
	return box

static func label(parent: Node, caption: String, size := 18, color := Color.WHITE) -> Label:
	var text := Label.new()
	text.text = caption
	if size>=20:
		text.add_theme_font_override("font",preload("res://ui/fonts/OpenSans-CondBold.ttf"))
	text.add_theme_font_size_override("font_size",size)
	text.add_theme_color_override("font_color",color)
	parent.add_child(text)
	return text

static func column(parent: Node, gap := 12) -> VBoxContainer:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",gap)
	parent.add_child(list)
	return list

static func row(parent: Node, title := "") -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation",14)
	parent.add_child(line)
	if title:
		label(line,title,16,MUTED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return line

static func button(parent: Node, title: String, callback: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = title
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size",18)
	b.add_theme_stylebox_override("normal",style(ORANGE if primary else TILE,10))
	b.add_theme_stylebox_override("hover",style(Color("eac495") if primary else Color("424e50"),10))
	b.add_theme_stylebox_override("pressed",style(Color("ac7746"),10))
	b.add_theme_stylebox_override("disabled",style(Color("22282ac9"),10))
	var images := {"Новая игра":"play","Настройки":"settings","Продолжить":"resume","Вернуться":"play","Выход":"exit","Выход из игры":"exit","  ×  ":"close"}
	if images.has(title):
		b.icon = load("res://ui/icons/%s.svg" % images[title])
		if title.strip_edges()=="×":
			b.text = ""
			b.tooltip_text = "Закрыть"
	if primary:
		b.add_theme_color_override("icon_normal_color",INK)
		b.add_theme_color_override("icon_hover_color",INK)
		b.add_theme_color_override("font_color",INK)
		b.add_theme_color_override("font_hover_color",INK)
	b.pressed.connect(callback)
	b.mouse_entered.connect(func() -> void: b.create_tween().tween_property(b,"modulate",Color("fff2dd"),0.12))
	b.mouse_exited.connect(func() -> void: b.create_tween().tween_property(b,"modulate",Color.WHITE,0.12))
	parent.add_child(b)
	return b

static func choice(parent: Node, title: String, options: Array, value: int, callback: Callable) -> OptionButton:
	var field := OptionButton.new()
	for option: String in options:
		field.add_item(option)
	field.select(value)
	field.custom_minimum_size = Vector2(190,32)
	field.item_selected.connect(callback)
	row(parent,title).add_child(field)
	return field

static func panel(parent: Control, title: String, width: float, close: Callable) -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color("070c0fa8")
	parent.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	center.add_child(card)
	card.custom_minimum_size.x = width
	card.add_theme_stylebox_override("panel",style(INK,22))
	var list := column(card,11)
	var top := row(list)
	var icon := TextureRect.new()
	var key := "tools" if title=="Диагностика района" else ("settings" if title=="Настройки" else ("resume" if title=="Пауза" else "bag"))
	icon.texture = load("res://ui/icons/%s.svg" % key)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.modulate = ORANGE
	top.add_child(icon)
	label(top,title,28).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button(top,"  ×  ",close)
	return list
