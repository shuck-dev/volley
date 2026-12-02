extends Node

signal soul_balance_changed(balance: int)


func get_soul_balance() -> int:
	return SaveManager.economy.soul_balance


func get_total_soul_earned() -> int:
	return SaveManager.economy.total_soul_earned


func add_soul(points: int) -> void:
	SaveManager.economy.earn(points)

	soul_balance_changed.emit(get_soul_balance())


func refund_soul(points: int) -> void:
	SaveManager.economy.refund(points)

	soul_balance_changed.emit(get_soul_balance())


func subtract_soul(points: int) -> void:
	SaveManager.economy.spend(points)

	soul_balance_changed.emit(get_soul_balance())
