extends GutTest


func test_sam_has_room_when_no_ball_is_in_play() -> void:
	assert_true(Feeder.sam_has_room(0, 0.0))


func test_sam_has_no_room_when_one_ball_is_in_play_with_no_extra_balls() -> void:
	assert_false(Feeder.sam_has_room(1, 0.0))


func test_sam_has_room_for_second_ball_with_one_extra_ball() -> void:
	assert_true(Feeder.sam_has_room(1, 1.0))


func test_sam_has_no_room_when_balls_in_play_reach_three_extra_balls() -> void:
	assert_false(Feeder.sam_has_room(4, 3.0))
