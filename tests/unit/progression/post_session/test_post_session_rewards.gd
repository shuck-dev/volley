extends GutTest

const MINUTE := 60.0
const LOADED_BALLS := 3


func test_paid_time_grows_with_each_loaded_ball() -> void:
	assert_eq(PostSessionRewards.longest_paid_seconds(0), 10.0 * MINUTE)
	assert_eq(PostSessionRewards.longest_paid_seconds(LOADED_BALLS), 40.0 * MINUTE)


func test_feeder_serves_no_ball_when_autoplay_covers_time_closed() -> void:
	assert_eq(PostSessionRewards.count_served(10.0 * MINUTE, LOADED_BALLS), 0)


func test_feeder_serves_ball_for_each_ten_minutes_started_after_autoplay() -> void:
	assert_eq(PostSessionRewards.count_served(25.0 * MINUTE, LOADED_BALLS), 2)


func test_feeder_serves_only_loaded_balls_when_closed_for_day() -> void:
	assert_eq(PostSessionRewards.count_served(24.0 * 60.0 * MINUTE, LOADED_BALLS), LOADED_BALLS)
