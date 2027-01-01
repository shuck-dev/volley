## Plays Sam's paddle while he plays alone.

class_name SoloController
extends PaddleAIController

signal solo_toggled(is_alone: bool)

## Sam alone moves at most at the speed the player can move him.
const MAX_SPEED_SCALE := 1.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_helping_hand"):
		toggle()


## Takes Sam's paddle and starts him playing alone.
func setup(player_paddle: PlayerPaddle) -> void:
	assert(player_paddle != null)

	paddle = player_paddle
	player_paddle.takeover_requested.connect(toggle)
	player_paddle.hand_back_requested.connect(toggle)

	_set_enabled(true)


## Switches between Sam alone and the player, doing nothing until Helping Hand is owned.
func toggle() -> void:
	if not UpgradeManager.is_owned(UpgradeManager.HELPING_HAND_KEY):
		return

	_set_enabled(not _enabled)

	solo_toggled.emit(_enabled)


## Whether Sam plays alone, with or without a ball in play.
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
		config.speed_scale + UpgradeManager.get_bonus(UpgradeManager.SOLO_SPEED_KEY)
	)

	return minf(upgraded_scale, MAX_SPEED_SCALE)
