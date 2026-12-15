extends GutTest

const BOUND_Y := -351.6
const GRAVITY := 980.0
const PADDLE_TRAVEL_BOUND := 330.0
const MAX_SPEED := 420.0
const ACCELERATION := 1000.0
const SETTLE_DISTANCE := 8.0
const STEP_SECONDS := 0.1

# Each step changes speed by at most 100, and braking from 50px of room allows sqrt(2 * 1000 * 50).
var approach_cases: Array = (
	ParameterFactory
	. named_parameters(
		["current_velocity", "difference", "expected"],
		[
			[0.0, 500.0, 100.0],  # far below at rest: speeds up toward it
			[0.0, -500.0, -100.0],  # far above at rest: speeds up the other way
			[420.0, 500.0, 420.0],  # far away at full speed: holds the cap
			[420.0, 58.0, 320.0],  # closing too fast: brakes as hard as the acceleration allows
			[300.0, 58.0, 316.23],  # closing near the curve: follows the braking curve
			[-300.0, -58.0, -316.23],  # closing from below: follows the curve the other way
			[420.0, -5.0, 320.0],  # moving away inside the band: sheds speed toward rest
			[250.0, 5.0, 150.0],  # inside the settle band: slows by one step
			[0.0, 0.0, 0.0],  # on the target at rest: stays still
		]
	)
)


func test_predicts_ball_y_when_travelling_straight() -> void:
	var intercept: float = PaddleAIMath.predict_intercept(
		Vector2(100.0, 200.0), Vector2(-200.0, 0.0), 0.0, BOUND_Y, GRAVITY, PADDLE_TRAVEL_BOUND
	)

	assert_almost_eq(intercept, 200.0, 0.1)


func test_predicts_ball_y_when_ball_has_vertical_speed_and_stays_below_bound() -> void:
	var intercept: float = PaddleAIMath.predict_intercept(
		Vector2(200.0, 0.0), Vector2(-200.0, 100.0), 0.0, BOUND_Y, GRAVITY, PADDLE_TRAVEL_BOUND
	)

	assert_almost_eq(intercept, 100.0, 1.0)


func test_gravity_pulls_ball_back_when_above_bound() -> void:
	var no_gravity: float = PaddleAIMath.predict_intercept(
		Vector2(200.0, BOUND_Y - 100.0),
		Vector2(-200.0, -200.0),
		0.0,
		BOUND_Y,
		0.0,
		PADDLE_TRAVEL_BOUND
	)
	var with_gravity: float = PaddleAIMath.predict_intercept(
		Vector2(200.0, BOUND_Y - 100.0),
		Vector2(-200.0, -200.0),
		0.0,
		BOUND_Y,
		GRAVITY,
		PADDLE_TRAVEL_BOUND
	)

	assert_gt(with_gravity, no_gravity)


func test_prediction_clamped_within_paddle_travel_range() -> void:
	var intercept: float = PaddleAIMath.predict_intercept(
		Vector2(200.0, 0.0), Vector2(-1.0, 9999.0), 0.0, BOUND_Y, GRAVITY, PADDLE_TRAVEL_BOUND
	)

	assert_true(
		intercept >= -PADDLE_TRAVEL_BOUND and intercept <= PADDLE_TRAVEL_BOUND,
		"prediction should always be within the paddle's travel range, got %.1f" % intercept,
	)


func test_returns_ball_y_when_barely_moving_horizontally() -> void:
	var intercept: float = PaddleAIMath.predict_intercept(
		Vector2(100.0, 300.0), Vector2(0.5, 200.0), 0.0, BOUND_Y, GRAVITY, PADDLE_TRAVEL_BOUND
	)

	assert_almost_eq(intercept, 300.0, 0.1)


func test_approach_velocity(row = use_parameters(approach_cases)) -> void:
	var velocity: float = PaddleAIMath.approach_velocity(
		row.current_velocity, row.difference, MAX_SPEED, ACCELERATION, SETTLE_DISTANCE, STEP_SECONDS
	)

	assert_almost_eq(velocity, row.expected, 0.01)


func test_approach_velocity_settles_without_turning_back() -> void:
	var position := 0.0
	var velocity := 0.0
	var turned_back := false

	for step_index in range(600):
		velocity = PaddleAIMath.approach_velocity(
			velocity, 200.0 - position, MAX_SPEED, ACCELERATION, SETTLE_DISTANCE, 1.0 / 60.0
		)
		position += velocity / 60.0
		turned_back = turned_back or velocity < 0.0

	assert_false(turned_back, "the paddle never reverses on its way in")
	assert_almost_eq(position, 200.0, SETTLE_DISTANCE + 1.0)
	assert_eq(velocity, 0.0)


func test_noise_zero_returns_zero() -> void:
	assert_eq(PaddleAIMath.random_offset(0.0), 0.0)


func test_noise_produces_nonzero_values() -> void:
	var nonzero_count := 0

	for _sample_index in range(100):
		if absf(PaddleAIMath.random_offset(20.0)) > 0.1:
			nonzero_count += 1

	assert_gt(nonzero_count, 50, "most noise samples should be nonzero")
