extends GutTest

const OWNED := true
const NOT_OWNED := false


func test_counter_leaves_out_volleys_played_before_it_is_bought() -> void:
	var volley_count_when_bought := 5
	var volley_count_after_next_volley := 6

	var shown_when_bought: int = VolleyCounter.next_shown_count(
		0, volley_count_when_bought, NOT_OWNED
	)

	var shown_after_next_volley: int = VolleyCounter.next_shown_count(
		shown_when_bought, volley_count_after_next_volley, OWNED
	)

	assert_eq(shown_when_bought, 0)
	assert_eq(shown_after_next_volley, 1)


func test_counter_returns_to_zero_when_rally_ends() -> void:
	var shown_count := 3
	var volley_count_after_miss := 0

	var shown_after_miss: int = VolleyCounter.next_shown_count(
		shown_count, volley_count_after_miss, OWNED
	)

	assert_eq(shown_after_miss, 0)
