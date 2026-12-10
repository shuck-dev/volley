extends GutTest

const CourtScene: PackedScene = preload("res://scenes/court.tscn")
const StandardBall: BallDefinition = preload("res://resources/items/standard_ball.tres")
const FLOOR_SPOT := Vector2(400.0, 385.0)

var _ball_key: String


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [StandardBall])

	_ball_key = BallManager.take(StandardBall.key)

	BallManager.mark_loose_in_venue(_ball_key, FLOOR_SPOT)


func after_each() -> void:
	await get_tree().process_frame


func test_without_the_dog_a_ball_left_on_the_floor_stays_there() -> void:
	await _start_session()

	var ball: Ball = BallTracker.get_ball_for_key(_ball_key)

	assert_not_null(ball)
	assert_almost_eq(ball.global_position.x, FLOOR_SPOT.x, 1.0, "it settles where it was left")


func test_with_the_dog_and_a_feeder_a_floor_ball_starts_in_the_feeder() -> void:
	SaveManager.catalogue.record_bought(CatalogueManager.FETCHER_DOG_KEY)
	SaveManager.catalogue.record_bought(CatalogueManager.FEEDER_KEY)

	await _start_session()

	assert_eq(BallManager.get_placement(_ball_key), Placement.Location.IN_FEEDER)
	assert_null(BallTracker.get_ball_for_key(_ball_key))


func test_with_the_dog_and_no_feeder_a_floor_ball_starts_next_to_sam() -> void:
	SaveManager.catalogue.record_bought(CatalogueManager.FETCHER_DOG_KEY)

	var court: Court = await _start_session()
	var ball: Ball = BallTracker.get_ball_for_key(_ball_key)

	assert_not_null(ball)
	assert_almost_eq(ball.global_position, court.court_ball_spawn.global_position, Vector2.ONE)


func _start_session() -> Court:
	var court: Court = CourtScene.instantiate()

	add_child_autofree(court)

	await wait_physics_frames(2)

	return court
