class_name UpgradesState
extends SaveSlice

var levels: Dictionary[StringName, int] = {}


func clear() -> void:
	levels = {}


func to_save_dict() -> Dictionary:
	return {
		"levels": levels,
	}


func apply_save_dict(data: Dictionary) -> void:
	levels = {}

	var saved_levels: Variant = data.get("levels", {})

	if not saved_levels is Dictionary:
		return

	var saved: Dictionary = saved_levels

	levels.assign(saved)
