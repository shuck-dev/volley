## A HUD readout that stays hidden until the player owns the upgrade that reveals it.

class_name UpgradeReadout
extends HBoxContainer

## The segment display that shows the readout's number, beside its caption.
@export var display: SegmentDisplay

## The key of the upgrade this readout tracks.
@export var upgrade_key: StringName


# A notification reaches every script level, so a subclass's own _ready cannot skip this setup.
func _notification(what: int) -> void:
	if what != NOTIFICATION_READY:
		return

	assert(upgrade_key != &"", "%s needs an upgrade_key to know when to appear" % name)
	assert(display != null, "%s needs a display to show its number" % name)

	UpgradeManager.upgrade_level_changed.connect(_on_upgrade_level_changed)
	_show_if_owned()


func _on_upgrade_level_changed(changed_key: StringName, _level: int) -> void:
	if changed_key != upgrade_key:
		return

	_show_if_owned()


func _show_if_owned() -> void:
	visible = UpgradeManager.get_level(upgrade_key) > 0
