extends GutTest

const UI_TIMEOUT_SECONDS: float = 2.0
const COURT_OFFSET: Vector2 = Vector2(50, -25)
const LANDING_TOLERANCE: Vector2 = Vector2(5, 5)
const SAM_DRAG_OFFSET: Vector2 = Vector2(0, -120)
const SAM_POSITION_TOLERANCE: float = 1.0

# Enough frames for Sam to walk the drag offset at base speed, with room to settle.
const SAM_DRAG_FRAMES: int = 120


func after_each() -> void:
	await get_tree().process_frame


func test_tap_opens_and_closes_shop() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	VenueTestHelpers.unlock_shop()

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var shop: Shop = VenueTestHelpers.find_in_venue(venue, "Shop")
	var shop_button: Button = VenueTestHelpers.find_in_venue(venue, "ShopButton")
	var button_centre: Vector2 = shop_button.get_global_rect().get_center()

	await InputTestHelpers.tap_at(self, button_centre)

	var opened: bool = await wait_until(
		func() -> bool:
			return get_viewport().get_visible_rect().encloses(shop.table.get_global_rect()),
		UI_TIMEOUT_SECONDS
	)

	assert_true(opened, "the shop table opens on tap")

	await InputTestHelpers.tap_at(self, button_centre)

	var closed: bool = await wait_until(
		func() -> bool:
			return not get_viewport().get_visible_rect().intersects(shop.table.get_global_rect()),
		UI_TIMEOUT_SECONDS
	)

	assert_true(closed, "the shop table closes on tap")


func test_tap_opens_and_closes_upgrade_board() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var menu: UpgradeMenu = VenueTestHelpers.find_in_venue(venue, "UpgradeMenu")
	var open_button: Button = VenueTestHelpers.find_in_venue(venue, "UpgradesButton")

	await InputTestHelpers.tap_at(self, open_button.get_global_rect().get_center())

	assert_true(menu.screen.visible, "the upgrade board opens on tap")

	await InputTestHelpers.tap_at(self, menu.close_button.get_global_rect().get_center())

	assert_false(menu.screen.visible, "the upgrade board closes on tap")


func test_tap_buys_upgrade() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	_own_path_to(UpgradeManager.FEEDER_KEY)

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var open_button: Button = VenueTestHelpers.find_in_venue(venue, "UpgradesButton")

	await InputTestHelpers.tap_at(self, open_button.get_global_rect().get_center())

	var feeder_node: UpgradeNode = VenueTestHelpers.find_in_venue(venue, "FeederNode")
	var balance_before: int = EconomyManager.get_soul_balance()
	var price: int = feeder_node.upgrade.get_next_cost_at(0)

	var hover_card: UpgradeHoverCard = VenueTestHelpers.find_in_venue(venue, "HoverCard")

	await InputTestHelpers.tap_at(self, feeder_node.face.get_global_rect().get_center())

	assert_true(hover_card.visible, "the first tap shows the upgrade's card")
	assert_eq(UpgradeManager.get_level(UpgradeManager.FEEDER_KEY), 0, "the first tap buys nothing")
	assert_eq(EconomyManager.get_soul_balance(), balance_before)

	var helping_hand_node: UpgradeNode = VenueTestHelpers.find_in_venue(venue, "HelpingHandNode")

	await InputTestHelpers.tap_at(self, helping_hand_node.face.get_global_rect().get_center())

	await InputTestHelpers.tap_at(self, feeder_node.face.get_global_rect().get_center())

	assert_true(hover_card.visible, "a tap back from another upgrade shows the card again")
	assert_eq(UpgradeManager.get_level(UpgradeManager.FEEDER_KEY), 0, "the tap back buys nothing")

	await InputTestHelpers.tap_at(self, feeder_node.face.get_global_rect().get_center())

	assert_eq(UpgradeManager.get_level(UpgradeManager.FEEDER_KEY), 1, "the next tap buys")
	assert_eq(EconomyManager.get_soul_balance(), balance_before - price)


func test_tap_opens_and_closes_settings() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var menu: SettingsMenu = VenueTestHelpers.find_in_venue(venue, "SettingsMenu")
	var cog_centre: Vector2 = menu.cog_button.get_global_rect().get_center()

	await InputTestHelpers.tap_at(self, cog_centre)

	assert_true(menu.panel.visible, "the settings panel opens on tap")

	await InputTestHelpers.tap_at(self, cog_centre)

	assert_false(menu.panel.visible, "the settings panel closes on tap")


