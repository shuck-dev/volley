extends GutTest

const MAX_SPEED := 420.0
const ACCELERATION := 1000.0
const SETTLE_DISTANCE := 8.0
const STEP_SECONDS := 0.1
const SWITCH_LEAD := 0.1

# Each step changes speed by at most 100, and braking from 50px of room allows sqrt(2 * 1000 * 50).
var approach_cases: Array = (
	ParameterFactory
	. named_parameters(
		["current_velocity", "difference", "expected"],
		[
			[0.0, 500.0, 100.0],  # far below at rest, so it speeds up toward it
			[0.0, -500.0, -100.0],  # far above at rest, so it speeds up the other way
			[420.0, 500.0, 420.0],  # far away at full speed, so it holds the cap
			[420.0, 58.0, 320.0],  # closing too fast, so it brakes as hard as the acceleration allows
			[300.0, 58.0, 316.23],  # closing near the curve, so it follows the braking curve
			[-300.0, -58.0, -316.23],  # closing from below, so it follows the curve the other way
			[420.0, -5.0, 320.0],  # moving away inside the band, so it sheds speed toward rest
			[250.0, 5.0, 150.0],  # inside the settle band, so it slows by one step
			[0.0, 0.0, 0.0],  # on the target at rest, so it stays still
		]
	)
)

var first_arrival_cases: Array = (
	ParameterFactory
	. named_parameters(
		["arrival_seconds", "held_index", "chosen_index"],
		[
			[[2.0, 1.0, 3.0], -1, 1],  # nothing held, so the soonest is played
			[[1.05, 1.0], 0, 0],  # barely sooner, so the held ball is kept
			[[1.5, 1.0], 0, 1],  # clearly sooner, so the paddle switches
			[[INF, 1.0], 0, 1],  # the held ball will not arrive, so the paddle switches
			[[INF, INF], 1, 1],  # no ball arrives in time, so the held ball is kept
		]
	)
)

var reach_cases: Array = (
	ParameterFactory
	. named_parameters(
		["current_position", "current_velocity", "target_position", "seconds", "reaches"],
		[
			[0.0, 0.0, 100.0, 0.2, false],  # too far in too little time from rest
			[0.0, 0.0, 100.0, 0.5, true],  # reaches after accelerating to full speed
			[0.0, 0.0, 100.0, 0.0, false],  # no time to cross a gap
			[0.0, 420.0, 300.0, 0.5, false],  # already at full speed, still too far
			[0.0, 420.0, 300.0, 0.8, true],  # full speed covers it in time
			[0.0, -300.0, 50.0, 0.5, false],  # moving away must reverse first
			[0.0, -300.0, 50.0, 2.0, true],  # reversing still leaves time to arrive
			[1000.0, 0.0, 900.0, 0.5, true],  # below the paddle is reached the same way
		]
	)
)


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


func test_paddle_ai_chooses_ball_to_play(row = use_parameters(first_arrival_cases)) -> void:
	var arrival_seconds: Array[float] = []
	arrival_seconds.assign(row.arrival_seconds)

	assert_eq(
		PaddleAIMath.first_arrival_index(arrival_seconds, row.held_index, SWITCH_LEAD),
		row.chosen_index
	)


func test_paddle_ai_can_reach_target(row = use_parameters(reach_cases)) -> void:
	assert_eq(
		(
			PaddleAIMath
			. can_reach(
				row.current_position,
				row.current_velocity,
				row.target_position,
				row.seconds,
				MAX_SPEED,
				ACCELERATION,
			)
		),
		row.reaches,
	)


func test_paddle_ai_reaches_a_target_already_within_tolerance() -> void:
	assert_true(
		PaddleAIMath.can_reach(0.0, 0.0, 5.0, 0.0, MAX_SPEED, ACCELERATION, SETTLE_DISTANCE)
	)


func test_paddle_ai_cannot_reach_without_speed_or_acceleration() -> void:
	assert_false(PaddleAIMath.can_reach(0.0, 0.0, 100.0, 1.0, 0.0, ACCELERATION))
	assert_false(PaddleAIMath.can_reach(0.0, 0.0, 100.0, 1.0, MAX_SPEED, 0.0))
