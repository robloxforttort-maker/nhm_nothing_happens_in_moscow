class_name Citizen
extends RefCounted

const DEFAULT := {"first":"Алексей","last":"Орлов","born":"16.02.1968","address":"Москва, ул. Снежная, д. 5, кв. 17","serial":"НМ • 95 417206","forged":false}
var passport := DEFAULT.duplicate()
var document := Item.new()

func restore(data: Dictionary) -> void:
	passport = DEFAULT.duplicate()
	passport.merge(data.get("passport",{}),true)
	messages = data.get("mail",[]).duplicate()
	unread = data.get("unread",0)
	record = data.get("record",{}).duplicate(true)
	if messages.is_empty(): notice("ОВД • Паспорт зарегистрирован. Предъявляйте документ по запросу сотрудников милиции.")
	document.title = "Паспорт СССР"
	document.description = passport.serial

func snapshot() -> Dictionary:
	return {"passport":passport,"mail":messages,"unread":unread,"record":record}

func identity() -> String:
	return "%s %s\nДата рождения    %s\nПрописка    %s\nСерия и номер    %s" % [passport.last,passport.first,passport.born,passport.address,passport.serial]

var messages: Array = []
var unread := 0
var record: Dictionary = {}

func notice(text: String) -> void:
	messages.push_front(text)
	messages.resize(mini(messages.size(),50))
	unread = mini(unread+1,50)

func badge() -> String:
	return "ГосПортал  [G]" + ("  •  %d"%unread if unread else "")
