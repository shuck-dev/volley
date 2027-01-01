## Stages each capture scenario's save progress and live venue input.

class_name CaptureScenarioStager
extends Node

const READOUT_UPGRADES: Array[StringName] = [&"volley_count_readout", &"personal_best_readout"]
const KIT_UPGRADE := &"kit_size"
const KIT_BALLS: Array[String] = ["standard_ball", "cadence"]
const HOPPER_BALLS := 3
const FULL_CAPACITY_LEVELS := 3
const FULL_HOPPER_BALLS := HOPPER_BALLS * (1 + FULL_CAPACITY_LEVELS)
const STAGED_VOLLEY_COUNT := 12
const STAGED_PERSONAL_BEST := 34
const STAGED_RETURN_SOUL := 1240
const HALO_SWITCH_SECONDS: Array[float] = [0.4, 1.5]
const FEEDER_BODY_OFFSET := Vector2(0.0, -55.0)
const SPARK_CAPTURE_SECONDS := 0.1
const COUNTDOWN_NOTCH := 4
const SETTLE_SECONDS := 0.6
const LONG_PRICE_BALL_KEY := "cheater"
const REFUND_BALL_KEY := "standard_ball"
const REFUND_STAGED_SOUL := 5000
const REFUND_PARTIAL_SECONDS := 0.4
const BURST_BALL_KEY := "standard_ball"
const BURST_BALL_POSITION := Vector2(-250.0, -80.0)
const BURST_PAYOUT := 24
const DOG_BALL_KEY := "standard_ball"
const DOG_BALL_DISTANCE := 260.0
const DOG_BALL_HEIGHT := 330.0
const DOG_BALL_VELOCITY := Vector2(0.0, -350.0)

var scenarios: Array[CaptureScenario] = []

var _temporary_ball: Ball = null


func _init() -> void:
	scenarios = [
		CaptureScenario.new("fresh", Callable()),
		CaptureScenario.new(
			"full_hud",
			_stage_helping_hand_progress,
			func(venue: Node) -> void:
				_count_volleys(venue, STAGED_VOLLEY_COUNT)

				ProgressionManager.partner_recruit_available.emit(
					ProgressionManager.partners_roster[0]
				),
		),
		CaptureScenario.new(
			"best_hover",
			_stage_kit_progress,
			func(venue: Node) -> void:
				var scoreboard := venue.find_child("Scoreboard", true, false) as Control

				_count_volleys(venue, STAGED_VOLLEY_COUNT)
				CaptureMouse.warp_to_canvas(get_window(), scoreboard.get_global_rect().get_center()),
		),
		CaptureScenario.new(
			"best_beaten",
			_stage_kit_progress,
			func(venue: Node) -> void: _count_volleys(venue, STAGED_PERSONAL_BEST + 1),
		),
		CaptureScenario.new(
			"halos",
			_stage_helping_hand_progress,
			func(venue: Node) -> void: _court(venue).solo_controller.toggle(),
		),
		CaptureScenario.opt_in(
			"halos_switching",
			_stage_helping_hand_progress,
			func(venue: Node) -> void:
				for seconds: float in HALO_SWITCH_SECONDS:
					var switch_timer := get_tree().create_timer(seconds)

					switch_timer.timeout.connect(_court(venue).solo_controller.toggle),
		),
		CaptureScenario.new("return_tag", _stage_return_progress),
		CaptureScenario.new("shop_open", _unlock_shop, _toggle_shop),
		CaptureScenario.new(
			"settings_open",
			_stage_kit_progress,
			func(venue: Node) -> void:
				var settings_menu := venue.find_child("SettingsMenu", true, false) as SettingsMenu

				settings_menu.toggle(),
		),
		CaptureScenario.new("feeder_dial", _stage_feeder_progress.bind(0, 0), _hover_feeder),
		CaptureScenario.new(
			"feeder_countdown",
			_stage_feeder_progress.bind(0, 0),
			func(venue: Node) -> void:
				var feeder: Feeder = await _hover_feeder(venue)

				# Below the break threshold of quick turns, onto a short interval the needles sweep.
				feeder.knob.unlocked_notches = COUNTDOWN_NOTCH

				for _turn in COUNTDOWN_NOTCH - 1:
					feeder.knob.turn_up(),
		),
		CaptureScenario.moment(
			"feeder_spark",
			_stage_feeder_progress.bind(0, 0),
			func(venue: Node) -> void:
				var feeder: Feeder = await _hover_feeder(venue)

				feeder.knob.unlocked_notches = 1
				feeder.knob.turn_up()

				await get_tree().create_timer(SPARK_CAPTURE_SECONDS).timeout,
		),
		CaptureScenario.new(
			"feeder_reach",
			_stage_feeder_progress.bind(0, 0),
			func(venue: Node) -> void:
				var feeder: Feeder = await _hover_feeder(venue)

				CaptureMouse.warp_to_world(get_window(), feeder.dial_inset.global_position)

				await _settle()

				var hovered_control: Control = get_viewport().gui_get_hovered_control()

				print("feeder_reach: control under the inset: %s" % hovered_control),
		),
		CaptureScenario.new("feeder_hopper", _stage_feeder_progress.bind(0, HOPPER_BALLS)),
		(
			CaptureScenario
			. new(
				"feeder_hopper_full",
				_stage_feeder_progress.bind(FULL_CAPACITY_LEVELS, FULL_HOPPER_BALLS),
			)
		),
		CaptureScenario.opt_in(
			"upgrade_over_shop",
			_stage_kit_progress,
			func(venue: Node) -> void:
				_toggle_shop(venue)

				await _settle()

				_open_upgrade_menu(venue),
		),
		CaptureScenario.opt_in(
			"upgrade_hover_card",
			_stage_kit_progress,
			func(venue: Node) -> void:
				_open_upgrade_menu(venue)

				await _settle()

				_hover_upgrade_node(venue),
		),
		CaptureScenario.opt_in("shop_long_price", _stage_long_price_shelf, _toggle_shop),
		CaptureScenario.opt_in("refund_motes", _stage_refund_shelf, _stage_refund_purchase),
		CaptureScenario.opt_in(
			"burst_with_sam_moving", _stage_helping_hand_progress, _stage_moving_burst
		),
		CaptureScenario.opt_in("dog_catch", _stage_dog_progress, _lob_ball_ahead_of_dog),
		CaptureScenario.opt_in(
			"feeder_holding",
			# One ball is served to fill Sam, and the other stays loaded as the serve being held.
			_stage_feeder_progress.bind(0, 2),
			func(venue: Node) -> void:
				var feeder := venue.find_child("Feeder", true, false) as Feeder

				feeder.serve_next()

				feeder.serve_timer.timeout.emit(),
		),
	]


