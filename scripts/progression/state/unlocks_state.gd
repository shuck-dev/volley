class_name UnlocksState
extends SaveSlice

var shop_unlocked := false


func clear() -> void:
	shop_unlocked = false


# A new key, so saves from when the shop opened on its own start with it locked again.
func to_save_dict() -> Dictionary:
	return {
		"shop_bought": shop_unlocked,
	}


func apply_save_dict(data: Dictionary) -> void:
	shop_unlocked = read_bool(data, "shop_bought")
