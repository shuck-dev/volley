## Drives a paddle to meet approaching balls.

@abstract class_name PaddleAIController
extends Node

## How the paddle tracks and waits.
@export var config: PaddleAIConfig

## The paddle this controller drives.
var paddle: Paddle

var _enabled := false
var _approach: PaddleApproach
var _waiting_y := 0.0
var _seconds_to_look := 0.0
var _crouch_seconds_left := 0.0


func _ready() -> void:
	BallTracker.ball_removed.connect(_on_tracker_ball_removed)


func _physics_process(delta: float) -> void:
	if not _enabled:
		return

	var approaching: Array[Ball] = _approaching_balls()

	if approaching.is_empty():
		_wait_for_ball(delta)

		return

	_approach_first_arrival(approaching, delta)


func _on_tracker_ball_removed(old_ball: Ball) -> void:
	if _approach != null and _approach.ball == old_ball:
		_approach = null


func _approaching_balls() -> Array[Ball]:
	return BallTracker.get_balls().filter(
		func(candidate: Ball) -> bool: return candidate.is_in_play() and _ball_approaches(candidate)
	)


func _ball_approaches(target: Ball) -> bool:
	var direction: float = _court_side_sign()

	return (
		_heads_to_this_side(target)
		and direction * target.global_position.x < direction * _racket_x()
	)


func _heads_to_this_side(target: Ball) -> bool:
	return _court_side_sign() * target.linear_velocity.x > 0.0


func _racket_x() -> float:
	return paddle.racket_hitbox.global_position.x


@abstract func _court_side_sign() -> float

@abstract func _get_paddle_speed() -> float

@abstract func _has_opponent() -> bool


func _speed_scale() -> float:
	return config.speed_scale


func _approach_first_arrival(approaching: Array[Ball], delta: float) -> void:
	var arrivals: Array[FlightPrediction.Arrival] = []
	var arrival_seconds: Array[float] = []
	var reachable: Array[bool] = []

	for candidate in approaching:
		var arrival: FlightPrediction.Arrival = _predict_arrival(candidate)

		arrivals.append(arrival)
		arrival_seconds.append(arrival.seconds if arrival != null else INF)
		reachable.append(arrival == null or _can_reach(candidate, arrival))

	var held_index: int = approaching.find(_approach.ball) if _approach != null else -1

	var chosen_index: int = PaddleAIMath.choose_approach_index(
		arrival_seconds, reachable, held_index, config.switch_lead_seconds
	)

	if chosen_index < 0:
		_wait_for_ball(delta)

		return

	if chosen_index != held_index:
		_begin_approach(approaching[chosen_index])

	_track(arrivals[chosen_index], delta)


func _wait_for_ball(delta: float) -> void:
	# The crouch outlasts contact so the player sees the low hit.
	if paddle.wants_low_stance and _crouch_seconds_left > 0.0:
		_approach = null
		_crouch_seconds_left -= delta
		paddle.drive(0.0)

		return

	_end_approach()

	if BallTracker.get_balls().is_empty():
		return

	_look_for_next_return(delta)
	_drift_to(_waiting_y, delta)


func _look_for_next_return(delta: float) -> void:
	_seconds_to_look -= delta

	if _seconds_to_look > 0.0:
		return

	_seconds_to_look = config.return_look_seconds

	var next_return: FlightPrediction.Arrival = _next_return()

	if next_return == null:
		_waiting_y = 0.0
	else:
		_waiting_y = clampf(
			next_return.position_y, paddle.get_top_bound_y(), paddle.get_bottom_bound_y()
		)


func _next_return() -> FlightPrediction.Arrival:
	# A hit can go either way, so there is nothing to wait for until the ball is struck.
	if _has_opponent():
		return null

	var returns: Array[FlightPrediction.Arrival] = []

	for ball in BallTracker.get_balls():
		if not ball.is_in_play() or _heads_to_this_side(ball):
			continue

		var ball_return: FlightPrediction.Arrival = FlightPrediction.predict_wall_return(
			ball, _racket_x(), _step_seconds(), config.return_prediction_seconds
		)

		if ball_return != null:
			returns.append(ball_return)

	return FlightPrediction.soonest(returns)


