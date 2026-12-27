extends GutTest

const BOARD_TIMEOUT_SECONDS: float = 2.0
const RALLY_TIMEOUT_SECONDS: float = 5.0
const MISS_TIMEOUT_SECONDS: float = 20.0
const SERVE_X: float = -200.0
const SERVE_VELOCITY: Vector2 = Vector2(-600, 0)
const VOLLEY_COUNTER_KEY: StringName = &"volley_count_readout"


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])


func after_each() -> void:
	await get_tree().process_frame


func test_open_upgrade_board_and_buy_feeder() -> void:
	_own_path_to(UpgradeManager.FEEDER_KEY)

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var placer: VenueItemPlacer = VenueTestHelpers.find_in_venue(venue, "VenueItems")

	assert_true(await _open_upgrade_board(venue), "the Upgrades button opens the board")

	var feeder_node: UpgradeNode = VenueTestHelpers.find_in_venue(venue, "FeederNode")
	var balance_before_feeder: int = EconomyManager.get_soul_balance()
	var feeder_price: int = feeder_node.upgrade.get_next_cost_at(0)

	await InputTestHelpers.click_at(self, feeder_node.face.get_global_rect().get_center())

	var feeder: Node2D = placer.find_placed(UpgradeManager.FEEDER_KEY)

	assert_eq(EconomyManager.get_soul_balance(), balance_before_feeder - feeder_price)
	assert_not_null(feeder, "the feeder stands in the venue")
	assert_true(feeder.is_visible_in_tree())


func test_buy_volley_counter_mid_rally() -> void:
	_own_path_to(VOLLEY_COUNTER_KEY)

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var court: Court = VenueTestHelpers.find_in_venue(venue, "Court")
	var counter: UpgradeReadout = VenueTestHelpers.find_in_venue(venue, "VolleyCount")
	var serve_position := Vector2(SERVE_X, court.player_paddle.global_position.y)

	watch_signals(court)
	BallTestHelpers.put_ball_in_play("ball_alpha", serve_position, SERVE_VELOCITY)

	await wait_for_signal(court.volley_count_changed, RALLY_TIMEOUT_SECONDS)

	await _open_upgrade_board(venue)

	var counter_node: UpgradeNode = VenueTestHelpers.find_in_venue(venue, "VolleyCountReadoutNode")

	await InputTestHelpers.click_at(self, counter_node.face.get_global_rect().get_center())

	assert_true(counter.is_visible_in_tree(), "the counter appears once bought")
	assert_signal_emitted_with_parameters(court, "volley_count_changed", [1])
	assert_eq(counter.display.value, 0, "it leaves out the return made before it was bought")

	# The test harness lets the held key go when the test ends.
	InputTestHelpers.press_key(KEY_UP)

	await wait_for_signal(BallTracker.ball_missed, MISS_TIMEOUT_SECONDS)

	assert_signal_emitted_with_parameters(court, "volley_count_changed", [0])
	assert_eq(counter.display.value, 0, "it reads zero after the miss")


func _open_upgrade_board(venue: Venue) -> bool:
	var menu: UpgradeMenu = VenueTestHelpers.find_in_venue(venue, "UpgradeMenu")

	return await VenueTestHelpers.click_until(
		self,
		VenueTestHelpers.find_in_venue(venue, "UpgradesButton"),
		func() -> bool: return menu.screen.visible,
		BOARD_TIMEOUT_SECONDS
	)


# Owning the whole path at top level keeps the test true whatever order the board takes.
func _own_path_to(upgrade_key: StringName) -> void:
	var required_key := UpgradeManager.definitions[upgrade_key].required_upgrade

	while required_key != &"":
		var definition: UpgradeDefinition = UpgradeManager.definitions[required_key]
		SaveManager.upgrades.levels[required_key] = definition.levels.size()

		required_key = definition.required_upgrade
