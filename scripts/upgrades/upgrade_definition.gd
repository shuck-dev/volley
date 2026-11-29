class_name UpgradeDefinition
extends Resource

@export var key: StringName
@export var display_name: String
@export var icon: Texture2D

## Soul price of each level in order; the number of entries is the upgrade's max level.
@export var level_costs: Array[int] = []

## Added to the base stat for each level owned.
@export var value_per_level: float

## Must be owned at level one or more before this upgrade can be bought; empty for the root.
@export var required_upgrade: StringName


func get_max_level() -> int:
	return level_costs.size()
