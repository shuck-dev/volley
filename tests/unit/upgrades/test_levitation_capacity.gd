extends GutTest


func test_sam_is_below_capacity_when_no_ball_is_levitating() -> void:
	assert_false(LevitationCapacity.is_full_at(0, 0.0))


func test_sam_is_at_capacity_with_one_ball_and_no_extra_balls() -> void:
	assert_true(LevitationCapacity.is_full_at(1, 0.0))


func test_sam_is_below_capacity_with_one_ball_and_one_extra_ball() -> void:
	assert_false(LevitationCapacity.is_full_at(1, 1.0))


func test_sam_is_at_capacity_with_four_balls_and_three_extra_balls() -> void:
	assert_true(LevitationCapacity.is_full_at(4, 3.0))
