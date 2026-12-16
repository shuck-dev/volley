## A ball's throw, from the hand until it settles or joins the rally, then its ease into the rally.

class_name BallThrow
extends RefCounted

## Raised as the thrown ball starts easing into the rally.
signal joined

## Raised as the ease ends, with why it ended.
signal settled(reason: SettleReason)

enum SettleReason { EASED, HIT, BOUNCED, LEFT_PLAY }

## Below this match with its eased heading, the ball has bounced.
const BOUNCE_DOT := 0.98

const NOT_INTERRUPTED := -1

const GRAVITY_SETTING := "physics/2d/default_gravity"
const DEFAULT_DAMP_SETTING := "physics/2d/default_linear_damp"

var _ball: Ball
var _in_flight := false
var _ease: Tween
var _from_speed := 0.0
var _rally_speed := 0.0
var _base_speed := 0.0
var _from_heading := Vector2.ZERO
var _to_heading := Vector2.ZERO
var _last_heading := Vector2.ZERO


func _init(ball: Ball) -> void:
	_ball = ball
	_ball.sleeping_state_changed.connect(_on_sleeping_state_changed)


## Whether the ball has left the hand and not yet settled or joined.
func is_in_flight() -> bool:
	return _in_flight


## Marks the ball as thrown.
func start() -> void:
	_in_flight = true


## Marks the ball as no longer thrown.
func stop() -> void:
	_in_flight = false


## Eases the ball from its own speed and heading into the rally's.
func ease_into_rally(rally_heading: Vector2) -> void:
	_from_speed = minf(_ball.linear_velocity.length(), _ball.ball_world_max_speed)
	_from_heading = _ball.linear_velocity.normalized()
	_to_heading = rally_heading
	_last_heading = _from_heading
	_rally_speed = _ball.scaled_speed
	_base_speed = _ball.speed
	_ball.scaled_speed = _from_speed

	if _ease != null:
		_ease.kill()

	_ease = _ball.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_ease.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_ease.tween_method(_ease_step, 0.0, 1.0, GameRules.throw.join_ease_seconds)
	_ease.tween_callback(_finish.bind(SettleReason.EASED))

	joined.emit()


## How far sideways the ball travels while falling `drop` pixels, under its gravity and drag.
func sideways_travel(drop: float) -> float:
	var velocity: Vector2 = _ball.linear_velocity
	var seconds: float = _fall_seconds(velocity.y, drop, _gravity() * _ball.gravity_scale)
	var damp: float = _ball.linear_damp + _default_damp()

	if damp <= 0.0:
		return velocity.x * seconds

	return velocity.x * (1.0 - exp(-damp * seconds)) / damp


func _ease_step(eased: float) -> void:
	var interruption: int = _interruption()

	if interruption != NOT_INTERRUPTED:
		_ease.kill()
		_finish(interruption)

		return

	_ball.scaled_speed = lerpf(_from_speed, _rally_speed, eased)
	_last_heading = _from_heading.slerp(_to_heading, eased)
	_ball.linear_velocity = _last_heading * _ball.scaled_speed


func _interruption() -> int:
	if not _ball.is_in_play():
		return SettleReason.LEFT_PLAY

	if not is_equal_approx(_ball.speed, _base_speed):
		return SettleReason.HIT

	if _ball.linear_velocity.normalized().dot(_last_heading) < BOUNCE_DOT:
		return SettleReason.BOUNCED

	return NOT_INTERRUPTED


# Every way out hands the speed back to the ball's own rule, so none leaves it part-eased.
func _finish(reason: int) -> void:
	_ease = null
	_ball.refresh_scaled_speed()

	settled.emit(reason)


static func _fall_seconds(speed_down: float, drop: float, gravity: float) -> float:
	if gravity <= 0.0:
		return drop / speed_down if speed_down > 0.0 else INF

	return (-speed_down + sqrt(speed_down * speed_down + 2.0 * gravity * drop)) / gravity


static func _gravity() -> float:
	return ProjectSettings.get_setting(GRAVITY_SETTING)


# The body's drag adds to the project default, so both slow the ball.
static func _default_damp() -> float:
	return ProjectSettings.get_setting(DEFAULT_DAMP_SETTING)


func _on_sleeping_state_changed() -> void:
	if _ball.sleeping and not _ball.is_in_play():
		_in_flight = false
