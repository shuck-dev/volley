extends GutTest

const TOP_BOUND_Y := -500.0
const PADDLE_POSITION_Y := 200.0
const BOTTOM_BOUND_Y := 200.0
const LOW_STANCE_OFFSET_Y := 40.0
const THRESHOLD_ARRIVAL_Y := PADDLE_POSITION_Y + LOW_STANCE_OFFSET_Y
const BELOW_BOUND_ARRIVAL_Y := 260.0
const HIGH_ARRIVAL_Y := 100.0
const TRACK_DELTA := 1.0 / 60.0
const PADDLE_SPEED := 560.0
const DESCENT_FRAMES := 90
const FLOOR_BOUND_Y := 265.0
const RESTING_OVERSHOOT_Y := 265.4
const LOW_ARRIVAL_Y := 361.3
const CONTACT_SECONDS := 0.02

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


class DescendingStubPaddle:
	extends Paddle

	func is_grounded() -> bool:
		return position.y >= get_bottom_bound_y()

	func low_stance_offset_y() -> float:
		return LOW_STANCE_OFFSET_Y

	func get_top_bound_y() -> float:
		return TOP_BOUND_Y

	func get_bottom_bound_y() -> float:
		return BOTTOM_BOUND_Y

	func get_speed() -> float:
		return PADDLE_SPEED

	func drive(velocity_y: float) -> void:
		if velocity_y > 0.0 and is_grounded():
			velocity = Vector2.ZERO

			return

		velocity = Vector2(0.0, velocity_y)
		position.y += velocity_y * TRACK_DELTA


class RadiusStubBall:
	extends Ball

	func get_radius() -> float:
		return 35.0


class FloorStubPaddle:
	extends Paddle

	func get_half_height() -> float:
		return 40.0

	func get_racket_offset_bounds_y() -> Vector2:
		return Vector2(-39.0, -39.0)

	func get_grounded_racket_offset_bounds_y() -> Vector2:
		return Vector2(8.58, 59.29)

	func get_top_bound_y() -> float:
		return TOP_BOUND_Y

	func get_bottom_bound_y() -> float:
		return FLOOR_BOUND_Y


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


func test_autoplay_descends_to_ground_and_crouches_for_below_bound_arrival() -> void:
	var paddle: DescendingStubPaddle = autofree(DescendingStubPaddle.new())
	paddle.position = Vector2.ZERO

	var controller := AutoplayController.new()
	controller.config = PaddleAIConfig.new()
	controller.paddle = paddle
	controller.set_physics_process(false)

	add_child_autofree(controller)

	var ball: Ball = autofree(Ball.new())

	controller._begin_approach(ball)

	for frame in DESCENT_FRAMES:
		controller._track(FlightPrediction.Arrival.new(BELOW_BOUND_ARRIVAL_Y, 2.0), TRACK_DELTA)

	assert_true(paddle.wants_low_stance, "autoplay grounds and crouches for a below-bound arrival")


func test_autoplay_still_reaches_low_ball_when_resting_a_hair_below_the_floor_bound() -> void:
	var paddle: FloorStubPaddle = autofree(FloorStubPaddle.new())
	paddle.position = Vector2(0.0, RESTING_OVERSHOOT_Y)

	var controller := AutoplayController.new()
	controller.config = PaddleAIConfig.new()
	controller.paddle = paddle
	controller.set_physics_process(false)

	add_child_autofree(controller)

	var arrival := FlightPrediction.Arrival.new(LOW_ARRIVAL_Y, CONTACT_SECONDS)

	assert_true(controller._can_reach(autofree(RadiusStubBall.new()), arrival))
