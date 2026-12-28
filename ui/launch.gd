extends ColorRect
## Показываем заставку только во время создания района.
func _ready() -> void:
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var list := Widgets.column(center)
	Widgets.label(list,"NHM",96).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Widgets.label(list,"МОСКВА    /    ЗИМА 1995",18,Widgets.ORANGE)
	var level := "res://main.tscn"
	await get_tree().process_frame
	await get_tree().process_frame
	if get_tree().change_scene_to_file(level)!=OK:
		Widgets.label(list,"Не удалось загрузить район")
