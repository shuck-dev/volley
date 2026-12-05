class_name UpgradeDefinition
extends Resource

@export var key: StringName
@export var display_name: String

## Card text, with {per_level} and {top} filled from percentages of stat_base_value.
@export_multiline var description: String

## The stat the level values act on, where zero leaves the text as written.
@export var stat_base_value := 0.0

@export_file("*.png") var icon_path: String

@export var levels: Array[UpgradeLevel] = []

## Must be owned at level one or more before this upgrade can be bought. Empty for the root.
@export var required_upgrade: StringName

## Shown in the graph but never buyable, for upgrades whose effect is not built yet.
@export var placeholder: bool


func get_max_level() -> int:
	return levels.size()


## The card text with its percentages filled in from the levels and stat_base_value.
func format_description() -> String:
	if description.is_empty() or stat_base_value <= 0.0 or levels.is_empty():
		return description

	var per_level := roundi(levels[0].value / stat_base_value * 100.0)
	var top := roundi(levels[-1].value / stat_base_value * 100.0)

	return description.format({"per_level": per_level, "top": top})
