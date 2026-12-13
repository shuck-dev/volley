class_name AutoplayController
extends PaddleAIController

signal autoplay_toggled(autoplay: bool)

## Autoplay never moves faster than the player's own paddle, however many speed levels are bought.
const MAX_SPEED_SCALE := 1.0


func toggle() -> void:
	set_enabled(not _enabled)
	paddle.input_blocked = _enabled

	autoplay_toggled.emit(_enabled)


## Turns autoplay on or off, even with no ball in play, so the player can arm it before a serve.
func set_enabled(value: bool) -> void:
	_enabled = value

	if not _enabled:
		paddle.wants_low_stance = false


func _court_side_sign() -> float:
	return -1.0


func _get_paddle_speed() -> float:
	return paddle.get_speed()


func _speed_scale() -> float:
	var upgraded_scale: float = (
		config.speed_scale + UpgradeManager.get_bonus(UpgradeManager.AUTOPLAY_SPEED_KEY)
	)

	return minf(upgraded_scale, MAX_SPEED_SCALE)
