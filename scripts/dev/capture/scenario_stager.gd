## Stages each capture scenario's save progress and live venue input.

class_name CaptureScenarioStager
extends Node

const READOUT_UPGRADES: Array[StringName] = [&"volley_count_readout", &"personal_best_readout"]
const KIT_UPGRADE := &"kit_size"
const KIT_BALLS: Array[String] = ["standard_ball", "cadence"]
const HOPPER_BALLS := 3
const FULL_CAPACITY_LEVELS := 3
const STAGED_VOLLEY_COUNT := 12
const STAGED_PERSONAL_BEST := 34
const TAG_PERSONAL_BEST := 47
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

var _temporary_ball: Ball = null


## Stages the save progress a scenario opens on, before the venue is instantiated.
func stage_progress(scenario: String) -> void:
	if scenario != "fresh":
		SaveManager.upgrades.levels[UpgradeManager.SHOP_KEY] = 1
		SaveManager.unlocks.shop_unlocked = true

	if scenario in ["fresh", "shop_open", "burst_with_sam_moving"]:
		return

	if scenario == "shop_long_price":
		_stage_long_price_shelf()

		return

	if scenario == "refund_motes":
		_stage_refund_shelf()

		return

	if scenario.begins_with("feeder_"):
		SaveManager.upgrades.levels[UpgradeManager.FEEDER_KEY] = 1

	if scenario == "feeder_hopper_full":
		SaveManager.upgrades.levels[UpgradeManager.FEEDER_CAPACITY_KEY] = FULL_CAPACITY_LEVELS

	# One ball is served to fill Sam, and the other stays loaded as the serve being held.
	if scenario == "feeder_holding":
		BallManager.load_into_feeder(BallManager.take(KIT_BALLS[0]))
		BallManager.load_into_feeder(BallManager.take(KIT_BALLS[0]))

	if scenario.begins_with("feeder_hopper"):
		var extra_tiers: int = FULL_CAPACITY_LEVELS if scenario == "feeder_hopper_full" else 0
		var loaded_count: int = HOPPER_BALLS * (1 + extra_tiers)

		for _index in loaded_count:
			BallManager.load_into_feeder(BallManager.take(KIT_BALLS[0]))

	if scenario in ["full_bar", "autoplay_tag"]:
		SaveManager.upgrades.levels[UpgradeManager.AUTOPLAY_KEY] = 1

	for upgrade_key in READOUT_UPGRADES:
		SaveManager.upgrades.levels[upgrade_key] = 1

	SaveManager.upgrades.levels[KIT_UPGRADE] = KIT_BALLS.size()
	SaveManager.records.personal_volley_best = STAGED_PERSONAL_BEST

	for slot_index in KIT_BALLS.size():
		var instance_key := BallManager.take(KIT_BALLS[slot_index])

		BallManager.add_to_kit(instance_key, slot_index)


## Triggers the scenario on the live venue, through the game's own controls and signals.
func stage_events(scenario: String, venue: Node, is_filming: bool) -> void:
	var court := venue.find_child("Court", true, false) as Court

	match scenario:
		"full_bar":
			court.volley_count_changed.emit(STAGED_VOLLEY_COUNT)

			ProgressionManager.partner_recruit_available.emit(ProgressionManager.partners_roster[0])

		"best_tag":
			court.personal_volley_best_changed.emit(TAG_PERSONAL_BEST)

		"autoplay_tag":
			court.auto_play_changed.emit(true)

		"feeder_dial":
			await _hover_feeder(venue)

		"feeder_countdown":
			var feeder: Feeder = await _hover_feeder(venue)

			# Below the break threshold of quick turns, onto a short interval the needles sweep.
			feeder.knob.unlocked_notches = COUNTDOWN_NOTCH

			for _turn in COUNTDOWN_NOTCH - 1:
				feeder.knob.turn_up()

		"feeder_reach":
			var feeder: Feeder = await _hover_feeder(venue)

			_warp_mouse_to_world(feeder.dial_inset.global_position)

			await _settle()

			var hovered_control: Control = get_viewport().gui_get_hovered_control()

			print("feeder_reach: control under the inset: %s" % hovered_control)

		"feeder_spark":
			var feeder: Feeder = await _hover_feeder(venue)

			feeder.knob.unlocked_notches = 1
			feeder.knob.turn_up()

			await get_tree().create_timer(SPARK_CAPTURE_SECONDS).timeout

			return

		"feeder_holding":
			var feeder := venue.find_child("Feeder", true, false) as Feeder

			feeder.serve_next()

			feeder.serve_timer.timeout.emit()

		"shop_open":
			var shop := venue.find_child("Shop", true, false) as Shop

			shop.toggle_table()

		"settings_open":
			var settings_menu := venue.find_child("SettingsMenu", true, false) as SettingsMenu

			settings_menu.toggle()

		"upgrade_over_shop":
			var shop := venue.find_child("Shop", true, false) as Shop

			shop.toggle_table()

			await _settle()

			_open_upgrade_menu(venue)

		"upgrade_hover_card":
			_open_upgrade_menu(venue)

			await _settle()

			_hover_upgrade_node(venue)

		"shop_long_price":
			var shop := venue.find_child("Shop", true, false) as Shop

			shop.toggle_table()

		"refund_motes":
			await _stage_refund_purchase(venue)

		"burst_with_sam_moving":
			_stage_soul_burst_while_sam_moves(court)

	# An animation is filmed from the trigger, so settling first would swallow it.
	if not is_filming:
		await _settle()


