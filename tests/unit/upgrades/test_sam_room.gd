extends GutTest


func test_sam_takes_a_ball_when_none_is_in_play() -> void:
	assert_true(SamRoom.allows_another_ball(0, 0.0))


func test_sam_takes_no_second_ball_with_no_extra_balls() -> void:
	assert_false(SamRoom.allows_another_ball(1, 0.0))


func test_sam_takes_a_second_ball_with_one_extra_ball() -> void:
	assert_true(SamRoom.allows_another_ball(1, 1.0))


func test_sam_takes_no_fifth_ball_with_three_extra_balls() -> void:
	assert_false(SamRoom.allows_another_ball(4, 3.0))
