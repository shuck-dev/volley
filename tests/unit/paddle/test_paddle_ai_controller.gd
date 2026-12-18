extends GutTest

var _controller: StubController


class StubController:
	extends PaddleAIController

	var arrivals: Dictionary = {}
	var reachable: Dictionary = {}
	var tracked_ball: Ball

	func _court_side_sign() -> float:
		return -1.0

	func _get_paddle_speed() -> float:
		return 420.0

	func _predict_arrival(approaching_ball: Ball) -> FlightPrediction.Arrival:
		return arrivals.get(approaching_ball)

	func _can_reach(approaching_ball: Ball, _arrival: FlightPrediction.Arrival) -> bool:
		return reachable.get(approaching_ball, true)

	func _track(_arrival: FlightPrediction.Arrival, _delta: float) -> void:
		tracked_ball = _approach.ball


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [])

	_controller = StubController.new()
	_controller.config = PaddleAIConfig.new()
	_controller.paddle = autofree(Paddle.new())
	_controller.set_physics_process(false)

	add_child_autofree(_controller)


func test_gives_up_an_unreachable_ball_for_a_reachable_one() -> void:
	var unreachable: Ball = autofree(Ball.new())
	var reachable: Ball = autofree(Ball.new())

	_controller.arrivals = {unreachable: _arrival(1.0), reachable: _arrival(2.0)}
	_controller.reachable = {unreachable: false}

	_controller._approach_first_arrival([unreachable, reachable], 1.0 / 60.0)

	assert_eq(_controller.tracked_ball, reachable)


func test_turns_to_the_next_ball_when_the_held_ball_becomes_unreachable() -> void:
	var first: Ball = autofree(Ball.new())
	var next: Ball = autofree(Ball.new())

	_controller.arrivals = {first: _arrival(1.0), next: _arrival(2.0)}
	_controller._approach_first_arrival([first], 1.0 / 60.0)

	assert_eq(_controller.tracked_ball, first, "precondition: the first ball is held")

	_controller.reachable = {first: false}
	_controller._approach_first_arrival([first, next], 1.0 / 60.0)

	assert_eq(_controller.tracked_ball, next)


func test_waits_without_approaching_when_every_ball_is_unreachable() -> void:
	var ball: Ball = autofree(Ball.new())

	_controller.arrivals = {ball: _arrival(1.0)}
	_controller.reachable = {ball: false}

	_controller._approach_first_arrival([ball], 1.0 / 60.0)

	assert_null(_controller._approach)
	assert_null(_controller.tracked_ball)


func test_chases_an_unreachable_ball_when_the_config_allows_it() -> void:
	var unreachable: Ball = autofree(Ball.new())
	var reachable: Ball = autofree(Ball.new())

	_controller.config.chases_unreachable = true
	_controller.arrivals = {unreachable: _arrival(1.0), reachable: _arrival(2.0)}
	_controller.reachable = {unreachable: false}

	_controller._approach_first_arrival([unreachable, reachable], 1.0 / 60.0)

	assert_eq(_controller.tracked_ball, unreachable)


func test_keeps_a_ball_with_no_prediction() -> void:
	var ball: Ball = autofree(Ball.new())

	_controller.arrivals = {ball: null}

	_controller._approach_first_arrival([ball], 1.0 / 60.0)

	assert_eq(_controller.tracked_ball, ball)


func _arrival(seconds: float) -> FlightPrediction.Arrival:
	return FlightPrediction.Arrival.new(0.0, seconds)
