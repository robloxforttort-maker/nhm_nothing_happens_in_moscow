class_name Wallet
extends RefCounted

signal changed(rubles: int)

var balance: int = 0

func credit(amount: int) -> bool:
	if amount <= 0 or balance + amount < balance:
		return false
	balance += amount
	changed.emit(balance)
	return true

func spend(amount: int) -> bool:
	if amount <= 0 or amount > balance:
		return false
	balance -= amount
	changed.emit(balance)
	return true

func restore(amount: int) -> void:
	balance = maxi(0, amount)
	changed.emit(balance)
