## A ball's throw, from the hand until it settles or joins the rally, then its ease into the rally.

class_name BallThrow
extends RefCounted

## Emitted when the thrown ball starts easing into the rally.
signal joined

## Emitted when the ease ends, with the reason it ended.
signal settled(reason: SettleReason)

enum SettleReason { EASED, HIT, BOUNCED, LEFT_PLAY }

## Dot product of the ball's heading with its eased heading, below which it has bounced.
const BOUNCE_DOT := 0.98

const NOT_INTERRUPTED := -1

## Nearer the middle than this, in pixels, the ease runs on its clock alone.
const MIN_EASE_SPAN := 200.0

var _ball: Ball
var _in_flight := false
var _ease: Tween
var _from_speed := 0.0
var _rally_speed := 0.0
var _base_speed := 0.0
var _from_heading := Vector2.ZERO
var _to_heading := Vector2.ZERO
var _last_heading := Vector2.ZERO
var _start_x := 0.0
var _middle_x := 0.0


func _init(ball: Ball) -> void:
	_ball = ball
	_ball.sleeping_state_changed.connect(_on_sleeping_state_changed)


## Whether the ball has left the hand and not yet settled or joined.
func is_in_flight() -> bool:
	return _in_flight


## Whether the throw is still in flight or easing into the rally.
func is_active() -> bool:
	return _in_flight or _ease != null


## Starts the flight that lasts until stop is called or the ball sleeps out of play.
func start() -> void:
	_in_flight = true


## Ends the flight before the ball comes to rest.
func stop() -> void:
	_in_flight = false


## Eases the ball into the rally's speed and heading, done by the time it reaches [param middle_x].
func ease_into_rally(rally_heading: Vector2, middle_x: float) -> void:
	_start_x = _ball.global_position.x
	_middle_x = middle_x
	_from_speed = minf(_ball.linear_velocity.length(), _ball.pace.world_max)
	_from_heading = _ball.linear_velocity.normalized()
	_to_heading = rally_heading
	_last_heading = _from_heading
	_rally_speed = _ball.pace.scaled_speed
	_base_speed = _ball.pace.speed
	_ball.pace.scaled_speed = _from_speed

	if _ease != null:
		_ease.kill()

	_ease = _ball.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_ease.tween_method(_ease_step, 0.0, 1.0, _ball.get_stats().throw_ease_seconds)

	joined.emit()


# The ease follows the ball across the court, and the clock carries on for one that stalls short.
func _ease_step(time_progress: float) -> void:
	var interruption: int = _interruption()

	if interruption != NOT_INTERRUPTED:
		_end(interruption)

		return

	var progress: float = maxf(time_progress, _distance_progress())

	_apply_ease(1.0 - (1.0 - progress) * (1.0 - progress))

	if progress >= 1.0:
		_end(SettleReason.EASED)


func _apply_ease(eased: float) -> void:
	_ball.pace.scaled_speed = lerpf(_from_speed, _rally_speed, eased)

	# Above the soul bound the arc bends the heading itself, so the ease only sets the speed there.
	if _is_arcing():
		_last_heading = _ball.linear_velocity.normalized()
	else:
		_last_heading = _from_heading.slerp(_to_heading, eased)
		_ball.linear_velocity = _last_heading * _ball.pace.scaled_speed


func _is_arcing() -> bool:
	return _ball.play_state == Ball.PlayState.PLAY_ARC


func _distance_progress() -> float:
	var span: float = _middle_x - _start_x

	# A ball let go near the middle has no distance to ease over, so it would snap in at once.
	if absf(span) < MIN_EASE_SPAN:
		return 0.0

	return clampf((_ball.global_position.x - _start_x) / span, 0.0, 1.0)


func _interruption() -> int:
	if not _ball.is_in_play():
		return SettleReason.LEFT_PLAY

	if not is_equal_approx(_ball.pace.speed, _base_speed):
		return SettleReason.HIT

	if not _is_arcing() and _ball.linear_velocity.normalized().dot(_last_heading) < BOUNCE_DOT:
		return SettleReason.BOUNCED

	return NOT_INTERRUPTED


func _end(reason: int) -> void:
	_ease.kill()
	_finish(reason)


# Every way out hands the speed back to the ball's own rule, so none leaves it part-eased.
func _finish(reason: int) -> void:
	_ease = null
	_ball.refresh_scaled_speed()

	settled.emit(reason)


func _on_sleeping_state_changed() -> void:
	if _ball.sleeping and not _ball.is_in_play():
		_in_flight = false
