extends GutTest

const ShopScene: PackedScene = preload("res://scenes/shop/shop.tscn")
const ShopButtonScene: PackedScene = preload("res://scenes/shop/shop_button.tscn")
const CatalogueMenuScene: PackedScene = preload("res://scenes/shop/catalogue/catalogue_menu.tscn")
const StandardBall: BallDefinition = preload("res://resources/items/standard_ball.tres")
const FIRST_DROP_POSITION: Vector2 = Vector2(100, 50)
const SECOND_DROP_POSITION: Vector2 = Vector2(200, 60)
const STREAM_TIMEOUT_SECONDS: float = 10.0

var _drag: ItemDragController
var _shop: Shop
var _starting_balance: int


func before_each() -> void:
	_drag = BallTestHelpers.use_drag_world(self, [StandardBall])
	watch_signals(_drag)

	# On its own CanvasLayer as in the venue, so its controls sit in screen space.
	var interface_layer := CanvasLayer.new()

	var catalogue_menu: CatalogueMenu = CatalogueMenuScene.instantiate()

	var beside := Control.new()
	beside.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)

	var shop_button: ShopButton = ShopButtonScene.instantiate()

	_shop = ShopScene.instantiate()
	_shop.shop_button = shop_button
	_shop.beside = beside
	_shop.drag_controller = _drag
	_shop.catalogue_menu = catalogue_menu
	_shop.slide_seconds = 0.0

	interface_layer.add_child(beside)
	interface_layer.add_child(shop_button)
	interface_layer.add_child(_shop)
	interface_layer.add_child(catalogue_menu)

	add_child_autofree(interface_layer)

	await wait_physics_frames(2)

	assert_false(_shop.shelf.visible, "precondition: the table starts pushed back")

	await InputTestHelpers.click_at(self, _shop.shop_button.get_global_rect().get_center())

	await wait_physics_frames(2)

	assert_true(
		get_viewport().get_visible_rect().encloses(_shop.table.get_global_rect()),
		"precondition: the shop button pulls the table fully on screen"
	)

	_starting_balance = EconomyManager.get_soul_balance()


func after_each() -> void:
	await get_tree().process_frame


func test_a_ball_bought_and_dropped_on_the_court_is_owned_and_paid_for() -> void:
	var item: ShopItem = _shelf_item()
	var price: int = item.purchase_price()
	var row_before: Array[Rect2] = _shelf_rects()

	InputTestHelpers.move_to(_screen_position_of_item(item))

	await wait_physics_frames(2)

	assert_eq(_shop.banner.text, item.ball_definition.description, "hovering a ball describes it")
	assert_true(
		_shop.poster.visible and not _shop.restock_button.visible,
		"the poster stands in for restock"
	)

	var ball_key: String = await _buy_and_drop_at(FIRST_DROP_POSITION)

	assert_eq(BallManager.get_owned_count(StandardBall.key), 1)
	assert_true(BallManager.is_on_court(ball_key))
	assert_eq(EconomyManager.get_soul_balance(), _starting_balance - price)

	await wait_physics_frames(2)

	assert_eq(_shelf_rects(), row_before, "the row stands where it was")
	assert_null(item.ball_slot.icon.texture, "the bought ball's slot hides it")
	assert_false(item.price_label.visible, "the bought ball's price tag is hidden")

	InputTestHelpers.move_to(_screen_position_of_item(item))

	await wait_physics_frames(2)

	assert_false(_shop.poster.visible, "the emptied slot describes nothing")


func test_a_second_ball_bought_after_a_restock_joins_the_first_on_the_court() -> void:
	var first_key: String = await _buy_and_drop_at(FIRST_DROP_POSITION)
	var first_ball: Ball = BallTracker.get_ball_for_key(first_key)

	await InputTestHelpers.click_at(self, _shop.restock_button.get_global_rect().get_center())

	var second_key: String = await _buy_and_drop_at(SECOND_DROP_POSITION)

	assert_ne(second_key, first_key)
	assert_true(BallManager.is_on_court(first_key))
	assert_true(BallManager.is_on_court(second_key))
	assert_same(BallTracker.get_ball_for_key(first_key), first_ball)
	assert_ne(first_ball.global_position, SECOND_DROP_POSITION)


func test_a_bought_ball_dropped_on_the_shop_is_not_refunded() -> void:
	var item: ShopItem = _shelf_item()
	var price: int = item.purchase_price()
	var shelf_screen_position: Vector2 = _screen_position_of_item(item)

	await _press_and_hold_until_paid(item)

	await InputTestHelpers.release_at(self, shelf_screen_position)

	await wait_for_signal(_drag.drop_completed, STREAM_TIMEOUT_SECONDS)

	await wait_physics_frames(30)

	assert_signal_emitted(_drag, "drop_completed")
	assert_eq(BallManager.get_owned_count(StandardBall.key), 1)
	assert_eq(EconomyManager.get_soul_balance(), _starting_balance - price)


func test_letting_go_before_the_price_streams_in_calls_the_purchase_off() -> void:
	var item: ShopItem = _shelf_item()

	await _press_item(item)

	var paying: bool = await wait_until(
		func() -> bool: return EconomyManager.get_soul_balance() < _starting_balance,
		STREAM_TIMEOUT_SECONDS
	)

	assert_true(paying, "precondition: part of the price has streamed out")

	await InputTestHelpers.release_at(self, _screen_position_of_item(item))

	assert_true(await _wait_for_balance(_starting_balance), "the part-streamed price comes back")
	assert_signal_not_emitted(_drag, "pickup_started")
	assert_eq(BallManager.get_owned_count(StandardBall.key), 0)
	assert_eq(item.get_parent(), _shop.shelf, "the ball stays on the shelf")


func _shelf_item() -> ShopItem:
	for child: Node in _shop.shelf.get_children():
		if child is ShopItem and child.ball_definition != null:
			return child

	return null


func _shelf_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []

	for child: Node in _shop.shelf.get_children():
		if child is ShopItem:
			rects.append(child.get_global_rect())

	return rects


func _screen_position_of_item(item: ShopItem) -> Vector2:
	return item.ball_slot.get_global_rect().get_center()


func _press_item(item: ShopItem) -> void:
	await InputTestHelpers.press_at(self, _screen_position_of_item(item))


func _press_and_hold_until_paid(item: ShopItem) -> void:
	var pickups_before: int = get_signal_emit_count(_drag, "pickup_started")

	await _press_item(item)

	var paid: bool = await wait_until(
		func() -> bool: return get_signal_emit_count(_drag, "pickup_started") > pickups_before,
		STREAM_TIMEOUT_SECONDS
	)

	assert_true(paid, "precondition: holding the shelf ball pays for it")
	assert_false(item.price_label.visible, "the carried ball's price tag hides with it")


func _buy_and_drop_at(court_position: Vector2) -> String:
	await _press_and_hold_until_paid(_shelf_item())

	var ball_key: String = get_signal_parameters(_drag, "pickup_started")[0]

	await InputTestHelpers.release_at(
		self, InputTestHelpers.screen_position_of(self, court_position)
	)

	return ball_key


func _wait_for_balance(expected: int) -> bool:
	return await wait_until(
		func() -> bool: return EconomyManager.get_soul_balance() == expected, STREAM_TIMEOUT_SECONDS
	)
