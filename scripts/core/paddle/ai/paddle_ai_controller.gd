@abstract class_name PaddleAIController
extends Node

## Seconds between fresh looks at where the next ball comes back.
const RETURN_LOOK_SECONDS := 0.25

## Coarser than a physics step, as the waiting spot needs no exact arrival.
const RETURN_STEP_SECONDS := 1.0 / 30.0

@export var config: PaddleAIConfig

## The paddle this controller drives.
var paddle: Paddle

## The paddle across the court, or null when only the wall returns the ball.
var opponent: Paddle

var _enabled := false
var _approach: PaddleApproach
var _waiting_y := 0.0
var _seconds_to_look := 0.0


func _ready() -> void:
	BallTracker.ball_removed.connect(_on_tracker_ball_removed)


func _physics_process(delta: float) -> void:
	if not _enabled:
		return

	var approaching: Array[Ball] = _approaching_balls()

	_look_for_next_return(delta)

	if approaching.is_empty():
		_wait_for_ball()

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
		direction * target.linear_velocity.x > 0.0
		and direction * target.global_position.x < direction * _racket_x()
	)


func _racket_x() -> float:
	return paddle.racket_hitbox.global_position.x


@abstract func _court_side_sign() -> float

@abstract func _get_paddle_speed() -> float


func _speed_scale() -> float:
	return config.speed_scale


## Whether the paddle keeps chasing a ball it cannot reach in time.
func _chases_unreachable() -> bool:
	return config.chases_unreachable


func _approach_first_arrival(approaching: Array[Ball], delta: float) -> void:
	var arrivals: Array[FlightPrediction.Arrival] = []
	var arrival_seconds: Array[float] = []
	var reachable: Array[bool] = []
	var chases_unreachable: bool = _chases_unreachable()

	for candidate in approaching:
		var arrival: FlightPrediction.Arrival = _predict_arrival(candidate)

		arrivals.append(arrival)
		arrival_seconds.append(arrival.seconds if arrival != null else INF)
		reachable.append(arrival == null or _can_reach(candidate, arrival))

	var held_index: int = approaching.find(_approach.ball) if _approach != null else -1

	var chosen_index: int = PaddleAIMath.choose_approach_index(
		arrival_seconds, reachable, held_index, chases_unreachable, config.switch_lead_seconds
	)

	if chosen_index < 0:
		_wait_for_ball()

		return

	if chosen_index != held_index:
		_begin_approach(approaching[chosen_index])

	_track(arrivals[chosen_index], delta)


func _wait_for_ball() -> void:
	_end_approach()

	if not BallTracker.get_balls().is_empty():
		_drift_to(_waiting_y)


func _look_for_next_return(delta: float) -> void:
	_seconds_to_look -= delta

	if _seconds_to_look > 0.0:
		return

	_seconds_to_look = RETURN_LOOK_SECONDS

	var next_return: FlightPrediction.Arrival = _next_return()

	if next_return == null:
		_waiting_y = 0.0
	else:
		_waiting_y = clampf(
			next_return.position_y, paddle.get_top_bound_y(), paddle.get_bottom_bound_y()
		)


func _next_return() -> FlightPrediction.Arrival:
	var soonest: FlightPrediction.Arrival = null

	for ball in BallTracker.get_balls():
		if not ball.is_in_play() or _court_side_sign() * ball.linear_velocity.x > 0.0:
			continue

		var candidate: FlightPrediction.Arrival = _predict_return(ball)

		if candidate != null and (soonest == null or candidate.seconds < soonest.seconds):
			soonest = candidate

	return soonest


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
	_approach = PaddleApproach.new(
		approaching_ball, config.reaction_delay_frames, PaddleAIMath.random_offset(config.noise)
	)


func _end_approach() -> void:
	_approach = null
	paddle.wants_low_stance = false


func _settle_distance(arrival_y: float) -> float:
	if arrival_y >= paddle.get_bottom_bound_y():
		return 0.0

	return config.snap_threshold


# A ball that will not reach the paddle in time is shadowed at its current height.
func _track(arrival: FlightPrediction.Arrival, delta: float) -> void:
	var arrival_y: float = (
		arrival.position_y if arrival != null else _approach.ball.global_position.y
	)

	var predicted_y: float = clampf(
		arrival_y, paddle.get_top_bound_y(), paddle.get_bottom_bound_y()
	)

	# The ball can arrive past the paddle's travel bound, so low stance reads its raw height.
	_update_low_stance(arrival_y)

	# A grounded paddle already holds the floor target, so an overshoot cannot lift it back off.
	if predicted_y >= paddle.get_bottom_bound_y() and paddle.is_grounded():
		paddle.drive(0.0)

		return

	var difference: float = _approach.react_to(predicted_y) - paddle.position.y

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


func _update_low_stance(arrival_y: float) -> void:
	if not paddle.is_grounded():
		paddle.wants_low_stance = false

		return

	var arrives_low: bool = arrival_y >= paddle.position.y + paddle.low_stance_offset_y()

	if arrives_low and _approach.claim_low_stance():
		paddle.wants_low_stance = true


func _max_speed() -> float:
	return _get_paddle_speed() * _speed_scale()


func _drift_to(target_y: float) -> void:
	var difference: float = target_y - paddle.position.y

	var drift_speed: float = _max_speed() * config.centre_drift_scale
	var drift_velocity: float = clampf(difference, -drift_speed, drift_speed)

	var smoothed_velocity: float = lerpf(
		paddle.velocity.y, drift_velocity, config.centre_drift_smoothing
	)

	paddle.drive(smoothed_velocity)


func _predict_return(outgoing_ball: Ball) -> FlightPrediction.Arrival:
	if opponent == null:
		return FlightPrediction.predict_wall_return(
			outgoing_ball, _racket_x(), RETURN_STEP_SECONDS, config.return_prediction_seconds
		)

	return (
		FlightPrediction
		. predict_opponent_return(
			outgoing_ball,
			opponent,
			_racket_x(),
			RETURN_STEP_SECONDS,
			config.return_prediction_seconds,
		)
	)


func _predict_arrival(approaching_ball: Ball) -> FlightPrediction.Arrival:
	var step_seconds: float = 1.0 / Engine.physics_ticks_per_second

	return FlightPrediction.predict_arrival(
		approaching_ball, _racket_x(), step_seconds, config.prediction_seconds
	)
