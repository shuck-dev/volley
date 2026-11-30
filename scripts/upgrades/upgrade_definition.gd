class_name UpgradeDefinition
extends Resource

@export var key: StringName
@export var display_name: String
@export_multiline var description: String
@export_file("*.png") var icon_path: String

@export var levels: Array[UpgradeLevel] = []

## Must be owned at level one or more before this upgrade can be bought; empty for the root.
@export var required_upgrade: StringName

## Locked until the player has recruited a partner, for upgrades that only work in a pair.
@export var requires_partner: bool

## Shown in the graph but never buyable, for upgrades whose effect is not built yet.
@export var placeholder: bool


func get_max_level() -> int:
	return levels.size()