func test_tap_turns_feeder_knob() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	VenueTestHelpers.own_upgrades([UpgradeManager.FEEDER_KEY] as Array[StringName])

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var placer: VenueItemPlacer = VenueTestHelpers.find_in_venue(venue, "VenueItems")
	var feeder: Feeder = placer.find_placed(UpgradeManager.FEEDER_KEY) as Feeder
	var notch_before: int = feeder.knob.notch

	feeder.serve_timer.stop()

	await InputTestHelpers.tap_at(
		self, InputTestHelpers.screen_position_of(self, feeder.global_position + Vector2(20, -55))
	)

	assert_eq(feeder.knob.notch, notch_before + 1, "a tap on the feeder body turns the knob")

	var knob_right_half: Vector2 = feeder.knob.to_global(Vector2(feeder.knob.radius / 2.0, 0.0))

	await InputTestHelpers.tap_at(self, InputTestHelpers.screen_position_of(self, knob_right_half))

	assert_eq(feeder.knob.notch, notch_before + 2, "a tap on the open knob turns it")


func test_touch_drag_carries_ball_to_court() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	VenueTestHelpers.own_upgrades([UpgradeManager.PLUCK_KEY] as Array[StringName])

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var court: Court = VenueTestHelpers.find_in_venue(venue, "Court")

	var live_ball: Ball = BallTestHelpers.put_ball_in_play(
		"ball_alpha", court.global_position, Vector2.ZERO
	)

	var ball_key: String = live_ball.ball_key
	var drop_position: Vector2 = court.global_position + COURT_OFFSET

	await InputTestHelpers.touch_drag_ball(
		self, live_ball, InputTestHelpers.screen_position_of(self, drop_position)
	)

	var landed: Ball = BallTracker.get_ball_for_key(ball_key)

	assert_not_null(landed, "the touch drops the ball on the court")
	assert_almost_eq(landed.global_position, drop_position, LANDING_TOLERANCE)


func test_touch_drag_buys_shop_ball_and_drops_it_on_court() -> void:
	var second_ball: BallDefinition = BallTestHelpers.make_ball_item("ball_beta")
	second_ball.description = "A second ball for sale."

	VenueTestHelpers.prepare_world(
		self, [BallTestHelpers.make_ball_item("ball_alpha"), second_ball]
	)

	VenueTestHelpers.unlock_shop()
	VenueTestHelpers.own_upgrades([UpgradeManager.SHOP_COPIES_KEY])

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var shop: Shop = venue.shop
	var court: Court = VenueTestHelpers.find_in_venue(venue, "Court")

	var drag_controller: ItemDragController = VenueTestHelpers.find_in_venue(
		venue, "ItemDragController"
	)

	var item: ShopItem = _first_stocked_item(shop)

	await InputTestHelpers.tap_at(self, shop.shop_button.get_global_rect().get_center())

	var opened: bool = await wait_until(
		func() -> bool:
			return get_viewport().get_visible_rect().encloses(shop.table.get_global_rect()),
		UI_TIMEOUT_SECONDS
	)

	assert_true(opened, "precondition: the tap opens the shop")

	var starting_balance: int = EconomyManager.get_soul_balance()
	var price: int = item.purchase_price()
	var item_screen: Vector2 = item.ball_slot.get_global_rect().get_center()
	var drop_position: Vector2 = court.global_position + COURT_OFFSET
	var drop_screen: Vector2 = InputTestHelpers.screen_position_of(self, drop_position)

	watch_signals(drag_controller)

	await InputTestHelpers.touch_press_at(self, item_screen)

	var paid: bool = await wait_until(
		func() -> bool: return get_signal_emit_count(drag_controller, "pickup_started") > 0,
		UI_TIMEOUT_SECONDS
	)

	assert_true(paid, "holding the shelf ball pays for it")

	var ball_key: String = get_signal_parameters(drag_controller, "pickup_started")[0]

	InputTestHelpers.touch_move_to(drop_screen)

	await get_tree().process_frame

	await InputTestHelpers.touch_release_at(self, drop_screen)

	assert_not_null(BallTracker.get_ball_for_key(ball_key), "the bought ball lands on the court")
	assert_eq(EconomyManager.get_soul_balance(), starting_balance - price)


