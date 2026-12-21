extends GutTest

## How far below the hopper's bottom edge a press lands on the feeder body, in world pixels.
const BELOW_HOPPER_OFFSET := Vector2(0, 20)

var _feeder: Feeder


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	VenueTestHelpers.own_upgrades([UpgradeManager.FEEDER_KEY] as Array[StringName])

	var venue: Venue = await VenueTestHelpers.open_venue(self)
	var placer: VenueItemPlacer = VenueTestHelpers.find_in_venue(venue, "VenueItems")

	_feeder = placer.find_placed(UpgradeManager.FEEDER_KEY)

	InputTestHelpers.use_real_input(self)

	await get_tree().process_frame


func after_each() -> void:
	await get_tree().process_frame


func test_scroll_and_click_feeder_to_turn_knob() -> void:
	var body_screen_position: Vector2 = _screen_position_below_hopper()

	InputTestHelpers.move_to(body_screen_position)

	await get_tree().process_frame

	await InputTestHelpers.click_at(self, body_screen_position)

	assert_eq(_feeder.knob.notch, 2, "a click outside the hopper turns one notch")

	await InputTestHelpers.scroll_at(self, body_screen_position, MOUSE_BUTTON_WHEEL_DOWN)

	assert_eq(_feeder.knob.notch, 3, "one wheel step turns one notch")

	await InputTestHelpers.click_at(self, _hopper_screen_position())

	assert_eq(_feeder.knob.notch, 3, "a click on the hopper leaves the knob")


func test_dial_closing_ignores_body_press() -> void:
	var inset: DialInset = _feeder.knob.hit_area
	var body_position: Vector2 = _feeder.hopper_bottom.global_position + BELOW_HOPPER_OFFSET

	inset.set_open(true)
	inset.set_open(false)

	assert_true(inset.visible, "precondition: the inset is still on screen while it closes")
	assert_false(_feeder.knob.turn_from_press(MOUSE_BUTTON_WHEEL_UP, body_position))
	assert_eq(_feeder.knob.notch, 1, "a press during the close leaves the knob")


func _screen_position_below_hopper() -> Vector2:
	var hopper_bottom: Vector2 = _feeder.hopper_bottom.global_position

	return InputTestHelpers.screen_position_of(self, hopper_bottom + BELOW_HOPPER_OFFSET)


func _hopper_screen_position() -> Vector2:
	return InputTestHelpers.screen_position_of(self, _feeder.hopper_grab.global_position)
