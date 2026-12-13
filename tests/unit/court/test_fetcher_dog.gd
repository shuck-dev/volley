extends GutTest

const DROP_OFF := Vector2(-865.0, 385.0)
const CLEARANCE: float = 24.0


func test_dog_picks_ball_nearest_along_floor() -> void:
	var balls: Array[Vector2] = [
		Vector2(600.0, 385.0), Vector2(150.0, 385.0), Vector2(-300.0, 385.0)
	]

	assert_eq(FetchPlanner.nearest_fetchable(100.0, balls, DROP_OFF, CLEARANCE), 1)


func test_dog_leaves_ball_alone_when_it_is_already_at_drop_off() -> void:
	var balls: Array[Vector2] = [DROP_OFF + Vector2(20.0, 0.0), Vector2(400.0, 385.0)]

	assert_eq(FetchPlanner.nearest_fetchable(-800.0, balls, DROP_OFF, CLEARANCE), 1)


func test_dog_picks_no_ball_when_none_is_fetchable() -> void:
	var balls: Array[Vector2] = [DROP_OFF]

	assert_eq(FetchPlanner.nearest_fetchable(0.0, balls, DROP_OFF, CLEARANCE), -1)
	assert_eq(FetchPlanner.nearest_fetchable(0.0, [] as Array[Vector2], DROP_OFF, CLEARANCE), -1)


func test_dog_leaves_ball_alone_when_it_is_stacked_high_above_drop_off() -> void:
	var balls: Array[Vector2] = [DROP_OFF + Vector2(0.0, -120.0)]

	assert_eq(FetchPlanner.nearest_fetchable(0.0, balls, DROP_OFF, CLEARANCE), -1)


func test_dog_picks_ball_lying_just_off_the_stack() -> void:
	var balls: Array[Vector2] = [DROP_OFF + Vector2(CLEARANCE, 0.0)]

	assert_eq(FetchPlanner.nearest_fetchable(0.0, balls, DROP_OFF, CLEARANCE), 0)


func test_dog_picks_stacked_ball_when_no_clearance_is_kept() -> void:
	var balls: Array[Vector2] = [DROP_OFF]

	assert_eq(FetchPlanner.nearest_fetchable(0.0, balls, DROP_OFF, 0.0), 0)


func test_dog_holds_still_when_waiting_ball_drifts_within_slack() -> void:
	assert_true(FetchPlanner.holds_still(true, false, 30.0, 36.0))


func test_dog_moves_when_waiting_ball_strays_past_slack() -> void:
	assert_false(FetchPlanner.holds_still(true, false, 40.0, 36.0))


func test_dog_moves_when_waiting_ball_settles() -> void:
	assert_false(FetchPlanner.holds_still(true, true, 0.0, 36.0))


func test_dog_takes_all_balls_it_can_carry_when_feeder_has_room_for_more() -> void:
	assert_eq(FetchPlanner.trip_size(3, 5), 3)


func test_dog_takes_only_what_fits_when_it_can_carry_more_than_feeder_holds() -> void:
	assert_eq(FetchPlanner.trip_size(4, 2), 2)


func test_dog_takes_all_balls_it_can_carry_when_feeder_has_no_room() -> void:
	assert_eq(FetchPlanner.trip_size(4, 0), 4)
