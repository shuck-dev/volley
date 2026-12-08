extends GutTest


func test_starting_balls_are_left_out_of_the_offering() -> void:
	var starting: BallDefinition = _ball("old_ball", true)
	var bought: BallDefinition = _ball("standard_ball", false)

	assert_eq(
		ShopShelf.sellable([starting, bought] as Array[BallDefinition]),
		[bought] as Array[BallDefinition]
	)


func test_every_ball_is_sellable_when_none_is_a_starting_ball() -> void:
	var balls: Array[BallDefinition] = [_ball("standard_ball", false), _ball("goop", false)]

	assert_eq(ShopShelf.sellable(balls), balls)


func test_nothing_is_sellable_when_every_ball_is_a_starting_ball() -> void:
	var balls: Array[BallDefinition] = [_ball("old_ball", true)]

	assert_true(ShopShelf.sellable(balls).is_empty())


func test_the_real_old_ball_is_never_sellable() -> void:
	var old_ball: BallDefinition = load("res://resources/items/old_ball.tres")

	assert_false(ShopShelf.sellable([old_ball] as Array[BallDefinition]).has(old_ball))


func _ball(key: String, is_starting_ball: bool) -> BallDefinition:
	var definition := BallDefinition.new()
	definition.key = key
	definition.is_starting_ball = is_starting_ball

	return definition
