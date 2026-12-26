extends GutTest


func test_approach_claims_low_stance_only_first_time() -> void:
	var approach := PaddleApproach.new(null)

	assert_true(approach.claim_low_stance())
	assert_false(approach.claim_low_stance())
