extends Node

## Earns, spends and refunds the player's soul.

signal soul_balance_changed(balance: int)

## Emitted when soul is newly earned.
signal soul_earned(points: int)


## Returns the soul the player can spend now.
func get_soul_balance() -> int:
	return SaveManager.economy.soul_balance


## Returns all the soul ever earned, which spending never lowers.
func get_total_soul_earned() -> int:
	return SaveManager.economy.total_soul_earned


## Credits soul to both the balance and the lifetime total and announces the new balance.
func add_soul(points: int) -> void:
	SaveManager.economy.earn(points)

	soul_earned.emit(points)
	soul_balance_changed.emit(get_soul_balance())


## Returns spent soul to the balance without counting it as newly earned.
func refund_soul(points: int) -> void:
	SaveManager.economy.refund(points)

	soul_balance_changed.emit(get_soul_balance())


## Spends soul from the balance, never below zero, and announces the new balance.
func subtract_soul(points: int) -> void:
	SaveManager.economy.spend(points)

	soul_balance_changed.emit(get_soul_balance())
