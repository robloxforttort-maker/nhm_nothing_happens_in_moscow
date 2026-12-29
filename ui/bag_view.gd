class_name BagView
extends Control

var inventory: Inventory
var grid: GridContainer
var info: Label
var selected := -1

func build(bag: Inventory, close: Callable, passport: Callable, document: Item) -> void:
	inventory = bag
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var list := Widgets.panel(self,"Инвентарь",680,close)
	Widgets.button(list,document.title+"   •   "+document.description+"     [P]",passport)
	Widgets.label(list,"Выберите предмет, затем ячейку для переноса или объединения.",16,Widgets.MUTED)
	grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation",7)
	grid.add_theme_constant_override("v_separation",7)
	list.add_child(grid)
	for i: int in Inventory.SIZE:
		var cell := Widgets.button(grid,"",_click.bind(i))
		cell.custom_minimum_size = Vector2(120,96)
		cell.tooltip_text = "Ячейка %02d" % (i+1)
		cell.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		cell.mouse_entered.connect(_describe.bind(i))
	info = Widgets.label(list,"",17,Widgets.ORANGE)
	inventory.changed.connect(_refresh)
	_refresh()

func _describe(index: int) -> void:
	var id := inventory.slots[index]
	if id:
		var item := Inventory.CATALOG[id]
		info.text = item.title + "   /   " + item.description

func _click(index: int) -> void:
	if selected >= 0:
		var source := selected
		selected = -1
		inventory.move(source,index)
	elif inventory.slots[index]:
		selected = index
	_refresh()
	_describe(index)

func _refresh() -> void:
	info.text = ""
	for i: int in Inventory.SIZE:
		var cell := grid.get_child(i) as Button
		var id := inventory.slots[i]
		cell.icon = Inventory.CATALOG[id].icon if id else null
		cell.text = str(inventory.counts[i]) if id else ""
		cell.add_theme_stylebox_override("normal",Widgets.style(Widgets.ORANGE if selected == i else Widgets.TILE))
