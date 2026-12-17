@abstract class_name PaddleAIController
extends Node

@export var config: PaddleAIConfig

## The paddle this controller drives.
var paddle: Paddle

var _enabled := false
var _approach: PaddleApproach


func _ready() -> void:
	BallTracker.ball_removed.connect(_on_tracker_ball_removed)


func _physics_process(delta: float) -> void:
	if not _enabled:
		return

	var approaching: Array[Ball] = _approaching_balls()

	if approaching.is_empty():
		_end_approach()

		if not BallTracker.get_balls().is_empty():
			_drift_to_centre()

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
		and direction * target.position.x < direction * paddle.position.x
	)


@abstract func _court_side_sign() -> float

@abstract func _get_paddle_speed() -> float


func _speed_scale() -> float:
	return config.speed_scale


func _approach_first_arrival(approaching: Array[Ball], delta: float) -> void:
	var arrivals: Array[FlightPrediction.Arrival] = []

	for candidate in approaching:
		arrivals.append(_predict_arrival(candidate))

	var held_index: int = approaching.find(_approach.ball) if _approach != null else -1
	var chosen_index: int = _choose_arrival(arrivals, held_index)

	if chosen_index != held_index:
		_begin_approach(approaching[chosen_index])

	_track(arrivals[chosen_index], delta)


func _choose_arrival(arrivals: Array[FlightPrediction.Arrival], held_index: int) -> int:
	var arrival_seconds: Array[float] = []

	for arrival in arrivals:
		arrival_seconds.append(arrival.seconds if arrival != null else INF)

	return PaddleAIMath.first_arrival_index(arrival_seconds, held_index, config.switch_lead_seconds)


func _begin_approach(approaching_ball: Ball) -> void:
	_end_approach()
	_approach = PaddleApproach.new(
		approaching_ball, config.reaction_delay_frames, PaddleAIMath.random_offset(config.noise)
	)


func _end_approach() -> void:
	_approach = null
	paddle.wants_low_stance = false


# A ball that will not reach the paddle in time is shadowed at its current height.
func _track(arrival: FlightPrediction.Arrival, delta: float) -> void:
	var arrival_y: float = (
		arrival.position_y if arrival != null else _approach.ball.global_position.y
	)
	var paddle_travel_bound: float = -paddle.top_y - paddle.get_half_height()
	var predicted_y: float = clampf(arrival_y, -paddle_travel_bound, paddle_travel_bound)

	_update_low_stance(predicted_y)

	var difference: float = _approach.react_to(predicted_y) - paddle.position.y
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


func _update_low_stance(predicted_y: float) -> void:
	if not paddle.is_grounded():
		paddle.wants_low_stance = false

		return

	var arrives_low: bool = predicted_y >= paddle.position.y + paddle.low_stance_offset_y()

	if arrives_low and _approach.claim_low_stance():
		paddle.wants_low_stance = true


func _drift_to_centre() -> void:
	var centre_difference: float = -paddle.position.y

	var drift_speed: float = _get_paddle_speed() * _speed_scale() * config.centre_drift_scale
	var drift_velocity: float = clampf(centre_difference, -drift_speed, drift_speed)

	var smoothed_velocity: float = lerpf(
		paddle.velocity.y, drift_velocity, config.centre_drift_smoothing
	)

	paddle.drive(smoothed_velocity)


func _predict_arrival(approaching_ball: Ball) -> FlightPrediction.Arrival:
	var step_seconds: float = 1.0 / Engine.physics_ticks_per_second

	return FlightPrediction.predict_arrival(
		approaching_ball, paddle.global_position.x, step_seconds, config.prediction_seconds
	)
