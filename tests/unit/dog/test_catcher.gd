extends GutTest

const CATCH_REACH: float = 22.0
const AIR_GAP: float = 4.0


func test_ball_in_air_at_mouth_is_caught() -> void:
	assert_true(Catcher.is_caught(10.0, 30.0, CATCH_REACH, AIR_GAP))


func test_ball_at_edge_of_reach_is_caught() -> void:
	assert_true(Catcher.is_caught(CATCH_REACH, 30.0, CATCH_REACH, AIR_GAP))


func test_ball_out_of_reach_is_not_caught() -> void:
	assert_false(Catcher.is_caught(CATCH_REACH + 1.0, 30.0, CATCH_REACH, AIR_GAP))


func test_ball_lying_on_floor_is_not_caught() -> void:
	assert_false(Catcher.is_caught(10.0, 0.0, CATCH_REACH, AIR_GAP))


func test_ball_barely_off_floor_is_not_caught() -> void:
	assert_false(Catcher.is_caught(10.0, AIR_GAP, CATCH_REACH, AIR_GAP))


func test_ball_just_high_enough_off_floor_is_caught() -> void:
	assert_true(Catcher.is_caught(10.0, AIR_GAP + 1.0, CATCH_REACH, AIR_GAP))
