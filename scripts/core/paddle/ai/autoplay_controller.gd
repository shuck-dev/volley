## Drives the player's paddle while autoplay is on.

class_name AutoplayController
extends PaddleAIController

signal autoplay_toggled(autoplay: bool)

## Autoplay moves at most at the player's own paddle speed, however many speed levels are bought.
const MAX_SPEED_SCALE := 1.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_autoplay"):
		toggle()


## Takes the paddle to drive and turns autoplay on when its upgrade is owned.
func setup(player_paddle: PlayerPaddle) -> void:
	assert(player_paddle != null)

	paddle = player_paddle
	player_paddle.takeover_requested.connect(toggle)

	if UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY):
		_set_enabled(true)


## Flips autoplay and announces the change when its upgrade is owned.
func toggle() -> void:
	if not UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY):
		return

	_set_enabled(not _enabled)

	autoplay_toggled.emit(_enabled)


## Whether autoplay is enabled, with or without a ball in play.
func is_enabled() -> bool:
	return _enabled


func _set_enabled(value: bool) -> void:
	_enabled = value
	paddle.input_blocked = _enabled

	if not _enabled:
		_end_approach()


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
