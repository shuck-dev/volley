extends GutTest

const MAX_SPEED := 420.0
const ACCELERATION := 1000.0
const AIRBORNE := Vector2(-39.0, -39.0)
const GROUNDED := Vector2(8.58, 59.29)
const CONTACT_MARGIN := 75.0
const SETTLE_DISTANCE := 8.0
const TOP := -500.0
const BOTTOM := 265.0


func test_paddle_stays_still_when_already_inside_hit_window() -> void:
	var current_y := 100.0
	var arrival_y := 100.0
	var grounded := false
	var expected_y := 100.0
	var reach: PaddleAIReach = _reach(arrival_y)

	var target: float = reach.target_y(current_y, grounded)

	assert_almost_eq(target, expected_y, 0.001)


func test_paddle_moves_down_to_hit_window_when_above_it() -> void:
	var current_y := -100.0
	var arrival_y := 100.0
	var grounded := false
	var expected_y := 72.0
	var reach: PaddleAIReach = _reach(arrival_y)

	var target: float = reach.target_y(current_y, grounded)

	assert_almost_eq(target, expected_y, 0.001)


func test_paddle_moves_up_to_hit_window_when_below_it() -> void:
	var current_y := 300.0
	var arrival_y := 100.0
	var grounded := false
	var expected_y := 206.0
	var reach: PaddleAIReach = _reach(arrival_y)

	var target: float = reach.target_y(current_y, grounded)

	assert_almost_eq(target, expected_y, 0.001)


func test_paddle_target_stops_at_top_bound_when_hit_window_crosses_it() -> void:
	var current_y := -600.0
	var arrival_y := -520.0
	var grounded := false
	var expected_y := -500.0
	var reach: PaddleAIReach = _reach(arrival_y)

	var target: float = reach.target_y(current_y, grounded)

	assert_almost_eq(target, expected_y, 0.001)


func test_grounded_paddle_targets_floor_bound_when_ball_is_low() -> void:
	var current_y := 260.0
	var arrival_y := 350.0
	var grounded := true
	var expected_y := 265.0
	var reach: PaddleAIReach = _reach(arrival_y)

	var target: float = reach.target_y(current_y, grounded)

	assert_almost_eq(target, expected_y, 0.001)


func test_grounded_paddle_has_no_target_when_hit_window_misses_floor_bound() -> void:
	var current_y := 260.0
	var arrival_y := 100.0
	var grounded := true
	var reach: PaddleAIReach = _reach(arrival_y)

	var target: float = reach.target_y(current_y, grounded)

	assert_true(is_nan(target))


func test_grounded_paddle_holds_still_when_0_4_pixels_past_floor_bound() -> void:
	var current_y := 265.4
	var arrival_y := 361.3
	var grounded := true
	var expected_y := 265.4
	var reach: PaddleAIReach = _reach(arrival_y)

	var target: float = reach.target_y(current_y, grounded)

	assert_almost_eq(target, expected_y, 0.001)


func test_grounded_paddle_moves_back_to_floor_bound_when_1_1_pixels_past_it() -> void:
	var current_y := 266.1
	var arrival_y := 361.3
	var grounded := true
	var expected_y := 265.0
	var reach: PaddleAIReach = _reach(arrival_y)

	var target: float = reach.target_y(current_y, grounded)

	assert_almost_eq(target, expected_y, 0.001)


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


func _reach(
	arrival_y: float,
	contact_margin: float = CONTACT_MARGIN,
	settle_distance: float = SETTLE_DISTANCE,
) -> PaddleAIReach:
	return PaddleAIReach.new(
		arrival_y, AIRBORNE, GROUNDED, contact_margin, settle_distance, TOP, BOTTOM
	)
