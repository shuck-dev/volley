extends Node

## Earns, reserves and spends the player's soul.

signal soul_balance_changed(balance: int)

## Emitted when soul is newly earned.
signal soul_earned(points: int)


## Returns the soul the player can spend now.
func get_soul_balance() -> int:
	return SaveManager.economy.available_soul()


## Returns all the soul ever earned, which spending never lowers.
func get_total_soul_earned() -> int:
	return SaveManager.economy.total_soul_earned


## Credits soul to both the balance and the lifetime total and announces the new balance.
func add_soul(points: int) -> void:
	SaveManager.economy.earn(points)

	soul_earned.emit(points)
	soul_balance_changed.emit(get_soul_balance())


## Sets soul aside for a purchase and announces the new balance, returning how much was set aside.
func reserve_soul(points: int) -> int:
	var reserved: int = SaveManager.economy.reserve(points)

	soul_balance_changed.emit(get_soul_balance())

	return reserved


## Gives reserved soul back to the balance and announces the new balance.
func release_soul(points: int) -> void:
	SaveManager.economy.release(points)

	soul_balance_changed.emit(get_soul_balance())


## Spends soul that was reserved, which leaves the balance as it is.
func spend_reserved_soul(points: int) -> void:
	SaveManager.economy.spend_reserved(points)


## Spends soul from the balance, never below zero, and announces the new balance.
func subtract_soul(points: int) -> void:
	SaveManager.economy.spend(points)

	soul_balance_changed.emit(get_soul_balance())
