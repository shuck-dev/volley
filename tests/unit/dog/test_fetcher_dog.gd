extends GutTest


func test_dog_picks_ball_nearest_along_floor() -> void:
	var balls: Array[Vector2] = [
		Vector2(600.0, 385.0), Vector2(150.0, 385.0), Vector2(-300.0, 385.0)
	]

	assert_eq(FetchPlanner.nearest_ball(100.0, balls), 1)


func test_dog_picks_no_ball_when_there_are_none() -> void:
	assert_eq(FetchPlanner.nearest_ball(0.0, [] as Array[Vector2]), -1)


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


func test_missed_ball_is_fetchable() -> void:
	assert_true(FetchPlanner.is_fetchable(Ball.PlayState.OUT_REST, false))


func test_temporary_ball_is_not_fetchable() -> void:
	assert_false(FetchPlanner.is_fetchable(Ball.PlayState.OUT_REST, true))


func test_ball_in_play_is_not_fetchable() -> void:
	assert_false(FetchPlanner.is_fetchable(Ball.PlayState.PLAY_ARC, false))


func test_ball_in_hand_is_not_fetchable() -> void:
	assert_false(FetchPlanner.is_fetchable(Ball.PlayState.OUT_HELD, false))
