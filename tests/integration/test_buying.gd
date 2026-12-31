extends GutTest

const StandardBall: BallDefinition = preload("res://resources/items/standard_ball.tres")
const FIRST_DROP_OFFSET: Vector2 = Vector2(100, 50)
const SECOND_DROP_OFFSET: Vector2 = Vector2(200, 60)

# The ball is released a frame before it is read, so gravity has already moved it a little.
const LANDING_TOLERANCE: Vector2 = Vector2(5, 5)

# Slots are laid out on whole pixels, so a slot that moved is off by more than a pixel.
const SLOT_TOLERANCE: Vector2 = Vector2(1, 1)
const STREAM_TIMEOUT_SECONDS: float = 10.0
const UI_TIMEOUT_SECONDS: float = 2.0

var _venue: Venue
var _court: Court
var _drag: ItemDragController
var _shop: Shop
var _starting_balance: int


func before_each() -> void:
	var second_ball: BallDefinition = BallTestHelpers.make_ball_item("ball_beta")
	second_ball.description = "A second ball for sale."

	VenueTestHelpers.prepare_world(self, [StandardBall, second_ball])
	VenueTestHelpers.unlock_shop()
	VenueTestHelpers.own_upgrades([UpgradeManager.SHOP_COPIES_KEY])

	_venue = await VenueTestHelpers.open_venue(self)
	_court = VenueTestHelpers.find_in_venue(_venue, "Court")
	_drag = VenueTestHelpers.find_in_venue(_venue, "ItemDragController")
	_shop = _venue.shop

	watch_signals(_drag)

	assert_false(_shop.shelf.visible, "precondition: the table starts pushed back")

	var opened: bool = await VenueTestHelpers.click_until(
		self,
		_shop.shop_button,
		func() -> bool:
			return get_viewport().get_visible_rect().encloses(_shop.table.get_global_rect()),
		UI_TIMEOUT_SECONDS
	)

	assert_true(opened, "precondition: the shop button pulls the table fully on screen")

	_starting_balance = EconomyManager.get_soul_balance()


func after_each() -> void:
	await get_tree().process_frame


func test_buy_ball_and_drop_it_on_court() -> void:
	var item: ShopItem = _shelf_item()
	var price: int = item.purchase_price()
	var slots_before: Dictionary = _slot_positions_in_shop()

	InputTestHelpers.move_to(_screen_position_of_item(item))

	var described: bool = await wait_until(
		func() -> bool: return _shop.banner.text == item.ball_definition.description,
		UI_TIMEOUT_SECONDS
	)

	assert_true(described, "hovering a ball describes it")

	var drop_position: Vector2 = _court_position(FIRST_DROP_OFFSET)
	var ball_key: String = await _buy_and_drop_at(drop_position)
	var landed: Ball = await _wait_for_ball(ball_key)

	assert_not_null(landed, "the bought ball is on the court")
	assert_almost_eq(
		landed.global_position, drop_position, LANDING_TOLERANCE, "where it was dropped"
	)
	assert_eq(EconomyManager.get_soul_balance(), _starting_balance - price)
	assert_eq(SaveManager.economy.soul_balance, _starting_balance - price, "the soul is spent")
	assert_null(item.ball_slot.icon.texture, "the bought ball's slot hides it")
	assert_false(item.price_label.visible, "the bought ball's price tag is hidden")

	var slots_after: Dictionary = _slot_positions_in_shop()

	assert_eq(slots_after.size(), slots_before.size() - 1, "exactly the bought slot left the stock")

	for unsold: ShopItem in slots_after:
		assert_almost_eq(
			slots_after[unsold],
			slots_before[unsold],
			SLOT_TOLERANCE,
			"%s holds its place in the shop" % unsold.name
		)

	InputTestHelpers.move_to(InputTestHelpers.PARK_POSITION)

	await get_tree().process_frame

	InputTestHelpers.move_to(_screen_position_of_item(item))

	await get_tree().process_frame

	assert_false(_shop.poster.visible, "the emptied slot describes nothing")


func test_buy_two_balls_and_drop_both_on_court() -> void:
	var first_item: ShopItem = _shelf_item()
	var first_price: int = first_item.purchase_price()
	var first_key: String = await _buy_and_drop_at(_court_position(FIRST_DROP_OFFSET))

	assert_not_null(await _wait_for_ball(first_key), "the first ball is on the court")

	var second_item: ShopItem = _shelf_item()
	var second_price: int = second_item.purchase_price()
	var second_position: Vector2 = _court_position(SECOND_DROP_OFFSET)
	var second_key: String = await _buy_and_drop_at(second_position)
	var second_ball: Ball = await _wait_for_ball(second_key)

	assert_ne(second_item, first_item, "the second ball came off a different slot")
	assert_not_null(second_ball, "the second ball is on the court")
	assert_almost_eq(second_ball.global_position, second_position, LANDING_TOLERANCE)
	assert_not_null(BallTracker.get_ball_for_key(first_key), "the first ball stays on the court")
	assert_eq(EconomyManager.get_soul_balance(), _starting_balance - first_price - second_price)


