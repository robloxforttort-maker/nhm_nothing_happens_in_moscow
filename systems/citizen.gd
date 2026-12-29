class_name Citizen
extends RefCounted

const DEFAULT := {"first":"Алексей","last":"Орлов","born":"16.02.1968","address":"Москва, ул. Снежная, д. 5, кв. 17","serial":"НМ • 95 417206","forged":false}
var passport := DEFAULT.duplicate()
var document := Item.new()

func restore(data: Dictionary) -> void:
	passport = DEFAULT.duplicate()
	passport.merge(data.get("passport",{}),true)
	document.title = "Паспорт СССР"
	document.description = passport.serial

func snapshot() -> Dictionary:
	return {"passport":passport}

func identity() -> String:
	return "%s %s\nДата рождения    %s\nПрописка    %s\nСерия и номер    %s" % [passport.last,passport.first,passport.born,passport.address,passport.serial]
