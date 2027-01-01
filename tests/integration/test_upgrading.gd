extends GutTest

const BOARD_TIMEOUT_SECONDS: float = 2.0
const COURT_OFFSET: Vector2 = Vector2(50, -25)
const BESIDE_COURT_OFFSET: Vector2 = Vector2(1200, 0)


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])


func after_each() -> void:
	await get_tree().process_frame


func test_open_upgrade_board_and_buy_feeder() -> void:
	_own_path_to(UpgradeManager.FEEDER_KEY)

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var menu: UpgradeMenu = VenueTestHelpers.find_in_venue(venue, "UpgradeMenu")
	var placer: VenueItemPlacer = VenueTestHelpers.find_in_venue(venue, "VenueItems")

	var opened: bool = await VenueTestHelpers.click_until(
		self,
		VenueTestHelpers.find_in_venue(venue, "UpgradesButton"),
		func() -> bool: return menu.screen.visible,
		BOARD_TIMEOUT_SECONDS
	)

	assert_true(opened, "the Upgrades button opens the board")

	var feeder_node: UpgradeNode = VenueTestHelpers.find_in_venue(venue, "FeederNode")
	var balance_before_feeder: int = EconomyManager.get_soul_balance()
	var feeder_price: int = feeder_node.upgrade.get_next_cost_at(0)

	await InputTestHelpers.click_at(self, feeder_node.face.get_global_rect().get_center())

	var feeder: Node2D = placer.find_placed(UpgradeManager.FEEDER_KEY)

	assert_eq(EconomyManager.get_soul_balance(), balance_before_feeder - feeder_price)
	assert_not_null(feeder, "the feeder stands in the venue")
	assert_true(feeder.is_visible_in_tree())


func test_buy_pluck_and_take_ball_out_of_rally() -> void:
	_own_path_to(UpgradeManager.PLUCK_KEY)

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var menu: UpgradeMenu = VenueTestHelpers.find_in_venue(venue, "UpgradeMenu")
	var court: Court = VenueTestHelpers.find_in_venue(venue, "Court")
	var ball_key: String = BallManager.take("ball_alpha")

	BallManager.activate(ball_key)

	var resting_ball: Ball = BallTracker.release_into_rest(
		ball_key, court.global_position, Vector2.ZERO
	)

	var on_court: Vector2 = InputTestHelpers.screen_position_of(
		self, court.global_position + COURT_OFFSET
	)

	var beside_court: Vector2 = InputTestHelpers.screen_position_of(
		self, court.global_position + BESIDE_COURT_OFFSET
	)

	await InputTestHelpers.drag_ball(self, resting_ball, on_court)

	assert_eq(BallTracker.count_balls_in_play(), 1, "a resting ball can be picked up")

	await InputTestHelpers.drag_ball(self, BallTracker.get_ball_for_key(ball_key), beside_court)

	assert_eq(BallTracker.count_balls_in_play(), 1, "a ball in play stays in its rally")

	await InputTestHelpers.click_at(self, _centre_of(venue, "UpgradesButton"))

	var pluck_node: UpgradeNode = VenueTestHelpers.find_in_venue(venue, "PluckNode")

	await InputTestHelpers.click_at(self, pluck_node.face.get_global_rect().get_center())

	await InputTestHelpers.click_at(self, menu.close_button.get_global_rect().get_center())

	await InputTestHelpers.drag_ball(self, BallTracker.get_ball_for_key(ball_key), beside_court)

	assert_eq(BallTracker.count_balls_in_play(), 0, "Pluck takes the ball out of its rally")
	assert_not_null(BallTracker.get_ball_for_key(ball_key), "the ball rests in the venue")


func _centre_of(venue: Venue, control_name: String) -> Vector2:
	var control: Control = VenueTestHelpers.find_in_venue(venue, control_name)

	return control.get_global_rect().get_center()


# Owning the whole path at top level keeps the test true whatever order the board takes.
func _own_path_to(upgrade_key: StringName) -> void:
	var required_key := UpgradeManager.definitions[upgrade_key].required_upgrade

	while required_key != &"":
		var definition: UpgradeDefinition = UpgradeManager.definitions[required_key]
		SaveManager.upgrades.levels[required_key] = definition.levels.size()

		required_key = definition.required_upgrade
