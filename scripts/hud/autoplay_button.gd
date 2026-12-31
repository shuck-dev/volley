## The interface button that turns autoplay on and off, shown once the Autoplay upgrade is owned.

class_name AutoplayButton
extends Button

## The autoplay the button turns on and off, set before ready.
var autoplay_controller: AutoplayController


func _ready() -> void:
	_refresh_visibility()
	set_pressed_no_signal(autoplay_controller.is_enabled())

	pressed.connect(autoplay_controller.toggle)
	autoplay_controller.autoplay_toggled.connect(set_pressed_no_signal)
	UpgradeManager.upgrade_level_changed.connect(_refresh_visibility.unbind(2))


func _refresh_visibility() -> void:
	visible = UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY)
