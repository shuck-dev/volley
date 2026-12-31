## The saved soul figures.

class_name EconomyState
extends SaveSlice

var soul_balance := 0
var total_soul_earned := 0

## Soul set aside for a purchase under way, left out of the save so an unfinished one costs nothing.
var soul_reserved := 0


## Adds earned soul to the balance and to [member total_soul_earned].
func earn(points: int) -> void:
	soul_balance += points
	total_soul_earned += points


## The soul that is not reserved.
func available_soul() -> int:
	return soul_balance - soul_reserved


## Subtracts soul, never touching what is reserved.
func spend(points: int) -> void:
	soul_balance = maxi(soul_reserved, soul_balance - points)


## Sets available soul aside, returning how much there was to set aside.
func reserve(points: int) -> int:
	var reserved := mini(points, available_soul())
	soul_reserved += reserved

	return reserved


## Makes reserved soul available again.
func release(points: int) -> void:
	soul_reserved = maxi(0, soul_reserved - points)


## Subtracts soul that was reserved.
func spend_reserved(points: int) -> void:
	release(points)
	spend(points)


## Zeroes the soul balance along with the lifetime total.
func clear() -> void:
	soul_balance = 0
	soul_reserved = 0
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
	soul_reserved = 0
	total_soul_earned = read_int(data, "total_soul_earned")
