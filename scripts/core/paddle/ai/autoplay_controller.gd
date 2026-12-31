## Drives the player's paddle while autoplay is on.

class_name AutoplayController
extends PaddleAIController

signal autoplay_toggled(autoplay: bool)

## Autoplay moves at most at the player's own paddle speed, however many speed levels are bought.
const MAX_SPEED_SCALE := 1.0


## Flips autoplay and announces the change.
func toggle() -> void:
	set_enabled(not _enabled)

	autoplay_toggled.emit(_enabled)


## Turns autoplay on or off and blocks the player's input while it is on.
func set_enabled(value: bool) -> void:
	_enabled = value
	paddle.input_blocked = _enabled

	if not _enabled:
		_end_approach()


## Whether autoplay is enabled, with or without a ball in play.
func is_enabled() -> bool:
	return _enabled


func _court_side_sign() -> float:
	return -1.0


func _get_paddle_speed() -> float:
	return paddle.get_speed()


func _has_opponent() -> bool:
	return ProgressionManager.has_active_partner()


func _speed_scale() -> float:
	var upgraded_scale: float = (
		config.speed_scale + UpgradeManager.get_bonus(UpgradeManager.AUTOPLAY_SPEED_KEY)
	)

	return minf(upgraded_scale, MAX_SPEED_SCALE)
