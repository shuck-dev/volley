extends GutTest

const DROP_OFF := Vector2(-865.0, 385.0)
const STACK_WIDTH: float = 24.0


func test_dog_picks_ball_nearest_along_floor() -> void:
	var balls: Array[Vector2] = [
		Vector2(600.0, 385.0), Vector2(150.0, 385.0), Vector2(-300.0, 385.0)
	]

	assert_eq(FetchPlanner.nearest_fetchable(100.0, balls, DROP_OFF, STACK_WIDTH), 1)


func test_dog_leaves_ball_alone_when_it_is_on_the_stack() -> void:
	var balls: Array[Vector2] = [DROP_OFF + Vector2(20.0, 0.0), Vector2(400.0, 385.0)]

	assert_eq(FetchPlanner.nearest_fetchable(-800.0, balls, DROP_OFF, STACK_WIDTH), 1)


func test_dog_picks_no_ball_when_none_is_fetchable() -> void:
	var balls: Array[Vector2] = [DROP_OFF]

	assert_eq(FetchPlanner.nearest_fetchable(0.0, balls, DROP_OFF, STACK_WIDTH), -1)
	assert_eq(FetchPlanner.nearest_fetchable(0.0, [] as Array[Vector2], DROP_OFF, STACK_WIDTH), -1)


func test_dog_leaves_ball_alone_when_it_is_high_on_the_stack() -> void:
	var balls: Array[Vector2] = [DROP_OFF + Vector2(0.0, -120.0)]

	assert_eq(FetchPlanner.nearest_fetchable(0.0, balls, DROP_OFF, STACK_WIDTH), -1)


func test_dog_picks_ball_lying_just_off_the_stack() -> void:
	var balls: Array[Vector2] = [DROP_OFF + Vector2(STACK_WIDTH, 0.0)]

	assert_eq(FetchPlanner.nearest_fetchable(0.0, balls, DROP_OFF, STACK_WIDTH), 0)


func test_dog_picks_stacked_ball_when_feeder_has_room() -> void:
	var balls: Array[Vector2] = [DROP_OFF]

	assert_eq(FetchPlanner.nearest_fetchable(0.0, balls, DROP_OFF, 0.0), 0)


func test_dog_holds_still_when_falling_ball_drifts_a_little() -> void:
	assert_true(FetchPlanner.holds_still(true, false, 30.0, 36.0))


func test_dog_moves_when_falling_ball_drifts_far() -> void:
	assert_false(FetchPlanner.holds_still(true, false, 40.0, 36.0))


func test_dog_moves_when_waiting_ball_settles() -> void:
	assert_false(FetchPlanner.holds_still(true, true, 0.0, 36.0))


func test_dog_takes_all_balls_it_can_carry_when_feeder_has_room_for_more() -> void:
	assert_eq(FetchPlanner.trip_size(3, 5), 3)


func test_dog_takes_only_what_fits_when_it_can_carry_more_than_feeder_holds() -> void:
	assert_eq(FetchPlanner.trip_size(4, 2), 2)


func test_dog_takes_all_balls_it_can_carry_when_feeder_has_no_room() -> void:
	assert_eq(FetchPlanner.trip_size(4, 0), 4)


func test_dog_fetches_only_kept_ball_out_of_rally(row = use_parameters(_fetchable_rows())) -> void:
	var ball: Ball = autofree(Ball.new())
	ball.play_state = row.play_state
	ball.is_temporary = row.is_temporary

	assert_eq(FetchPlanner.is_fetchable(ball), row.is_fetchable)


func _fetchable_rows() -> Array:
	return (
		ParameterFactory
		. named_parameters(
			["play_state", "is_temporary", "is_fetchable"],
			[
				[Ball.PlayState.OUT_REST, false, true],
				[Ball.PlayState.OUT_REST, true, false],
				[Ball.PlayState.PLAY_ARC, false, false],
				[Ball.PlayState.OUT_HELD, false, false],
			]
		)
	)
