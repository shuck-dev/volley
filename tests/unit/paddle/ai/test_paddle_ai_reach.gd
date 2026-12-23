extends GutTest

const MAX_SPEED := 420.0
const ACCELERATION := 1000.0
const AIRBORNE := Vector2(-39.0, -39.0)
const GROUNDED := Vector2(8.58, 59.29)
const CONTACT_MARGIN := 75.0
const SETTLE_DISTANCE := 8.0
const TOP := -500.0
const BOTTOM := 265.0

var target_cases: Array = (
	ParameterFactory
	. named_parameters(
		["current_y", "arrival_y", "grounded", "expected"],
		[
			[100.0, 100.0, false, 100.0],  # stays inside window
			[-100.0, 100.0, false, 72.0],  # moves down to window
			[300.0, 100.0, false, 206.0],  # moves up to window
			[-600.0, -520.0, false, -500.0],  # clips at top bound
			[300.0, 250.0, false, 265.0],  # clips at floor bound
			[260.0, 350.0, true, 265.0],  # grounded low ball
			[260.0, 100.0, true, NAN],  # grounded window misses bottom
			[265.4, 361.3, true, 265.4],  # grounded 0.4 px past the floor bound holds still
			[266.1, 361.3, true, 265.0],  # grounded 1.1 px past the floor bound clamps back
		]
	)
)


func test_paddle_cannot_reach_far_target_from_rest_in_0_2_seconds() -> void:
	var current_position := 0.0
	var current_velocity := 0.0
	var target_position := 100.0
	var seconds := 0.2

	var can_move: bool = PaddleAIReach.can_move_to(
		current_position, current_velocity, target_position, seconds, MAX_SPEED, ACCELERATION
	)

	assert_false(can_move)


func test_paddle_reaches_target_from_rest_after_accelerating_to_full_speed() -> void:
	var current_position := 0.0
	var current_velocity := 0.0
	var target_position := 100.0
	var seconds := 0.5

	var can_move: bool = PaddleAIReach.can_move_to(
		current_position, current_velocity, target_position, seconds, MAX_SPEED, ACCELERATION
	)

	assert_true(can_move)


func test_paddle_cannot_cross_gap_in_no_time() -> void:
	var current_position := 0.0
	var current_velocity := 0.0
	var target_position := 100.0
	var seconds := 0.0

	var can_move: bool = PaddleAIReach.can_move_to(
		current_position, current_velocity, target_position, seconds, MAX_SPEED, ACCELERATION
	)

	assert_false(can_move)


func test_paddle_at_full_speed_cannot_reach_target_300_pixels_away_in_0_5_seconds() -> void:
	var current_position := 0.0
	var current_velocity := 420.0
	var target_position := 300.0
	var seconds := 0.5

	var can_move: bool = PaddleAIReach.can_move_to(
		current_position, current_velocity, target_position, seconds, MAX_SPEED, ACCELERATION
	)

	assert_false(can_move)


func test_paddle_at_full_speed_reaches_target_300_pixels_away_in_0_8_seconds() -> void:
	var current_position := 0.0
	var current_velocity := 420.0
	var target_position := 300.0
	var seconds := 0.8

	var can_move: bool = PaddleAIReach.can_move_to(
		current_position, current_velocity, target_position, seconds, MAX_SPEED, ACCELERATION
	)

	assert_true(can_move)


func test_paddle_moving_away_cannot_reach_target_without_time_to_reverse() -> void:
	var current_position := 0.0
	var current_velocity := -300.0
	var target_position := 50.0
	var seconds := 0.2

	var can_move: bool = PaddleAIReach.can_move_to(
		current_position, current_velocity, target_position, seconds, MAX_SPEED, ACCELERATION
	)

	assert_false(can_move)


func test_paddle_moving_away_reaches_target_with_time_to_reverse() -> void:
	var current_position := 0.0
	var current_velocity := -300.0
	var target_position := 50.0
	var seconds := 2.0

	var can_move: bool = PaddleAIReach.can_move_to(
		current_position, current_velocity, target_position, seconds, MAX_SPEED, ACCELERATION
	)

	assert_true(can_move)


