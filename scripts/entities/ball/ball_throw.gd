## A ball's throw, from the hand until it settles or joins the rally, then its ease into the rally.

class_name BallThrow
extends RefCounted

## Raised as the thrown ball starts easing into the rally.
signal joined

## Raised as the ease ends, with why: eased, hit, bounced or left_play.
signal settled(reason: String)

## Below this match with its eased heading, the ball has bounced.
const BOUNCE_DOT := 0.98

var _ball: Ball
var _tree: SceneTree
var _in_flight := false
var _from_speed := 0.0
var _rally_speed := 0.0
var _base_speed := 0.0
var _from_heading := Vector2.ZERO
var _to_heading := Vector2.ZERO
var _last_heading := Vector2.ZERO
var _seconds := 0.0
var _elapsed := 0.0


func _init(ball: Ball) -> void:
	_ball = ball
	_ball.sleeping_state_changed.connect(_on_sleeping_state_changed)


## Whether the ball has left the hand and not yet settled or joined.
func is_in_flight() -> bool:
	return _in_flight


func start() -> void:
	_in_flight = true


func stop() -> void:
	_in_flight = false


## Eases the ball from its own speed and heading into the rally's over `seconds`.
func ease_into_rally(rally_heading: Vector2, seconds: float) -> void:
	_in_flight = false
	_from_speed = minf(_ball.linear_velocity.length(), _ball.ball_world_max_speed)
	_from_heading = _ball.linear_velocity.normalized()
	_to_heading = rally_heading
	_last_heading = _from_heading
	_rally_speed = _ball.scaled_speed
	_base_speed = _ball.speed
	_seconds = seconds
	_elapsed = 0.0
	_ball.scaled_speed = _from_speed

	_tree = _ball.get_tree()

	if not _tree.physics_frame.is_connected(_step):
		_tree.physics_frame.connect(_step)

	joined.emit()


func _step() -> void:
	if not is_instance_valid(_ball):
		_tree.physics_frame.disconnect(_step)

		return

	var interruption: String = _interruption()

	if interruption != "":
		_finish(interruption)

		return

	_elapsed += _ball.get_physics_process_delta_time()

	var progress: float = minf(_elapsed / _seconds, 1.0) if _seconds > 0.0 else 1.0
	var eased: float = 1.0 - (1.0 - progress) * (1.0 - progress)

	_ball.scaled_speed = lerpf(_from_speed, _rally_speed, eased)
	_last_heading = _from_heading.slerp(_to_heading, eased)
	_ball.linear_velocity = _last_heading * _ball.scaled_speed

	if progress >= 1.0:
		_ball.refresh_scaled_speed()
		_finish("eased")


func _interruption() -> String:
	if not _ball.is_in_play():
		return "left_play"

	if not is_equal_approx(_ball.speed, _base_speed):
		return "hit"

	if _ball.linear_velocity.normalized().dot(_last_heading) < BOUNCE_DOT:
		return "bounced"

	return ""


func _finish(reason: String) -> void:
	_tree.physics_frame.disconnect(_step)

	settled.emit(reason)


func _on_sleeping_state_changed() -> void:
	if _ball.sleeping and not _ball.is_in_play():
		_in_flight = false
