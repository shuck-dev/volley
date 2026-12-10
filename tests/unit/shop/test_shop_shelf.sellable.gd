extends GutTest


func test_starting_balls_are_left_out_of_the_offering() -> void:
	var starting: BallDefinition = _ball("old_ball", true)
	var bought: BallDefinition = _ball("standard_ball", false)

	assert_eq(
		ShopShelf.sellable([starting, bought] as Array[BallDefinition]),
		[bought] as Array[BallDefinition]
	)


func test_the_real_old_ball_is_never_sellable() -> void:
	var old_ball: BallDefinition = load("res://resources/items/old_ball.tres")

	assert_false(ShopShelf.sellable([old_ball] as Array[BallDefinition]).has(old_ball))


func _ball(key: String, is_starting_ball: bool) -> BallDefinition:
	var definition := BallDefinition.new()
	definition.key = key
	definition.is_starting_ball = is_starting_ball

	return definition
