class_name UpgradesState
extends SaveSlice

var levels: Dictionary[StringName, int] = {}

## The hidden upgrades play has revealed on the board.
var revealed: Array[StringName] = []


func clear() -> void:
	levels = {}
	revealed = []


func to_save_dict() -> Dictionary:
	return {
		"levels": levels,
		"revealed": revealed,
	}


func apply_save_dict(data: Dictionary) -> void:
	levels = {}
	revealed = []

	for key: Variant in read_array(data, "revealed"):
		revealed.append(StringName(str(key)))

	var saved_levels: Variant = data.get("levels", {})

	if not saved_levels is Dictionary:
		return

	var saved: Dictionary = saved_levels

	levels.assign(saved)
