class_name Inventory
extends RefCounted

signal changed

const SIZE := 15
const CATALOG: Dictionary[String, Item] = {
	"tea": preload("res://items/tea.tres"),
	"book": preload("res://items/book.tres"),
	"key": preload("res://items/key.tres"),
	"apple": preload("res://items/apple.tres")
}

var slots: Array[String] = []
var counts: Array[int] = []

func _init() -> void:
	slots.resize(SIZE)
	counts.resize(SIZE)

func move(source: int, target: int) -> void:
	if source == target or source < 0 or target < 0 or source >= SIZE or target >= SIZE or slots[source].is_empty():
		return
	if slots[source] == slots[target]:
		counts[target] += counts[source]
		slots[source] = ""
		counts[source] = 0
	else:
		var id := slots[target]
		var quantity := counts[target]
		slots[target] = slots[source]
		counts[target] = counts[source]
		slots[source] = id
		counts[source] = quantity
	changed.emit()

func snapshot() -> Array:
	var data := []
	for i: int in SIZE:
		data.append([slots[i], counts[i]])
	return data

func restore(data: Array) -> void:
	slots.fill("")
	counts.fill(0)
	for i: int in mini(SIZE, data.size()):
		var pair: Variant = data[i]
		if pair is Array and pair.size() == 2 and CATALOG.has(pair[0]) and int(pair[1]) > 0:
			slots[i] = pair[0]
			counts[i] = int(pair[1])
	changed.emit()
