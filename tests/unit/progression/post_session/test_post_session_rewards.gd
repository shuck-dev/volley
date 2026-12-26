extends GutTest


func test_volley_has_hits_left_up_to_personal_best() -> void:
	assert_eq(PostSessionRewards.hits_left(100, 30), 70)


func test_volley_starts_again_when_at_personal_best() -> void:
	assert_eq(PostSessionRewards.hits_left(100, 100), 100)
