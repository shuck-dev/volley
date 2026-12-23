extends GutTest

const MAX_SPEED := 420.0
const ACCELERATION := 1000.0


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


func test_paddle_ai_reach_cannot_move_without_speed_or_acceleration() -> void:
	assert_false(PaddleAIReach.can_move_to(0.0, 0.0, 100.0, 1.0, 0.0, ACCELERATION))
	assert_false(PaddleAIReach.can_move_to(0.0, 0.0, 100.0, 1.0, MAX_SPEED, 0.0))
