extends GutTest

const ShopItemScene: PackedScene = preload("res://scenes/shop_item.tscn")
const StandardBall: BallDefinition = preload("res://resources/items/standard_ball.tres")

var _drag: ItemDragController
var _item: ShopItem


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [StandardBall])
	DragTestHelpers.use_real_input(self)

	_drag = ItemDragController.new()
	add_child_autofree(_drag)

	BallTestHelpers.make_drop_targets(self)

	_item = ShopItemScene.instantiate()
	_item.drag_controller = _drag
	add_child_autofree(_item)
	_item.configure(StandardBall)


func after_each() -> void:
	await get_tree().process_frame


## A purchase is paid for, carried, then dropped on the court like any held ball.
func _buy_and_release(court_position: Vector2) -> void:
	await DragTestHelpers.press_at(self, Vector2(1200, 900))

	assert_true(_item.accept_payment(), "a paid-for ball should be handed to the drag controller")

	await DragTestHelpers.release_at(self, court_position)

	_item.complete_purchase()


func test_second_purchase_released_on_court_spawns_a_second_distinct_ball() -> void:
	await _buy_and_release(Vector2(100, 50))

	var first_balls: Array[Ball] = BallTracker.get_balls()

	assert_eq(first_balls.size(), 1)

	var first_ball: Ball = first_balls[0]

	await _buy_and_release(Vector2(200, 60))

	assert_eq(BallManager.get_owned_count(StandardBall.key), 2)

	assert_true(
		is_instance_valid(first_ball),
		"the first purchased ball should not be replaced or freed by the second purchase",
	)

	assert_lt(
		first_ball.global_position.distance_to(Vector2(100, 50)),
		10.0,
		"the second purchase must not move the first ball",
	)

	var balls_on_court: int = 0

	for ball: Ball in BallTracker.get_balls():
		if BallManager.is_on_court(ball.ball_key):
			balls_on_court += 1

	assert_eq(balls_on_court, 2, "both purchased balls should be distinct and both on the court")


func test_taking_a_purchase_back_leaves_the_ball_unowned() -> void:
	assert_true(_item.accept_payment())
	assert_eq(BallManager.get_owned_count(StandardBall.key), 1)

	_item.take_back()

	assert_eq(BallManager.get_owned_count(StandardBall.key), 0)
	assert_true(_item.visible, "a ball handed back returns to the shelf")
