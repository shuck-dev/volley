extends GutTest

const SERVE_POSITION: Vector2 = Vector2(-200, -300)
const SERVE_VELOCITY: Vector2 = Vector2(-600, 0)
const LOW_SERVE_POSITION: Vector2 = Vector2(-200, 200)
const LOW_SERVE_VELOCITY: Vector2 = Vector2(-564, 205)
const RETURN_TIMEOUT_SECONDS: float = 5.0
const HALO_TIMEOUT_SECONDS: float = 2.0
const HALO_DRAG_OFFSET: Vector2 = Vector2(0, 80)
const SETTLE_FRAMES: int = 5

var _venue: Venue


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	_venue = await VenueTestHelpers.open_venue(self)


func after_each() -> void:
	await get_tree().process_frame


func test_press_helping_hand_key_and_see_halos_light_then_fade() -> void:
	VenueTestHelpers.own_upgrades([UpgradeManager.HELPING_HAND_KEY])

	var court: Court = VenueTestHelpers.find_in_venue(_venue, "Court")
	var glove: PluckGlove = VenueTestHelpers.find_in_venue(_venue, "PluckGlove")
	var sam_halo: HelpingHandHalo = court.player_paddle.halo

	assert_eq(sam_halo.modulate.a, 0.0, "Sam's halo is dark while he plays alone")
	assert_eq(glove.halo.modulate.a, 0.0, "the glove's halo is dark with it")

	await InputTestHelpers.hold_key(self, KEY_SPACE, 1)

	var lit: bool = await wait_until(
		func() -> bool: return sam_halo.modulate.a == 1.0 and glove.halo.modulate.a == 1.0,
		HALO_TIMEOUT_SECONDS
	)

	assert_true(lit, "both halos light when the player steps in")

	await InputTestHelpers.hold_key(self, KEY_SPACE, 1)

	var faded: bool = await wait_until(
		func() -> bool: return sam_halo.modulate.a == 0.0 and glove.halo.modulate.a == 0.0,
		HALO_TIMEOUT_SECONDS
	)

	assert_true(faded, "both halos fade when Sam plays alone again")


func test_click_halo_over_sam_and_see_him_play_alone() -> void:
	var sam: PlayerPaddle = await _step_in_for_sam()
	var glove: PluckGlove = VenueTestHelpers.find_in_venue(_venue, "PluckGlove")

	InputTestHelpers.move_to(_halo_screen_position(sam))

	var is_held: bool = await wait_until(
		func() -> bool: return glove.halo_hand.visible, HALO_TIMEOUT_SECONDS
	)

	assert_true(is_held, "the hand takes hold of the halo")

	await InputTestHelpers.click_at(self, _halo_screen_position(sam))

	var is_alone: bool = await wait_until(
		func() -> bool: return sam.input_blocked, HALO_TIMEOUT_SECONDS
	)

	assert_true(is_alone, "Sam plays alone again")
	assert_false(glove.halo_hand.visible, "the hand lets the halo go")


func test_tap_halo_over_sam_and_see_him_play_alone() -> void:
	var sam: PlayerPaddle = await _step_in_for_sam()

	await InputTestHelpers.tap_at(self, _halo_screen_position(sam))

	var is_alone: bool = await wait_until(
		func() -> bool: return sam.input_blocked, HALO_TIMEOUT_SECONDS
	)

	assert_true(is_alone, "Sam plays alone again")


func test_drag_sam_by_halo_and_keep_playing_him() -> void:
	var sam: PlayerPaddle = await _step_in_for_sam()
	var glove: PluckGlove = VenueTestHelpers.find_in_venue(_venue, "PluckGlove")
	var start_y: float = sam.global_position.y
	var press_position: Vector2 = _halo_screen_position(sam)

	await InputTestHelpers.press_at(self, press_position)

	InputTestHelpers.move_to(press_position + HALO_DRAG_OFFSET)

	var is_closed: bool = await wait_until(
		func() -> bool: return glove.holding_hand.visible, HALO_TIMEOUT_SECONDS
	)

	assert_true(is_closed, "the hand closes on Sam")

	await InputTestHelpers.release_at(self, press_position + HALO_DRAG_OFFSET)

	await InputTestHelpers.wait_physics_frames(self, SETTLE_FRAMES)

	assert_gt(sam.global_position.y, start_y, "Sam follows the drag")
	assert_false(sam.input_blocked, "the player keeps him")


func test_serve_ball_and_see_sam_return_it() -> void:
	var ball: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", SERVE_POSITION, SERVE_VELOCITY)

	var returned: bool = await wait_until(
		func() -> bool: return is_instance_valid(ball) and ball.linear_velocity.x > 0.0,
		RETURN_TIMEOUT_SECONDS
	)

	assert_true(returned, "Sam sends the ball back before the player owns any upgrade")


func test_serve_low_ball_and_see_sam_return_it() -> void:
	var ball: Ball = BallTestHelpers.put_ball_in_play(
		"ball_alpha", LOW_SERVE_POSITION, LOW_SERVE_VELOCITY
	)

	var returned: bool = await wait_until(
		func() -> bool: return is_instance_valid(ball) and ball.linear_velocity.x > 0.0,
		RETURN_TIMEOUT_SECONDS
	)

	assert_true(returned, "Sam crouches and sends the low ball back")


func _step_in_for_sam() -> PlayerPaddle:
	VenueTestHelpers.own_upgrades([UpgradeManager.HELPING_HAND_KEY])

	var court: Court = VenueTestHelpers.find_in_venue(_venue, "Court")

	await InputTestHelpers.hold_key(self, KEY_SPACE, 1)

	assert_false(court.player_paddle.input_blocked, "precondition: the player plays Sam")

	return court.player_paddle


func _halo_screen_position(sam: PlayerPaddle) -> Vector2:
	var ring_centre: Vector2 = sam.halo.to_global(sam.halo.ring_offset)

	return InputTestHelpers.screen_position_of(self, ring_centre)
