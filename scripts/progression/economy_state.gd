class_name EconomyState
extends RefCounted

var soul_balance := 0
var total_soul_earned := 0


## Only earning path, incrementing total_soul_earned so the shop unlock check stays correct.
func earn(points: int) -> void:
	soul_balance += points
	total_soul_earned += points


## Returns spent soul without crediting total soul earned, so a refund doesn't affect progression.
func refund(points: int) -> void:
	soul_balance += points


## Subtracts soul (clamped to zero).
func spend(points: int) -> void:
	soul_balance = maxi(0, soul_balance - points)


func clear() -> void:
	soul_balance = 0
	total_soul_earned = 0


func to_save_dict() -> Dictionary:
	return {
		"soul_balance": soul_balance,
		"total_soul_earned": total_soul_earned,
	}


func apply_save_dict(data: Dictionary) -> void:
	soul_balance = int(data.get("soul_balance", 0))
	total_soul_earned = int(data.get("total_soul_earned", 0))
