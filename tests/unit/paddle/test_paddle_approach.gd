extends GutTest

const REACTION_FRAMES := 3


func test_reacts_to_first_target_at_once() -> void:
	var approach := PaddleApproach.new(null, REACTION_FRAMES, 0.0)

	assert_eq(approach.react_to(200.0), 200.0)


func test_reacts_to_moved_target_after_reaction_delay() -> void:
	var approach := PaddleApproach.new(null, REACTION_FRAMES, 0.0)
	approach.react_to(200.0)

	var reactions: Array[float] = []

	for frame in REACTION_FRAMES + 1:
		reactions.append(approach.react_to(50.0))

	assert_eq(reactions, [200.0, 200.0, 200.0, 50.0] as Array[float])


func test_keeps_one_aim_error_through_approach() -> void:
	var approach := PaddleApproach.new(null, 1, 10.0)

	assert_eq(approach.react_to(200.0), 210.0)
	assert_eq(approach.react_to(200.0), 210.0)


func test_zero_reaction_delay_reacts_to_every_target_immediately() -> void:
	var approach := PaddleApproach.new(null, 0, 0.0)

	assert_eq(approach.react_to(200.0), 200.0)
	assert_eq(approach.react_to(50.0), 50.0)


func test_approach_claims_low_stance_only_first_time() -> void:
	var approach := PaddleApproach.new(null, REACTION_FRAMES, 0.0)

	assert_true(approach.claim_low_stance())
	assert_false(approach.claim_low_stance())
