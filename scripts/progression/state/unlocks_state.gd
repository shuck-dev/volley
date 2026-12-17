class_name UnlocksState
extends SaveSlice

var shop_unlocked := false


## Locks the shop again.
func clear() -> void:
	shop_unlocked = false


## Writes the shop under a new key, so saves from when it opened on its own start locked again.
func to_save_dict() -> Dictionary:
	return {
		"shop_bought": shop_unlocked,
	}


## Restores whether the shop is bought, false when absent.
func apply_save_dict(data: Dictionary) -> void:
	shop_unlocked = read_bool(data, "shop_bought")