func test_restock_shelf_and_buy_ball() -> void:
	var first_key: String = await _buy_and_drop_at(_court_position(FIRST_DROP_OFFSET))

	assert_not_null(await _wait_for_ball(first_key), "the first ball is on the court")

	var balance_before_first_restock: int = EconomyManager.get_soul_balance()

	await _press_restock()

	var refilled: bool = await wait_until(
		func() -> bool: return _stocked_count() == 2, UI_TIMEOUT_SECONDS
	)

	assert_true(refilled, "the restock refills the emptied slot")
	assert_eq(EconomyManager.get_soul_balance(), balance_before_first_restock, "the first is free")

	var item: ShopItem = _shelf_item()
	var item_key: String = item.ball_definition.key
	var owned_before: int = BallManager.get_owned_count(item_key)
	var second_key: String = await _buy_and_drop_at(_court_position(SECOND_DROP_OFFSET))

	assert_not_null(await _wait_for_ball(second_key), "the restocked ball is on the court")
	assert_eq(BallManager.get_owned_count(item_key), owned_before + 1, "the ball is owned")

	var balance_before_second_restock: int = EconomyManager.get_soul_balance()

	var restock_cost: int = maxi(
		1, ceili(_shop.shelf.total_base_cost() * _shop.restock_cost_multiplier)
	)

	await _press_restock()

	var charged: bool = await wait_until(
		func() -> bool:
			return EconomyManager.get_soul_balance() == balance_before_second_restock - restock_cost,
		UI_TIMEOUT_SECONDS
	)

	assert_true(charged, "the second restock costs soul")


func test_let_go_before_paying_and_get_soul_back() -> void:
	var item: ShopItem = _shelf_item()

	await _press_item(item)

	var paying: bool = await wait_until(
		func() -> bool: return EconomyManager.get_soul_balance() < _starting_balance,
		STREAM_TIMEOUT_SECONDS
	)

	assert_true(paying, "precondition: part of the price has streamed out")

	await InputTestHelpers.release_at(self, _screen_position_of_item(item))

	var refunded: bool = await wait_until(
		func() -> bool: return EconomyManager.get_soul_balance() == _starting_balance,
		STREAM_TIMEOUT_SECONDS
	)

	assert_true(refunded, "the part-streamed price comes back")
	assert_true(item.price_label.visible, "the ball is back on sale with its price tag")
	assert_eq(BallTracker.count_balls_in_play(), 0, "no ball reaches the court")


func _stocked_items() -> Array[ShopItem]:
	var stocked: Array[ShopItem] = []

	for child: Node in _shop.shelf.get_children():
		if child is ShopItem and child.ball_definition != null:
			stocked.append(child)

	return stocked


func _shelf_item() -> ShopItem:
	var stocked: Array[ShopItem] = _stocked_items()

	return null if stocked.is_empty() else stocked[0]


# Measured from the shop, which slides beside the balance button as the balance changes width.
func _slot_positions_in_shop() -> Dictionary:
	var positions: Dictionary = {}

	for item: ShopItem in _stocked_items():
		positions[item] = item.get_global_rect().position - _shop.global_position

	return positions


func _stocked_count() -> int:
	return _stocked_items().size()


func _screen_position_of_item(item: ShopItem) -> Vector2:
	return item.ball_slot.get_global_rect().get_center()


func _court_position(offset: Vector2) -> Vector2:
	return _court.global_position + offset


func _press_item(item: ShopItem) -> void:
	await InputTestHelpers.press_at(self, _screen_position_of_item(item))


func _buy_and_drop_at(world_position: Vector2) -> String:
	var item: ShopItem = _shelf_item()
	var pickups_before: int = get_signal_emit_count(_drag, "pickup_started")

	await _press_item(item)

	var paid: bool = await wait_until(
		func() -> bool: return get_signal_emit_count(_drag, "pickup_started") > pickups_before,
		STREAM_TIMEOUT_SECONDS
	)

	assert_true(paid, "precondition: holding the shelf ball pays for it")

	var ball_key: String = get_signal_parameters(_drag, "pickup_started")[0]

	await InputTestHelpers.release_at(
		self, InputTestHelpers.screen_position_of(self, world_position)
	)

	return ball_key


func _press_restock() -> void:
	await InputTestHelpers.click_at(self, _shop.restock_button.get_global_rect().get_center())


func _wait_for_ball(ball_key: String) -> Ball:
	await wait_until(
		func() -> bool: return BallTracker.get_ball_for_key(ball_key) != null, UI_TIMEOUT_SECONDS
	)

	return BallTracker.get_ball_for_key(ball_key)