## Stages the save progress a scenario opens on, before the venue is instantiated.
func stage_progress(scenario: CaptureScenario) -> void:
	if scenario.stage_progress.is_valid():
		scenario.stage_progress.call()


## Triggers the scenario on the live venue through the game's own controls and signals.
func stage_events(scenario: CaptureScenario, venue: Node, is_filming: bool) -> void:
	if scenario.stage_events.is_valid():
		await scenario.stage_events.call(venue)

	# An animation is filmed from the trigger, so settling first would swallow it.
	if not is_filming and not scenario.is_moment:
		await _settle()


## Releases the input and temporary ball a scenario staged, after its capture is written.
func cleanup() -> void:
	Input.action_release(&"paddle_up")
	Input.action_release(&"paddle_down")

	if _temporary_ball != null and is_instance_valid(_temporary_ball):
		BallTracker.free_temporary(_temporary_ball)

	_temporary_ball = null


func _unlock_shop() -> void:
	SaveManager.upgrades.levels[UpgradeManager.SHOP_KEY] = 1
	SaveManager.unlocks.shop_unlocked = true


func _stage_kit_progress() -> void:
	_unlock_shop()
	_stage_kit()


func _stage_helping_hand_progress() -> void:
	_stage_kit_progress()

	SaveManager.upgrades.levels[UpgradeManager.HELPING_HAND_KEY] = 1


func _stage_feeder_progress(capacity_levels: int, loaded_balls: int) -> void:
	_unlock_shop()

	SaveManager.upgrades.levels[UpgradeManager.FEEDER_KEY] = 1

	if capacity_levels > 0:
		SaveManager.upgrades.levels[UpgradeManager.FEEDER_CAPACITY_KEY] = capacity_levels

	for _index in loaded_balls:
		BallManager.load_into_feeder(BallManager.take(KIT_BALLS[0]))

	_stage_kit()


func _stage_return_progress() -> void:
	_stage_helping_hand_progress()

	ProgressionManager.soul_earned_while_closed = STAGED_RETURN_SOUL


func _stage_kit() -> void:
	for upgrade_key in READOUT_UPGRADES:
		SaveManager.upgrades.levels[upgrade_key] = 1

	SaveManager.upgrades.levels[KIT_UPGRADE] = KIT_BALLS.size()
	SaveManager.records.personal_volley_best = STAGED_PERSONAL_BEST

	for slot_index in KIT_BALLS.size():
		var instance_key := BallManager.take(KIT_BALLS[slot_index])

		BallManager.add_to_kit(instance_key, slot_index)


