extends GutTest

const PERSONAL_BEST := 100


func test_volley_has_hits_left_up_to_personal_best() -> void:
	var volley_count := 30

	assert_eq(PostSessionRewards.hits_left(PERSONAL_BEST, volley_count), 70)


func test_volley_has_personal_best_hits_left_when_at_personal_best() -> void:
	assert_eq(PostSessionRewards.hits_left(PERSONAL_BEST, PERSONAL_BEST), PERSONAL_BEST)
