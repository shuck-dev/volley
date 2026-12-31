## Whether a ball in a miss zone has missed, and how it slows once it has.

class_name BallMiss
extends RefCounted

var _ball: Ball
var _ease: Tween


func _init(ball: Ball) -> void:
	_ball = ball


## False for a ball in [constant Ball.OUT_HELD] or one whose throw is in flight.
func counts() -> bool:
	return _ball.play_state != Ball.PlayState.OUT_HELD and not _ball.throw.is_in_flight()


## Eases a faster ball down to its miss speed cap while it stays in [constant Ball.OUT_REST].
func ease_out() -> void:
	var from_speed: float = _ball.linear_velocity.length()
	var to_speed: float = _ball.get_stats().missed_ball_speed_cap

	_end_ease()

	if from_speed <= to_speed:
		return

	var seconds: float = _ball.get_stats().miss_ease_seconds

	_ease = _ball.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_ease.tween_method(_limit_speed, from_speed, to_speed, seconds)
	_ease.finished.connect(_end_ease)


func _limit_speed(speed_limit: float) -> void:
	# A grab or a return to play takes the ball out of the miss, which ends the ease.
	if _ball.play_state != Ball.PlayState.OUT_REST:
		_end_ease()

		return

	_ball.linear_velocity = _ball.linear_velocity.limit_length(speed_limit)


func _end_ease() -> void:
	if _ease != null:
		_ease.kill()
		_ease = null
