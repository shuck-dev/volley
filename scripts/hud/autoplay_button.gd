## The interface button that turns autoplay on and off, shown once the Autoplay upgrade is owned.

extends Button

## The court whose autoplay the button turns on and off.
@export var court: Court


func _ready() -> void:
	_refresh_visibility()
	set_pressed_no_signal(court.autoplay_controller.is_enabled())

	pressed.connect(court.toggle_autoplay)
	court.auto_play_changed.connect(set_pressed_no_signal)
	UpgradeManager.upgrade_level_changed.connect(_refresh_visibility.unbind(2))


func _refresh_visibility() -> void:
	visible = UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY)
