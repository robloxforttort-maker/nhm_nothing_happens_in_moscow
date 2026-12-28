class_name Widgets
extends RefCounted

const ORANGE := Color("ff743e")
const MUTED := Color("b2c3d3")
const INK := Color("0e1b2a")
const TILE := Color("243548")

static func style(color: Color, padding := 12) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(6)
	box.set_content_margin_all(padding)
	return box

static func label(parent: Node, caption: String, size := 18, color := Color.WHITE) -> Label:
	var text := Label.new()
	text.text = caption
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
	b.add_theme_stylebox_override("hover",style(Color("ff9365") if primary else Color("415973"),10))
	b.add_theme_stylebox_override("pressed",style(Color("db5727"),10))
	b.add_theme_stylebox_override("disabled",style(Color("1a2938c9"),10))
	if primary:
		b.add_theme_color_override("font_color",INK)
		b.add_theme_color_override("font_hover_color",INK)
	b.pressed.connect(callback)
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
	shade.color = Color("04112099")
	parent.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	center.add_child(card)
	card.custom_minimum_size.x = width
	card.add_theme_stylebox_override("panel",style(INK,28))
	var list := column(card,16)
	var top := row(list)
	label(top,title,28).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button(top,"  ×  ",close)
	return list
