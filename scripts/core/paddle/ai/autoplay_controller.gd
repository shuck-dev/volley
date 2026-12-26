class_name AutoplayController
extends PaddleAIController

signal autoplay_toggled(autoplay: bool)

## Autoplay moves at most at the player's own paddle speed, however many speed levels are bought.
const MAX_SPEED_SCALE := 1.0


func _ready() -> void:
	super._ready()

	# Deferred until the court has handed over the paddle and the interface is listening.
	if UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY):
		toggle.call_deferred()


## Flips autoplay, blocking the player's input to the paddle while it is on.
func toggle() -> void:
	set_enabled(not _enabled)
	paddle.input_blocked = _enabled

	autoplay_toggled.emit(_enabled)


## Whether autoplay is enabled, even with no ball in play.
func is_enabled() -> bool:
	return _enabled


## Turns autoplay on or off, even with no ball in play, so the player can arm it before a serve.
func set_enabled(value: bool) -> void:
	_enabled = value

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
