class_name Settings
extends Control

const TITLES := ["Вперёд","Назад","Влево","Вправо","Бег","Прыжок","Приседание","Инвентарь"]
var prefs := Preferences.new()
var fields: Dictionary[String,OptionButton] = {}
var waiting := -1
var bindings: Array[Button] = []
var hint: Label

func build(close: Callable, apply: Callable) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var card := Widgets.panel(self,"Настройки",950,close)
	var line := Widgets.row(card)
	line.add_theme_constant_override("separation",48)
	var video := Widgets.column(line,5)
	video.custom_minimum_size.x = 402
	var keys := Widgets.column(line,5)
	keys.size_flags_horizontal = SIZE_EXPAND_FILL
	Widgets.label(video,"ЭКРАН И ЗВУК",15,Widgets.ORANGE)
	Widgets.label(keys,"УПРАВЛЕНИЕ",15,Widgets.ORANGE)
	var resolutions := []
	for size_px: Vector2i in Preferences.RESOLUTIONS:
		resolutions.append("%d × %d" % [size_px.x,size_px.y])
	fields["preset"] = Widgets.choice(video,"Графика",Preferences.PRESETS,prefs.values.preset,func(index: int) -> void:
		prefs.preset(index)
		for name: String in ["shadows","distance","effects","cover","trails","materials","architecture","trees"]:
			fields[name].select(prefs.values[name])
	)
	_option(video,"resolution","Разрешение",resolutions)
	_option(video,"fullscreen","Режим",["В окне","Полный экран"])
	_option(video,"vsync","VSync",["Выкл.","Вкл."])
	_option(video,"cap","Лимит FPS",["Без лимита","30","60","90","120","144"])
	_option(video,"shadows","Тени",["Выкл.","Средние","Высокие"])
	_option(video,"distance","Дальность",["95 м","165 м","265 м"])
	_option(video,"effects","Плотность снегопада",["Низкие","Средние","Высокие"])
	_slider(video,"volume","Громкость",0)
	_option(video,"developer","Режим разработчика",["Выкл.","Вкл."])
	for i: int in TITLES.size():
		var b := Widgets.button(Widgets.row(keys,TITLES[i]),OS.get_keycode_string(prefs.keys[i]),_capture.bind(i))
		b.custom_minimum_size = Vector2(165,36)
		b.add_theme_font_size_override("font_size",15)
		for state: String in ["normal","hover","pressed"]:
			b.get_theme_stylebox(state).set_content_margin_all(5)
		bindings.append(b)
	_option(keys,"density","Людей при старте",["Мало","Обычно","Много"])
	_slider(keys,"sensitivity","Мышь",1)
	var details := Widgets.row(card)
	for pair: Array in [["architecture","Дома"],["trees","Деревья"],["materials","Материалы"],["cover","Покров"],["trails","Следы"]]:
		var col := Widgets.column(details,4)
		col.size_flags_horizontal = SIZE_EXPAND_FILL
		Widgets.label(col,pair[1],15,Widgets.MUTED)
		_option(col,pair[0],"",["Низко","Средне","Высоко"])
		fields[pair[0]].custom_minimum_size.x = 154
	hint = Widgets.label(card,"Выберите кнопку и нажмите новую клавишу. Esc отменяет ввод.",15,Widgets.MUTED)
	Widgets.button(card,"Применить",func() -> void:
		if waiting >= 0:
			return
		if prefs.save() != OK:
			hint.text = "Не удалось записать настройки"
			return
		apply.call(prefs)
		close.call()
	,true)

func _option(parent: Node, key: String, title: String, choices: Array) -> void:
	fields[key] = Widgets.choice(parent,title,choices,prefs.values[key],func(index: int) -> void:
		prefs.values[key] = index
		if key in ["shadows","distance","effects","cover","trails","materials","architecture","trees"]:
			prefs.values.preset = 4
			fields["preset"].select(4)
	)

func _slider(parent: Node, key: String, title: String, minimum: int) -> void:
	var line := Widgets.row(parent,title)
	var slider := HSlider.new()
	slider.custom_minimum_size = Vector2(140,34)
	slider.min_value = minimum
	slider.value = prefs.values[key]
	line.add_child(slider)
	var number := Widgets.label(line,str(int(slider.value)),16)
	number.custom_minimum_size.x = 36
	slider.value_changed.connect(func(value: float) -> void:
		prefs.values[key] = int(value)
		number.text = str(int(value))
	)

func _capture(index: int) -> void:
	if waiting >= 0:
		bindings[waiting].text = OS.get_keycode_string(prefs.keys[waiting])
	waiting = index
	bindings[index].text = "Нажмите…"

func _input(event: InputEvent) -> void:
	if waiting < 0 or not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	var code: Key = event.physical_keycode
	if code != KEY_ESCAPE:
		if code in [KEY_F10,KEY_E,KEY_R,KEY_C,KEY_Q,KEY_P,KEY_G,KEY_H,KEY_NONE] or (code in prefs.keys and code != prefs.keys[waiting]):
			hint.text = "Эта клавиша занята. Выберите другую."
			return
		prefs.keys[waiting] = code
	bindings[waiting].text = OS.get_keycode_string(prefs.keys[waiting])
	waiting = -1
	hint.text = "Изменения вступят в силу после применения."
