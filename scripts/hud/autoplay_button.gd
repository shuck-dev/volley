## The interface button that turns autoplay on and off, shown once the Autoplay upgrade is owned.

extends Button

## The court whose autoplay the button turns on and off.
@export var court: Court


func _ready() -> void:
	visible = UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY)

	pressed.connect(court.toggle_autoplay)
	court.auto_play_changed.connect(set_pressed_no_signal)
	UpgradeManager.upgrade_level_changed.connect(_on_upgrade_level_changed)


func _on_upgrade_level_changed(upgrade_key: StringName, level: int) -> void:
	if upgrade_key == UpgradeManager.AUTOPLAY_KEY:
		visible = level > 0
