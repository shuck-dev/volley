## A HUD readout that stays hidden until the player owns the upgrade that reveals it.

class_name UpgradeReadout
extends Label

## The upgrade whose first level makes this readout appear.
@export var upgrade_key: StringName


func _ready() -> void:
	UpgradeManager.upgrade_level_changed.connect(_on_upgrade_level_changed)
	_show_if_owned()


func _on_upgrade_level_changed(changed_key: StringName, _level: int) -> void:
	if changed_key != upgrade_key:
		return

	_show_if_owned()


func _show_if_owned() -> void:
	visible = UpgradeManager.get_level(upgrade_key) > 0
