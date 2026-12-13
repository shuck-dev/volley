extends GutTest


func test_sellable_excludes_starting_balls() -> void:
	var starting: BallDefinition = _ball("old_ball", true)
	var bought: BallDefinition = _ball("standard_ball", false)

	assert_eq(
		ShopShelf.sellable([starting, bought] as Array[BallDefinition], {}, 0),
		[bought] as Array[BallDefinition]
	)


func test_sellable_excludes_old_ball_when_extra_copies_allowed() -> void:
	var old_ball: BallDefinition = load("res://resources/items/old_ball.tres")

	assert_false(ShopShelf.sellable([old_ball] as Array[BallDefinition], {}, 3).has(old_ball))


func test_sellable_excludes_owned_ball_when_no_extra_copies_allowed() -> void:
	var owned: BallDefinition = _ball("standard_ball", false)
	var unowned: BallDefinition = _ball("ball_beta", false)

	assert_eq(
		ShopShelf.sellable(
			[owned, unowned] as Array[BallDefinition],
			{"standard_ball": 1} as Dictionary[String, int],
			0
		),
		[unowned] as Array[BallDefinition]
	)


func test_sellable_excludes_ball_once_owned_count_exceeds_extra_copies() -> void:
	var ball: BallDefinition = _ball("standard_ball", false)
	var definitions: Array[BallDefinition] = [ball]

	assert_true(
		(
			ShopShelf
			. sellable(definitions, {"standard_ball": 2} as Dictionary[String, int], 1)
			. is_empty()
		)
	)
	assert_eq(
		ShopShelf.sellable(definitions, {"standard_ball": 1} as Dictionary[String, int], 1),
		definitions
	)


func _ball(key: String, is_starting_ball: bool) -> BallDefinition:
	var definition := BallDefinition.new()
	definition.key = key
	definition.is_starting_ball = is_starting_ball

	return definition
