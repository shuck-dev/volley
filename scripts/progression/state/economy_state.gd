## The saved soul figures.

class_name EconomyState
extends SaveSlice

var soul_balance := 0
var total_soul_earned := 0


## Only earning path, incrementing [member total_soul_earned] so the shop unlock check holds.
func earn(points: int) -> void:
	soul_balance += points
	total_soul_earned += points


## Returns spent soul to the balance, leaving total soul earned as it was.
func refund(points: int) -> void:
	soul_balance += points


## Subtracts soul (clamped to zero).
func spend(points: int) -> void:
	soul_balance = maxi(0, soul_balance - points)


## Zeroes the soul balance along with the lifetime total.
func clear() -> void:
	soul_balance = 0
	total_soul_earned = 0


## Writes the soul figures as plain integers.
func to_save_dict() -> Dictionary:
	return {
		"soul_balance": soul_balance,
		"total_soul_earned": total_soul_earned,
	}


## Restores the soul figures, reading an absent key as zero.
func apply_save_dict(data: Dictionary) -> void:
	soul_balance = read_int(data, "soul_balance")
	total_soul_earned = read_int(data, "total_soul_earned")
