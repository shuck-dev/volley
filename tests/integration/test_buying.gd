extends GutTest

const ShopScene: PackedScene = preload("res://scenes/shop.tscn")
const StandardBall: BallDefinition = preload("res://resources/items/standard_ball.tres")
const SHOP_POSITION: Vector2 = Vector2(1100, 300)
const FIRST_DROP_POSITION: Vector2 = Vector2(100, 50)
const SECOND_DROP_POSITION: Vector2 = Vector2(200, 60)
const STREAM_TIMEOUT_SECONDS: float = 10.0

var _drag: ItemDragController
var _shop: Shop


func before_each() -> void:
	_drag = BallTestHelpers.use_drag_world(self, [StandardBall])

	_shop = ShopScene.instantiate()
	_shop.drag_controller = _drag
	_shop.position = SHOP_POSITION
	add_child_autofree(_shop)

	await get_tree().process_frame


func after_each() -> void:
	await get_tree().process_frame


func test_a_ball_bought_and_dropped_on_the_court_is_owned_and_paid_for() -> void:
	var balance_before: int = EconomyManager.get_soul_balance()
	var price: int = _shelf_item().purchase_price()

	await _buy_and_drop_at(FIRST_DROP_POSITION)

	assert_eq(BallManager.get_owned_count(StandardBall.key), 1)
	assert_eq(EconomyManager.get_soul_balance(), balance_before - price)
	assert_eq(BallTracker.get_balls().size(), 1)


func test_a_second_ball_bought_after_a_restock_joins_the_first_on_the_court() -> void:
	await _buy_and_drop_at(FIRST_DROP_POSITION)

	var first_ball: Ball = BallTracker.get_balls()[0]

	await _click(_shop.restock_button.get_global_rect().get_center())

	await _buy_and_drop_at(SECOND_DROP_POSITION)

	var balls_on_court: Array[Ball] = BallTracker.get_balls().filter(
		func(ball: Ball) -> bool: return BallManager.is_on_court(ball.ball_key)
	)

	assert_eq(BallManager.get_owned_count(StandardBall.key), 2)
	assert_true(is_instance_valid(first_ball), "the second purchase leaves the first ball be")
	assert_eq(balls_on_court.size(), 2)


func test_a_bought_ball_dropped_back_on_the_shop_is_refunded() -> void:
	var balance_before: int = EconomyManager.get_soul_balance()
	var item: ShopItem = _shelf_item()

	await _press_and_hold_until_paid(item)

	await InputTestHelpers.release_at(
		self, InputTestHelpers.screen_position_of(self, SHOP_POSITION)
	)

	var refunded: bool = await wait_until(
		func() -> bool: return EconomyManager.get_soul_balance() == balance_before,
		STREAM_TIMEOUT_SECONDS
	)

	assert_true(refunded, "the price streams back to the counter")
	assert_eq(BallManager.get_owned_count(StandardBall.key), 0)
	assert_true(item.visible, "the ball is back on the shelf")


func test_letting_go_before_the_price_streams_in_calls_the_purchase_off() -> void:
	var balance_before: int = EconomyManager.get_soul_balance()
	var item: ShopItem = _shelf_item()

	await InputTestHelpers.press_at(
		self, InputTestHelpers.screen_position_of(self, item.global_position)
	)

	await InputTestHelpers.release_at(
		self, InputTestHelpers.screen_position_of(self, item.global_position)
	)

	var refunded: bool = await wait_until(
		func() -> bool: return EconomyManager.get_soul_balance() == balance_before,
		STREAM_TIMEOUT_SECONDS
	)

	assert_true(refunded, "the part-streamed price comes back")
	assert_eq(BallManager.get_owned_count(StandardBall.key), 0)


func _shelf_item() -> ShopItem:
	for child: Node in _shop.shelf.get_children():
		if child is ShopItem:
			return child

	return null


func _press_and_hold_until_paid(item: ShopItem) -> void:
	await InputTestHelpers.press_at(
		self, InputTestHelpers.screen_position_of(self, item.global_position)
	)

	var paid: bool = await wait_for_signal(_drag.pickup_started, STREAM_TIMEOUT_SECONDS)

	assert_true(paid, "precondition: holding the shelf ball pays for it")


func _buy_and_drop_at(court_position: Vector2) -> void:
	await _press_and_hold_until_paid(_shelf_item())

	await InputTestHelpers.release_at(
		self, InputTestHelpers.screen_position_of(self, court_position)
	)


func _click(world_position: Vector2) -> void:
	var screen_position: Vector2 = InputTestHelpers.screen_position_of(self, world_position)

	await InputTestHelpers.press_at(self, screen_position)

	await InputTestHelpers.release_at(self, screen_position)