func _can_reach(ball: Ball, arrival: FlightPrediction.Arrival) -> bool:
	var contact_margin: float = paddle.get_half_height() + ball.get_radius()

	var reach := (
		PaddleAIReach
		. new(
			arrival.position_y,
			paddle.get_racket_offset_bounds_y(),
			paddle.get_grounded_racket_offset_bounds_y(),
			contact_margin,
			_settle_distance(arrival.position_y),
			paddle.get_top_bound_y(),
			paddle.get_bottom_bound_y(),
		)
	)

	return (
		reach
		. can_meet(
			paddle.position.y,
			paddle.velocity.y,
			arrival.seconds,
			_max_speed(),
			config.tracking_acceleration,
		)
	)


func _begin_approach(approaching_ball: Ball) -> void:
	_end_approach()
	_approach = PaddleApproach.new(approaching_ball)

	# The next wait then opens with a fresh look, not the spot from before this approach.
	_seconds_to_look = 0.0


func _end_approach() -> void:
	_approach = null
	paddle.wants_low_stance = false


func _settle_distance(arrival_y: float) -> float:
	if arrival_y >= paddle.get_bottom_bound_y():
		return 0.0

	return config.snap_threshold


# A ball with no predicted arrival is shadowed at its current height.
func _track(arrival: FlightPrediction.Arrival, delta: float) -> void:
	var arrival_y: float = (
		arrival.position_y if arrival != null else _approach.ball.global_position.y
	)

	var predicted_y: float = clampf(
		arrival_y, paddle.get_top_bound_y(), paddle.get_bottom_bound_y()
	)

	# The ball can arrive past the paddle's travel bound, so low stance reads its raw height.
	_update_low_stance(arrival_y)

	if _holds_floor_target(predicted_y):
		paddle.drive(0.0)

		return

	var difference: float = predicted_y - paddle.position.y

	var tracking_velocity: float = (
		PaddleAIMath
		. approach_velocity(
			paddle.velocity.y,
			difference,
			_max_speed(),
			config.tracking_acceleration,
			_settle_distance(predicted_y),
			delta,
		)
	)

	paddle.drive(tracking_velocity)


# The paddle can land a little past the floor target, and correcting that would lift it off.
func _holds_floor_target(target_y: float) -> bool:
	return target_y >= paddle.get_bottom_bound_y() and paddle.is_grounded()


func _update_low_stance(arrival_y: float) -> void:
	if not paddle.is_grounded():
		paddle.wants_low_stance = false

		return

	var arrives_low: bool = arrival_y >= paddle.position.y + paddle.low_stance_offset_y()

	if arrives_low and _approach.claim_low_stance():
		paddle.wants_low_stance = true
		_crouch_seconds_left = config.crouch_hold_seconds


func _max_speed() -> float:
	return _get_paddle_speed() * _speed_scale()


func _drift_to(target_y: float, delta: float) -> void:
	if _holds_floor_target(target_y):
		paddle.drive(0.0)

		return

	var drift_velocity: float = (
		PaddleAIMath
		. approach_velocity(
			paddle.velocity.y,
			target_y - paddle.position.y,
			_max_speed() * config.waiting_drift_scale,
			config.waiting_acceleration,
			_settle_distance(target_y),
			delta,
		)
	)

	paddle.drive(drift_velocity)


func _predict_arrival(approaching_ball: Ball) -> FlightPrediction.Arrival:
	return FlightPrediction.predict_arrival(
		approaching_ball, _racket_x(), _step_seconds(), config.prediction_seconds
	)


func _step_seconds() -> float:
	return 1.0 / Engine.physics_ticks_per_second
