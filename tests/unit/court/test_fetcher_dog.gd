extends GutTest

const DROP_OFF := Vector2(-865.0, 385.0)
const CLEARANCE: float = 80.0


func test_the_dog_picks_the_ball_nearest_along_the_floor() -> void:
	var balls: Array[Vector2] = [
		Vector2(600.0, 385.0), Vector2(150.0, 385.0), Vector2(-300.0, 385.0)
	]

	assert_eq(FetcherDog.nearest_fetchable(100.0, balls, DROP_OFF, CLEARANCE), 1)


func test_a_ball_already_at_the_drop_off_is_left_alone() -> void:
	var balls: Array[Vector2] = [DROP_OFF + Vector2(20.0, 0.0), Vector2(400.0, 385.0)]

	assert_eq(FetcherDog.nearest_fetchable(-800.0, balls, DROP_OFF, CLEARANCE), 1)


func test_no_fetchable_ball_returns_none() -> void:
	var balls: Array[Vector2] = [DROP_OFF]

	assert_eq(FetcherDog.nearest_fetchable(0.0, balls, DROP_OFF, CLEARANCE), -1)
	assert_eq(FetcherDog.nearest_fetchable(0.0, [] as Array[Vector2], DROP_OFF, CLEARANCE), -1)


func test_a_ball_stacked_high_above_the_drop_off_is_still_left_alone() -> void:
	var balls: Array[Vector2] = [DROP_OFF + Vector2(0.0, -120.0)]

	assert_eq(FetcherDog.nearest_fetchable(0.0, balls, DROP_OFF, CLEARANCE), -1)


func test_the_catalogue_keys_name_their_definitions() -> void:
	var feeder: CatalogueItemDefinition = load("res://resources/catalogue/feeder.tres")
	var dog: CatalogueItemDefinition = load("res://resources/catalogue/fetcher_dog.tres")

	assert_eq(feeder.key, CatalogueManager.FEEDER_KEY)
	assert_eq(dog.key, CatalogueManager.FETCHER_DOG_KEY)
