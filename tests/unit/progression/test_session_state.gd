extends GutTest


func test_session_survives_save_text() -> void:
	var session := SessionState.new()
	session.saved_at = 1700000000.0
	session.autoplay_enabled = true
	session.balls_in_play = 2

	var saved: Dictionary = JSON.parse_string(JSON.stringify(session.to_save_dict()))
	var restored := SessionState.new()
	restored.apply_save_dict(saved)

	assert_eq(restored.saved_at, 1700000000.0)
	assert_true(restored.autoplay_enabled)
	assert_eq(restored.balls_in_play, 2)


func test_session_is_empty_when_save_has_no_session() -> void:
	var session := SessionState.new()

	session.apply_save_dict({})

	assert_false(session.autoplay_enabled)
	assert_eq(session.balls_in_play, 0)
