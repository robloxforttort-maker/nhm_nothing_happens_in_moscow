class_name Home
extends Control

func build(game: Node) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.offsets = PackedFloat32Array([0,0.25,0.72,1])
	gradient.gradient.colors = PackedColorArray([Color("0b1012ff"),Color("101518ed"),Color("0e12152d"),Color("11131515")])
	shade.texture = gradient
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var list := Widgets.column(self,10)
	list.position = Vector2(82,84)
	list.custom_minimum_size.x = 340
	var tag := Widgets.row(list)
	for i: int in 3:
		var bar := ColorRect.new()
		bar.color = Widgets.ORANGE
		bar.custom_minimum_size = Vector2(6,14+i*6)
		bar.size_flags_vertical = SIZE_SHRINK_END
		tag.add_child(bar)
	tag.add_theme_constant_override("separation",4)
	Widgets.label(tag,"   МОСКВА     /     ДЕКАБРЬ 1995",15,Widgets.MUTED)
	var mark := Widgets.label(list,"NHM",116)
	var bold := FontVariation.new()
	bold.base_font = ThemeDB.fallback_font
	bold.variation_embolden = 0.5
	mark.add_theme_font_override("font",bold)
	var rule := ColorRect.new()
	rule.color = Widgets.ORANGE
	rule.custom_minimum_size = Vector2(72,2)
	rule.size_flags_horizontal = SIZE_SHRINK_BEGIN
	list.add_child(rule)
	var sub := Widgets.label(list,"В Москве ничего не происходит",20)
	sub.custom_minimum_size.y = 50
	var start := Widgets.button(list,"Новая игра",game.start.bind(false),true)
	var resume := Widgets.button(list,"Продолжить",game.start.bind(true))
	resume.disabled = SaveGame.read().is_empty()
	var settings := Widgets.button(list,"Настройки",game.settings)
	var leave := Widgets.button(list,"Выход",game.exit_game)
	for b: Button in [start,resume,settings,leave]:
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 53
		b.text = "   " + b.text
	var foot := Widgets.label(self,"СНЕЖНЫЙ РАЙОН        /        V1.3.2",14,Widgets.MUTED)
	foot.position = Vector2(82,647)
