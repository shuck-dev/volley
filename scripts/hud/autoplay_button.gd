## The interface button that turns autoplay on and off, shown once the Autoplay upgrade is owned.

class_name AutoplayButton
extends Button

var _autoplay_controller: AutoplayController


func _ready() -> void:
	_refresh_visibility()
	set_pressed_no_signal(_autoplay_controller.is_enabled())

	pressed.connect(_autoplay_controller.toggle)
	_autoplay_controller.autoplay_toggled.connect(set_pressed_no_signal)
	UpgradeManager.upgrade_level_changed.connect(_refresh_visibility.unbind(2))


## Takes the autoplay the button turns on and off, before this node is ready.
func setup(autoplay_controller: AutoplayController) -> void:
	assert(autoplay_controller != null)

	_autoplay_controller = autoplay_controller


func _refresh_visibility() -> void:
	visible = UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY)
