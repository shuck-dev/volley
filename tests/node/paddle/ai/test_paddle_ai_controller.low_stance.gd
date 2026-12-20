extends GutTest

const PADDLE_POSITION_Y := 200.0
const BOTTOM_BOUND_Y := 200.0
const LOW_STANCE_OFFSET_Y := 40.0
const THRESHOLD_ARRIVAL_Y := 240.0
const BELOW_BOUND_ARRIVAL_Y := 260.0
const HIGH_ARRIVAL_Y := 100.0
const TRACK_DELTA := 1.0 / 60.0

var _paddle: StubPaddle
var _controller: AutoplayController


class StubPaddle:
	extends Paddle

	var grounded := true

	func is_grounded() -> bool:
		return grounded

	func low_stance_offset_y() -> float:
		return LOW_STANCE_OFFSET_Y

	func get_top_bound_y() -> float:
		return -500.0

	func get_bottom_bound_y() -> float:
		return BOTTOM_BOUND_Y

	func drive(_velocity_y: float) -> void:
		pass


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	_paddle = autofree(StubPaddle.new())
	_paddle.position = Vector2(0.0, PADDLE_POSITION_Y)
	_controller = AutoplayController.new()
	_controller.config = PaddleAIConfig.new()
	_controller.paddle = _paddle
	_controller.set_physics_process(false)

	add_child_autofree(_controller)


func test_autoplay_requests_low_stance_when_ball_arrives_below_travel_bound() -> void:
	_controller._begin_approach(null)

	_controller._track(FlightPrediction.Arrival.new(BELOW_BOUND_ARRIVAL_Y, 0.5), TRACK_DELTA)

	assert_true(_paddle.wants_low_stance)


func test_autoplay_requests_low_stance_when_ball_arrives_at_threshold() -> void:
	_controller._begin_approach(null)

	_controller._track(FlightPrediction.Arrival.new(THRESHOLD_ARRIVAL_Y, 0.5), TRACK_DELTA)

	assert_true(_paddle.wants_low_stance)


func test_autoplay_leaves_low_stance_off_when_ball_arrives_high() -> void:
	_controller._begin_approach(null)

	_controller._track(FlightPrediction.Arrival.new(HIGH_ARRIVAL_Y, 0.5), TRACK_DELTA)

	assert_false(_paddle.wants_low_stance)


func test_autoplay_clears_low_stance_when_paddle_is_airborne() -> void:
	_controller._begin_approach(null)
	_paddle.grounded = false
	_paddle.wants_low_stance = true

	_controller._track(FlightPrediction.Arrival.new(BELOW_BOUND_ARRIVAL_Y, 0.5), TRACK_DELTA)

	assert_false(_paddle.wants_low_stance)