func test_touch_drag_takes_kit_ball_to_court() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	VenueTestHelpers.own_upgrades(
		[BallKit.KIT_SIZE_UPGRADE, UpgradeManager.PLUCK_KEY] as Array[StringName]
	)

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var court: Court = VenueTestHelpers.find_in_venue(venue, "Court")
	var kit: BallKit = VenueTestHelpers.find_in_venue(venue, "BallKit")

	var ball_world: Vector2 = get_viewport().canvas_transform.affine_inverse() * Vector2(400, 300)

	var live_ball: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", ball_world, Vector2.ZERO)
	var ball_key: String = live_ball.ball_key
	var slot: KitSlot = kit.slot_container.get_child(0)
	var slot_screen: Vector2 = slot.get_global_rect().get_center()
	var drop_position: Vector2 = court.global_position + COURT_OFFSET
	var drop_screen: Vector2 = InputTestHelpers.screen_position_of(self, drop_position)

	await InputTestHelpers.touch_drag_ball(self, live_ball, slot_screen)

	assert_true(BallManager.get_balls_in(Placement.Location.IN_KIT).has(ball_key))

	await InputTestHelpers.touch_drag(self, slot_screen, drop_screen)

	assert_true(BallManager.is_on_court(ball_key))
	assert_not_null(BallTracker.get_ball_for_key(ball_key))


func test_touch_drag_takes_feeder_ball_to_court() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	VenueTestHelpers.own_upgrades(
		[UpgradeManager.FEEDER_KEY, UpgradeManager.PLUCK_KEY] as Array[StringName]
	)

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var court: Court = VenueTestHelpers.find_in_venue(venue, "Court")
	var placer: VenueItemPlacer = VenueTestHelpers.find_in_venue(venue, "VenueItems")
	var feeder: Feeder = placer.find_placed(UpgradeManager.FEEDER_KEY) as Feeder

	var live_ball: Ball = BallTestHelpers.put_ball_in_play(
		"ball_alpha", court.global_position, Vector2.ZERO
	)

	var ball_key: String = live_ball.ball_key

	var hopper_screen: Vector2 = InputTestHelpers.screen_position_of(
		self, feeder.hopper_grab.global_position
	)

	var drop_position: Vector2 = court.global_position + COURT_OFFSET
	var drop_screen: Vector2 = InputTestHelpers.screen_position_of(self, drop_position)

	feeder.serve_timer.stop()

	await InputTestHelpers.touch_drag_ball(self, live_ball, hopper_screen)

	assert_true(BallManager.get_balls_in(Placement.Location.IN_FEEDER).has(ball_key))

	await InputTestHelpers.touch_drag(self, hopper_screen, drop_screen)

	assert_true(BallManager.is_on_court(ball_key))
	assert_not_null(BallTracker.get_ball_for_key(ball_key))


func test_touch_drag_sam_up_and_down() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	VenueTestHelpers.own_upgrades([UpgradeManager.HELPING_HAND_KEY])

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var court: Court = VenueTestHelpers.find_in_venue(venue, "Court")
	var sam: PlayerPaddle = court.player_paddle
	var start_y: float = sam.global_position.y

	await InputTestHelpers.touch_press_at(
		self, InputTestHelpers.screen_position_of(self, sam.global_position)
	)

	InputTestHelpers.touch_move_to(
		InputTestHelpers.screen_position_of(self, sam.global_position + SAM_DRAG_OFFSET)
	)

	await InputTestHelpers.wait_physics_frames(self, SAM_DRAG_FRAMES)

	assert_almost_eq(
		sam.global_position.y,
		start_y + SAM_DRAG_OFFSET.y,
		SAM_POSITION_TOLERANCE,
		"Sam follows the touch up"
	)

	InputTestHelpers.touch_move_to(InputTestHelpers.screen_position_of(self, Vector2(0, start_y)))

	await InputTestHelpers.wait_physics_frames(self, SAM_DRAG_FRAMES)

	assert_almost_eq(
		sam.global_position.y, start_y, SAM_POSITION_TOLERANCE, "Sam follows the touch back down"
	)

	await InputTestHelpers.touch_release_at(
		self, InputTestHelpers.screen_position_of(self, Vector2(0, start_y))
	)


func _first_stocked_item(shop: Shop) -> ShopItem:
	for child: Node in shop.shelf.get_children():
		var item := child as ShopItem

		if item != null and item.ball_definition != null:
			return item

	return null


func _own_path_to(upgrade_key: StringName) -> void:
	var required_key: StringName = UpgradeManager.definitions[upgrade_key].required_upgrade

	while required_key != &"":
		var definition: UpgradeDefinition = UpgradeManager.definitions[required_key]

		SaveManager.upgrades.levels[required_key] = definition.levels.size()
		required_key = definition.required_upgrade
