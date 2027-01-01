## The interface button that lets the player play as Sam, pressed in while they do.

class_name HelpingHandButton
extends Button

var _solo_controller: SoloController


func _ready() -> void:
	_refresh_visibility()
	_show_who_plays(_solo_controller.is_enabled())

	pressed.connect(_solo_controller.toggle)
	_solo_controller.solo_toggled.connect(_show_who_plays)
	UpgradeManager.upgrade_level_changed.connect(_refresh_visibility.unbind(2))


## Takes what plays Sam alone, before this node is ready.
func setup(solo_controller: SoloController) -> void:
	assert(solo_controller != null)

	_solo_controller = solo_controller


func _show_who_plays(is_alone: bool) -> void:
	set_pressed_no_signal(not is_alone)


func _refresh_visibility() -> void:
	visible = UpgradeManager.is_owned(UpgradeManager.HELPING_HAND_KEY)