## Releases the input and temporary ball a scenario staged, after its capture is written.
func cleanup() -> void:
	Input.action_release(&"paddle_up")
	Input.action_release(&"paddle_down")

	if _temporary_ball != null and is_instance_valid(_temporary_ball):
		BallTracker.free_temporary(_temporary_ball)

	_temporary_ball = null


func _stage_long_price_shelf() -> void:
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

	get_viewport().warp_mouse(upgrade_node.face.get_global_rect().get_center())


func _stage_refund_purchase(venue: Node) -> void:
	var shop := venue.find_child("Shop", true, false) as Shop

	shop.toggle_table()

	await _settle()

	var item := _first_stocked_item(shop)
	var item_position := item.ball_slot.get_global_rect().get_center()

	_send_mouse_motion(item_position)
	_send_mouse_button(item_position, true)

	await get_tree().process_frame

	await get_tree().create_timer(REFUND_PARTIAL_SECONDS).timeout

	_send_mouse_motion(item_position)
	_send_mouse_button(item_position, false)

	await get_tree().process_frame


func _first_stocked_item(shop: Shop) -> ShopItem:
	var first_item: ShopItem = null

	for child: Node in shop.shelf.get_children():
		var candidate := child as ShopItem

		if candidate != null and candidate.ball_definition != null:
			first_item = candidate

			break

	return first_item


func _stage_soul_burst_while_sam_moves(court: Court) -> void:
	var definition := BallManager.get_item(BURST_BALL_KEY)

	_temporary_ball = BallTracker.spawn_temporary(
		definition.scene, BURST_BALL_POSITION, Vector2.ZERO
	)

	Input.action_press(&"paddle_up")

	court.soul_burst_handler.release_burst(_temporary_ball, BURST_PAYOUT)


func _send_mouse_motion(screen_position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()

	motion.position = screen_position
	motion.global_position = screen_position

	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT

	_send_mouse_event(motion)


func _send_mouse_button(screen_position: Vector2, is_pressed: bool) -> void:
	var event := InputEventMouseButton.new()

	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = is_pressed
	event.position = screen_position
	event.global_position = screen_position

	_send_mouse_event(event)


func _send_mouse_event(event: InputEventMouse) -> void:
	var window_transform: Transform2D = get_window().get_final_transform()

	event.position = window_transform * event.position
	event.global_position = event.position

	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _hover_feeder(venue: Node) -> Feeder:
	var feeder := venue.find_child("Feeder", true, false) as Feeder

	assert(feeder != null, "the feeder scenarios buy the feeder")

	_warp_mouse_to_world(feeder.global_position + FEEDER_BODY_OFFSET)

	await _settle()

	return feeder


func _warp_mouse_to_world(world_position: Vector2) -> void:
	get_viewport().warp_mouse(get_viewport().get_canvas_transform() * world_position)


func _settle() -> void:
	await get_tree().create_timer(SETTLE_SECONDS).timeout
