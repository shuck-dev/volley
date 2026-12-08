extends GutTest

const CourtScene: PackedScene = preload("res://scenes/court.tscn")
const OldBall: BallDefinition = preload("res://resources/items/old_ball.tres")
const StandardBall: BallDefinition = preload("res://resources/items/standard_ball.tres")


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [OldBall, StandardBall])
	InputTestHelpers.use_real_input(self)


func after_each() -> void:
	await get_tree().process_frame


func test_the_starting_ball_waits_on_the_court_when_a_new_game_opens() -> void:
	ProgressionManager.grant_starting_balls()

	var court: Court = CourtScene.instantiate()
	add_child_autofree(court)

	await wait_physics_frames(2)

	assert_eq(BallManager.get_owned_count(OldBall.key), 1, "the old ball is owned")
	assert_eq(BallManager.get_owned_count(StandardBall.key), 0, "only starting balls are given")
	assert_eq(BallTracker.get_balls().size(), 1, "the old ball is in the venue")
	assert_almost_eq(
		BallTracker.get_balls()[0].global_position,
		court.court_ball_spawn.global_position,
		Vector2.ONE,
		"it rests at the court's ball spawn, ready to serve"
	)


func test_a_cleared_save_is_given_the_starting_ball_again() -> void:
	SaveManager.save_cleared.emit()

	assert_eq(BallManager.get_owned_count(OldBall.key), 1, "the old ball is owned")
	assert_eq(BallManager.get_court_balls().size(), 1, "it is on the court")
