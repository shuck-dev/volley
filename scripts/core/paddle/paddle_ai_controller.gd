@abstract class_name PaddleAIController
extends Node

@export var config: PaddleAIConfig

## The paddle this controller drives, assigned at runtime by its owner.
var paddle: Paddle

var ball: Ball

## The court floor's top edge, which a predicted ball bounces off, assigned by the court.
var floor_y := INF

var _enabled := false

var _position_buffer: Array[float]
var _position_buffer_index := 0

var _noise_offset := 0.0
var _last_ball_direction_x := 0.0

var _low_stance_ball: Ball
var _low_stance_spent := false


func _ready() -> void:
	_init_position_buffer()

	BallTracker.ball_added.connect(_on_tracker_ball_added)
	BallTracker.ball_removed.connect(_on_tracker_ball_removed)


func _physics_process(delta: float) -> void:
	if not _enabled:
		return

	ball = _select_tracked_ball()

	if ball == null:
		_end_approach()

		return

	_maybe_offset_position()

	if not _ball_in_play(ball):
		_end_approach()
		_drift_to_centre()

		return

	if _ball_approaches(ball):
		_track(delta)
	else:
		_end_approach()
		_drift_to_centre()


func _init_position_buffer() -> void:
	_position_buffer.resize(config.reaction_delay_frames)
	_position_buffer.fill(0.0)


func _on_tracker_ball_added(new_ball: Ball) -> void:
	ball = new_ball


## Autoplay is a player intent toggle.
## Transient ball-replacement (grab + drop) must not flip it off.
func _on_tracker_ball_removed(old_ball: Ball) -> void:
	if old_ball == _low_stance_ball:
		_low_stance_ball = null

	var remaining: Array[Ball] = BallTracker.get_balls()
	ball = remaining.back() if not remaining.is_empty() else null


## Soonest-to-arrive in-play approaching ball.
## Falls back to the signal-bound `ball` when none qualifies.
func _select_tracked_ball() -> Ball:
	var best: Ball = BallTracker.get_closest_approaching_ball(
		paddle.position.x, -_court_side_sign()
	)

	return best if best != null else ball


func _ball_in_play(target: Ball) -> bool:
	var state: Ball.PlayState = target.play_state

	return state == Ball.PlayState.PLAY_NORMAL or state == Ball.PlayState.PLAY_ARC


## Whether the given ball is moving toward the paddle and hasn't passed it yet.
func _ball_approaches(target: Ball) -> bool:
	var direction: float = _court_side_sign()

	return (
		direction * target.linear_velocity.x > 0.0
		and direction * target.position.x < direction * paddle.position.x
	)


## Sign of the court side the paddle occupies.
@abstract func _court_side_sign() -> float

## The paddle's base movement speed, before _speed_scale() is applied.
@abstract func _get_paddle_speed() -> float


## The multiplier on the paddle's speed while tracking and drifting.
func _speed_scale() -> float:
	return config.speed_scale


func _track(delta: float) -> void:
	var paddle_travel_bound: float = -paddle.top_y - paddle.get_half_height()
	var predicted_y: float = clampf(_predict_arrival_y(), -paddle_travel_bound, paddle_travel_bound)

	# Update the player's low stance from the predicted ball position.
	_update_low_stance(predicted_y)

	var noisy_target: float = predicted_y + _noise_offset

	var delayed_target: float = _apply_reaction_delay(noisy_target)
	var difference: float = delayed_target - paddle.position.y

	var max_speed: float = _get_paddle_speed() * _speed_scale()
	var tracking_velocity: float = (
		PaddleAIMath
		. approach_velocity(
			paddle.velocity.y,
			difference,
			max_speed,
			config.tracking_acceleration,
			config.snap_threshold,
			delta,
		)
	)

	paddle.drive(tracking_velocity)


## Crouches at most once per incoming ball, when it is predicted below the player's middle racket.
func _update_low_stance(predicted_y: float) -> void:
	if ball != _low_stance_ball:
		_end_approach()
		_low_stance_ball = ball

	if not paddle.is_grounded():
		paddle.wants_low_stance = false

		return

	if _low_stance_spent:
		return

	if predicted_y >= paddle.position.y + paddle.low_stance_offset_y():
		paddle.wants_low_stance = true
		_low_stance_spent = true


func _end_approach() -> void:
	_low_stance_ball = null
	_low_stance_spent = false
	paddle.wants_low_stance = false


func _drift_to_centre() -> void:
	var centre_difference: float = -paddle.position.y

	var drift_speed: float = _get_paddle_speed() * _speed_scale() * config.centre_drift_scale
	var drift_velocity: float = clampf(centre_difference, -drift_speed, drift_speed)

	var smoothed_velocity: float = lerpf(
		paddle.velocity.y, drift_velocity, config.centre_drift_smoothing
	)

	paddle.drive(smoothed_velocity)


func _apply_reaction_delay(target_y: float) -> float:
	var delayed: float = _position_buffer[_position_buffer_index]

	_position_buffer[_position_buffer_index] = target_y
	_position_buffer_index = ((_position_buffer_index + 1) % config.reaction_delay_frames)

	return delayed


## Noise is sampled once per ball flight (when ball changes x-direction), not every frame.
## This makes the AI commit to a slightly wrong position.
func _maybe_offset_position() -> void:
	var current_direction_x: float = ball.linear_velocity.x

	if signf(current_direction_x) != signf(_last_ball_direction_x):
		_noise_offset = PaddleAIMath.random_offset(config.noise)

	_last_ball_direction_x = current_direction_x


# A ball that will not reach the paddle in time is shadowed at its current height.
func _predict_arrival_y() -> float:
	var step_seconds: float = 1.0 / Engine.physics_ticks_per_second
	var arrival: BallFlight.Arrival = BallFlight.predict_arrival(
		ball, paddle.global_position.x, floor_y, step_seconds, config.prediction_seconds
	)

	return arrival.height if arrival != null else ball.global_position.y
