extends GutTest

const MAX_SPEED := 400.0
const ACCELERATION := 1000.0
const AIRBORNE := Vector2(-40.0, -40.0)
const GROUNDED := Vector2(10.0, 60.0)
const CONTACT_MARGIN := 60.0
const SETTLE_DISTANCE := 10.0
const TOP := -500.0
const BOTTOM := 300.0

const START_Y := 0.0
const CURRENT_Y := 200.0
const AT_REST := 0.0
const AMPLE_SECONDS := 2.0
const SHORT_SECONDS := 0.1

var target_cases: Array = (
	ParameterFactory
	. named_parameters(
		["current_y", "arrival_y", "grounded", "expected"],
		[
			[60.0, 0.0, false, 60.0],  # holds still inside hit window
			[200.0, 0.0, false, 90.0],  # moves to near edge of hit window
			[330.0, 250.0, false, 300.0],  # stops at court bound
			[200.0, 350.0, true, 300.0],  # crouches for low ball
			[
				BOTTOM + PaddleAIReach.BOUND_OVERSHOOT * 0.5,
				350.0,
				true,
				BOTTOM + PaddleAIReach.BOUND_OVERSHOOT * 0.5
			],  # holds still just inside floor overshoot allowance
		]
	)
)


func test_paddle_reaches_target_when_given_enough_time() -> void:
	var target_y := 100.0

	var can_move: bool = PaddleAIReach.can_move_to(
		START_Y, AT_REST, target_y, AMPLE_SECONDS, MAX_SPEED, ACCELERATION
	)

	assert_true(can_move)


func test_paddle_cannot_reach_target_when_given_too_little_time() -> void:
	var target_y := 100.0

	var can_move: bool = PaddleAIReach.can_move_to(
		START_Y, AT_REST, target_y, SHORT_SECONDS, MAX_SPEED, ACCELERATION
	)

	assert_false(can_move)


func test_paddle_cannot_reach_target_behind_without_time_to_reverse() -> void:
	var velocity_away := -400.0
	var target_y := 20.0
	var seconds := 0.3

	var can_move: bool = PaddleAIReach.can_move_to(
		START_Y, velocity_away, target_y, seconds, MAX_SPEED, ACCELERATION
	)

	assert_false(can_move)


func test_paddle_meets_ball_while_airborne() -> void:
	var reach: PaddleAIReach = _reach(0.0)

	var can_meet: bool = reach.can_meet(CURRENT_Y, AT_REST, AMPLE_SECONDS, MAX_SPEED, ACCELERATION)

	assert_true(can_meet)


func test_paddle_meets_low_ball_by_crouching() -> void:
	var reach: PaddleAIReach = _reach(350.0)

	var can_meet: bool = reach.can_meet(CURRENT_Y, AT_REST, AMPLE_SECONDS, MAX_SPEED, ACCELERATION)

	assert_true(can_meet)


func test_paddle_cannot_meet_ball_too_far_to_reach_in_time() -> void:
	var reach: PaddleAIReach = _reach(-400.0)

	var can_meet: bool = reach.can_meet(CURRENT_Y, AT_REST, SHORT_SECONDS, MAX_SPEED, ACCELERATION)

	assert_false(can_meet)


func test_paddle_targets_nearest_position_that_hits_ball(
	row = use_parameters(target_cases)
) -> void:
	var reach: PaddleAIReach = _reach(row.arrival_y)

	var target: float = reach.target_y(row.current_y, row.grounded)

	assert_almost_eq(target, row.expected, 0.001)


func test_paddle_has_no_target_when_no_position_hits_ball() -> void:
	var reach: PaddleAIReach = _reach(-800.0)

	var target: float = reach.target_y(CURRENT_Y)

	assert_true(is_nan(target))


func _reach(arrival_y: float) -> PaddleAIReach:
	return PaddleAIReach.new(
		arrival_y, AIRBORNE, GROUNDED, CONTACT_MARGIN, SETTLE_DISTANCE, TOP, BOTTOM
	)
