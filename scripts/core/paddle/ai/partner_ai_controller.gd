## Drives the partner's paddle.

class_name PartnerAIController
extends PaddleAIController


func _ready() -> void:
	super._ready()

	BallTracker.ball_added.connect(_on_tracker_ball_added)

	if BallTracker.has_ball_in_play():
		_enabled = true


func _on_tracker_ball_added(_ball: Ball) -> void:
	_enabled = true


func _court_side_sign() -> float:
	return 1.0


func _get_paddle_speed() -> float:
	return GameRules.PADDLE.paddle_speed


func _has_opponent() -> bool:
	return true
