extends GutTest

const TOP_BOUND_Y := -500.0
const PADDLE_POSITION_Y := 200.0
const BOTTOM_BOUND_Y := 200.0
const LOW_STANCE_OFFSET_Y := 40.0
const THRESHOLD_ARRIVAL_Y := PADDLE_POSITION_Y + LOW_STANCE_OFFSET_Y
const BELOW_BOUND_ARRIVAL_Y := 260.0
const HIGH_ARRIVAL_Y := 100.0
const TRACK_DELTA := 1.0 / 60.0

var arrival_cases: Array = (
	ParameterFactory
	. named_parameters(
		["arrival_y", "requests_low_stance"],
		[
			[BELOW_BOUND_ARRIVAL_Y, true],  # below travel bound
			[THRESHOLD_ARRIVAL_Y, true],  # exactly at low stance threshold
			[HIGH_ARRIVAL_Y, false],  # above threshold
		]
	)
)

var _paddle: StubPaddle
var _controller: AutoplayController
var _ball: Ball


class StubPaddle:
	extends Paddle

	var grounded := true

	func is_grounded() -> bool:
		return grounded

	func low_stance_offset_y() -> float:
		return LOW_STANCE_OFFSET_Y

	func get_top_bound_y() -> float:
		return TOP_BOUND_Y

	func get_bottom_bound_y() -> float:
		return BOTTOM_BOUND_Y

	func drive(_velocity_y: float) -> void:
		pass


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	_paddle = autofree(StubPaddle.new())
	_paddle.position = Vector2(0.0, PADDLE_POSITION_Y)
	_ball = autofree(Ball.new())
	_ball.position = Vector2.ZERO
	_controller = AutoplayController.new()
	_controller.config = PaddleAIConfig.new()
	_controller.paddle = _paddle
	_controller.set_physics_process(false)

	add_child_autofree(_controller)


func test_autoplay_sets_low_stance_for_ball_arrival_height(
	row = use_parameters(arrival_cases)
) -> void:
	_controller._begin_approach(_ball)

	_controller._track(FlightPrediction.Arrival.new(row.arrival_y, 0.5), TRACK_DELTA)

	assert_eq(_paddle.wants_low_stance, row.requests_low_stance)


func test_autoplay_clears_low_stance_when_paddle_is_airborne() -> void:
	_controller._begin_approach(_ball)
	_paddle.grounded = false
	_paddle.wants_low_stance = true

	_controller._track(FlightPrediction.Arrival.new(BELOW_BOUND_ARRIVAL_Y, 0.5), TRACK_DELTA)

	assert_false(_paddle.wants_low_stance)
