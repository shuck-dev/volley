## The saved upgrade levels and reveals.

class_name UpgradesState
extends SaveSlice

var levels: Dictionary[StringName, int] = {}

## The hidden upgrades play has revealed on the board.
var revealed: Array[StringName] = []


## Drops every owned level and revealed upgrade.
func clear() -> void:
	levels = {}
	revealed = []


## Writes each upgrade's level and the hidden upgrades revealed so far.
func to_save_dict() -> Dictionary:
	return {
		"levels": levels,
		"revealed": revealed,
	}


## Restores the upgrades from the data, leaving none owned when the levels entry is malformed.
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
