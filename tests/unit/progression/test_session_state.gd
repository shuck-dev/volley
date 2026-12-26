extends GutTest


func test_session_restores_rally_from_save_text() -> void:
	var stats := BaseBallStats.new()
	var rally := BallRally.new(stats, GameRules.SPEED_TIERS)
	rally.pace.speed = rally.pace.tier_ceiling
	rally.hit(0.0)
	rally.pay_out(0.0)
	rally.hit(0.0)

	var session := SessionState.new()
	session.autoplay_enabled = true
	session.has_partner = true
	session.volley_count = 2
	session.saved_at = 1700000000.0
	session.flight_distance = 1300.0
	session.serve_interval = 60.0
	session.seconds_to_serve = 12.5
	session.rallies = {"old_ball": rally.to_save_dict()}

	var saved: Dictionary = JSON.parse_string(JSON.stringify(session.to_save_dict()))
	var restored := SessionState.new()
	restored.apply_save_dict(saved)

	var restored_rally := BallRally.new(stats, GameRules.SPEED_TIERS)
	restored_rally.apply_save_dict(restored.rallies["old_ball"])

	assert_true(restored.autoplay_enabled)
	assert_true(restored.has_partner)
	assert_eq(restored.volley_count, 2)
	assert_eq(restored.saved_at, 1700000000.0)
	assert_eq(restored.flight_distance, 1300.0)
	assert_eq(restored.serve_interval, 60.0)
	assert_eq(restored.seconds_to_serve, 12.5)
	assert_eq(restored_rally.soul_multiplier, 2.0)
	assert_eq(restored_rally.accumulated_soul, 2.0)
	assert_eq(restored_rally.pace.current_tier, 1)
	assert_almost_eq(restored_rally.pace.speed, rally.pace.speed, 0.01)


func test_session_is_empty_when_save_has_no_session() -> void:
	var session := SessionState.new()

	session.apply_save_dict({})

	assert_false(session.autoplay_enabled)
	assert_eq(session.rallies.size(), 0)
