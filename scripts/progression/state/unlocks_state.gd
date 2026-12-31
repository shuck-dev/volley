## The saved unlocks, such as the shop.

class_name UnlocksState
extends SaveSlice

var shop_unlocked := false


## Locks the shop again.
func clear() -> void:
	shop_unlocked = false


## Writes whether the shop is bought.
func to_save_dict() -> Dictionary:
	return {
		# Saves from when the shop opened on its own lack this key, so they start locked again.
		"shop_bought": shop_unlocked,
	}


## Restores whether the shop is bought, false when absent.
func apply_save_dict(data: Dictionary) -> void:
	shop_unlocked = read_bool(data, "shop_bought")
