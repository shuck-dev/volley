class_name UpgradeDefinition
extends Resource

@export var key: StringName
@export var display_name: String
@export_multiline var description: String
@export_file("*.png") var icon_path: String

## Soul price of each level in order; the number of entries is the upgrade's max level.
@export var level_costs: Array[int] = []

## The stat added at each level, one entry per level, matching level_costs.
@export var level_values: Array[float] = []

## Must be owned at level one or more before this upgrade can be bought; empty for the root.
@export var required_upgrade: StringName

## Shown in the graph but never buyable, for upgrades whose effect is not built yet.
@export var placeholder: bool


func get_max_level() -> int:
	return level_costs.size()
