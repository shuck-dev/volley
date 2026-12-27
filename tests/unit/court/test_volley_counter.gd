extends GutTest


func test_counter_leaves_out_volleys_played_before_it_is_bought() -> void:
	var shown_when_bought: int = VolleyCounter.next_shown(0, 5, false)
	var shown_after_next_volley: int = VolleyCounter.next_shown(shown_when_bought, 6, true)

	assert_eq(shown_when_bought, 0)
	assert_eq(shown_after_next_volley, 1)


func test_counter_returns_to_zero_when_rally_ends() -> void:
	var shown: int = VolleyCounter.next_shown(3, 0, true)

	assert_eq(shown, 0)