func test_paddle_already_at_target_reaches_it_in_no_time() -> void:
	var current_position := 10.0
	var current_velocity := 0.0
	var target_position := 10.0
	var seconds := 0.0

	var can_move: bool = PaddleAIReach.can_move_to(
		current_position, current_velocity, target_position, seconds, MAX_SPEED, ACCELERATION
	)

	assert_true(can_move)


func test_paddle_ai_reach_targets_hit_window(row = use_parameters(target_cases)) -> void:
	var reach: PaddleAIReach = _reach(row.arrival_y)

	var target: float = reach.target_y(row.current_y, row.grounded)

	if is_nan(row.expected):
		assert_true(is_nan(target))

		return

	assert_almost_eq(target, row.expected, 0.001)


func test_paddle_can_meet_ball_at_standing_height_in_1_second() -> void:
	var arrival_y := 100.0
	var current_y := 0.0
	var current_velocity := 0.0
	var seconds := 1.0
	var reach: PaddleAIReach = _reach(arrival_y)

	var can_meet: bool = reach.can_meet(
		current_y, current_velocity, seconds, MAX_SPEED, ACCELERATION
	)

	assert_true(can_meet)


func test_paddle_cannot_meet_far_low_ball_in_0_05_seconds() -> void:
	var arrival_y := 300.0
	var current_y := 0.0
	var current_velocity := 0.0
	var seconds := 0.05
	var reach: PaddleAIReach = _reach(arrival_y)

	var can_meet: bool = reach.can_meet(
		current_y, current_velocity, seconds, MAX_SPEED, ACCELERATION
	)

	assert_false(can_meet)


func test_paddle_can_meet_low_ball_with_grounded_reach_in_0_2_seconds() -> void:
	var arrival_y := 350.0
	var current_y := 260.0
	var current_velocity := 0.0
	var seconds := 0.2
	var reach: PaddleAIReach = _reach(arrival_y)

	var can_meet: bool = reach.can_meet(
		current_y, current_velocity, seconds, MAX_SPEED, ACCELERATION
	)

	assert_true(can_meet)


func test_paddle_cannot_meet_ball_above_court_bounds_in_0_1_seconds() -> void:
	var arrival_y := -600.0
	var current_y := -400.0
	var current_velocity := 0.0
	var seconds := 0.1
	var reach: PaddleAIReach = _reach(arrival_y)

	var can_meet: bool = reach.can_meet(
		current_y, current_velocity, seconds, MAX_SPEED, ACCELERATION
	)

	assert_false(can_meet)


func test_paddle_can_meet_ball_when_grounded_0_4_pixels_past_floor_bound() -> void:
	var arrival_y := 361.3
	var current_y := 265.4
	var current_velocity := 0.0
	var seconds := 0.02
	var reach: PaddleAIReach = _reach(arrival_y)

	var can_meet: bool = reach.can_meet(
		current_y, current_velocity, seconds, MAX_SPEED, ACCELERATION
	)

	assert_true(can_meet)


func test_paddle_ai_reach_has_no_target_when_settle_exceeds_contact() -> void:
	var reach: PaddleAIReach = _reach(100.0, 4.0, SETTLE_DISTANCE)

	assert_true(is_nan(reach.target_y(-100.0)))


func test_paddle_ai_reach_cannot_move_without_speed_or_acceleration() -> void:
	assert_false(PaddleAIReach.can_move_to(0.0, 0.0, 100.0, 1.0, 0.0, ACCELERATION))
	assert_false(PaddleAIReach.can_move_to(0.0, 0.0, 100.0, 1.0, MAX_SPEED, 0.0))


func _reach(
	arrival_y: float,
	contact_margin: float = CONTACT_MARGIN,
	settle_distance: float = SETTLE_DISTANCE,
) -> PaddleAIReach:
	return PaddleAIReach.new(
		arrival_y, AIRBORNE, GROUNDED, contact_margin, settle_distance, TOP, BOTTOM
	)