func _court(venue: Node) -> Court:
	return venue.find_child("Court", true, false) as Court


func _count_volleys(venue: Node, volleys: int) -> void:
	var ball := Ball.new()

	for _volley_index in volleys:
		_court(venue).player_paddle.paddle_hit.emit(ball)

	ball.free()


func _toggle_shop(venue: Node) -> void:
	var shop := venue.find_child("Shop", true, false) as Shop

	shop.toggle_table()


func _stage_long_price_shelf() -> void:
	_unlock_shop()

	var shop_copies_upgrade := UpgradeManager.definitions[UpgradeManager.SHOP_COPIES_KEY]

	SaveManager.upgrades.levels[UpgradeManager.SHOP_COPIES_KEY] = (
		shop_copies_upgrade.get_max_level()
	)

	var extra_copies := ShopShelf.extra_copies()

	for definition: BallDefinition in BallManager.items:
		if definition.is_starting_ball:
			continue

		var copies := extra_copies + 1

		if definition.key == LONG_PRICE_BALL_KEY:
			copies = extra_copies

		for _index in copies:
			BallManager.load_into_feeder(BallManager.take(definition.key))


func _stage_refund_shelf() -> void:
	_unlock_shop()

	for definition: BallDefinition in BallManager.items:
		if definition.is_starting_ball or definition.key == REFUND_BALL_KEY:
			continue

		BallManager.load_into_feeder(BallManager.take(definition.key))

	EconomyManager.add_soul(REFUND_STAGED_SOUL)


func _open_upgrade_menu(venue: Node) -> void:
	var menu := venue.find_child("UpgradeMenu", true, false) as UpgradeMenu

	menu.open_button.pressed.emit()


func _hover_upgrade_node(venue: Node) -> void:
	var upgrade_node := venue.find_child("ConsolidationAmountNode", true, false) as UpgradeNode

	CaptureMouse.warp_to_canvas(get_window(), upgrade_node.face.get_global_rect().get_center())


func _stage_refund_purchase(venue: Node) -> void:
	_toggle_shop(venue)

	await _settle()

	var shop := venue.find_child("Shop", true, false) as Shop
	var item := _first_stocked_item(shop)
	var item_position := item.ball_slot.get_global_rect().get_center()

	CaptureMouse.send_motion(get_window(), item_position)
	CaptureMouse.send_button(get_window(), item_position, true)

	await get_tree().process_frame

	await get_tree().create_timer(REFUND_PARTIAL_SECONDS).timeout

	CaptureMouse.send_motion(get_window(), item_position)
	CaptureMouse.send_button(get_window(), item_position, false)

	await get_tree().process_frame


func _first_stocked_item(shop: Shop) -> ShopItem:
	var first_item: ShopItem = null

	for child: Node in shop.shelf.get_children():
		var candidate := child as ShopItem

		if candidate != null and candidate.ball_definition != null:
			first_item = candidate

			break

	return first_item


func _stage_moving_burst(venue: Node) -> void:
	var soul_burst_handler := venue.find_child("SoulBurstHandler", true, false) as SoulBurstHandler
	var definition := BallManager.get_item(BURST_BALL_KEY)

	_temporary_ball = BallTracker.spawn_temporary(
		definition.scene, BURST_BALL_POSITION, Vector2.ZERO
	)

	Input.action_press(&"paddle_up")

	soul_burst_handler.release_burst(_temporary_ball, BURST_PAYOUT)


func _stage_dog_progress() -> void:
	_stage_feeder_progress(0, 0)

	SaveManager.upgrades.levels[UpgradeManager.FETCHER_DOG_KEY] = 1


func _lob_ball_ahead_of_dog(venue: Node) -> void:
	var dog := venue.find_child("FetcherDog", true, false) as FetcherDog

	assert(dog != null, "the dog scenario buys the dog")

	var ball_position := Vector2(
		dog.global_position.x + DOG_BALL_DISTANCE, BallTracker.get_floor_top() - DOG_BALL_HEIGHT
	)

	BallTracker.release_into_rest(BallManager.take(DOG_BALL_KEY), ball_position, DOG_BALL_VELOCITY)


func _hover_feeder(venue: Node) -> Feeder:
	var feeder := venue.find_child("Feeder", true, false) as Feeder

	assert(feeder != null, "the feeder scenarios buy the feeder")

	CaptureMouse.warp_to_world(get_window(), feeder.global_position + FEEDER_BODY_OFFSET)

	await _settle()

	return feeder


func _settle() -> void:
	await get_tree().create_timer(SETTLE_SECONDS).timeout
