extends GutTest

const SERVE_POSITION: Vector2 = Vector2(-200, -300)
const SERVE_VELOCITY: Vector2 = Vector2(-600, 0)
const LOW_SERVE_POSITION: Vector2 = Vector2(-200, 200)
const LOW_SERVE_VELOCITY: Vector2 = Vector2(-564, 205)
const RETURN_TIMEOUT_SECONDS: float = 5.0
const TAKEOVER_FRAMES: int = 10

var _venue: Venue


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	VenueTestHelpers.own_upgrades([UpgradeManager.AUTOPLAY_KEY])

	_venue = await VenueTestHelpers.open_venue(self)


func after_each() -> void:
	await get_tree().process_frame


func test_open_game_and_see_autoplay_on() -> void:
	var button: Button = VenueTestHelpers.find_in_venue(_venue, "AutoplayButton")

	assert_true(button.button_pressed, "the button shows autoplay on")


func test_press_autoplay_key_and_see_tag_say_off_then_on() -> void:
	var tag: BarTag = VenueTestHelpers.find_in_venue(_venue, "AutoplayTag")

	await InputTestHelpers.hold_key(self, KEY_SPACE, 1)

	assert_true(tag.visible)
	assert_eq(tag.label.text, "Autoplay off")

	await InputTestHelpers.hold_key(self, KEY_SPACE, 1)

	assert_eq(tag.label.text, "Autoplay on")


func test_press_up_and_see_sam_rise_with_autoplay_off() -> void:
	var button: Button = VenueTestHelpers.find_in_venue(_venue, "AutoplayButton")
	var tag: BarTag = VenueTestHelpers.find_in_venue(_venue, "AutoplayTag")
	var court: Court = VenueTestHelpers.find_in_venue(_venue, "Court")
	var start_y: float = court.player_paddle.global_position.y

	await InputTestHelpers.hold_key(self, KEY_W, TAKEOVER_FRAMES)

	assert_lt(court.player_paddle.global_position.y, start_y, "the same press moves Sam up")
	assert_eq(tag.label.text, "Autoplay off")

	await InputTestHelpers.wait_physics_frames(self, TAKEOVER_FRAMES)

	assert_false(button.button_pressed, "autoplay stays off after the key is let go")


func test_serve_ball_and_see_sam_return_it() -> void:
	var ball: Ball = BallTestHelpers.put_ball_in_play("ball_alpha", SERVE_POSITION, SERVE_VELOCITY)

	var returned: bool = await wait_until(
		func() -> bool: return is_instance_valid(ball) and ball.linear_velocity.x > 0.0,
		RETURN_TIMEOUT_SECONDS
	)

	assert_true(returned, "Sam sends the ball back without the player moving")


func test_serve_low_ball_and_see_sam_return_it() -> void:
	var ball: Ball = BallTestHelpers.put_ball_in_play(
		"ball_alpha", LOW_SERVE_POSITION, LOW_SERVE_VELOCITY
	)

	var returned: bool = await wait_until(
		func() -> bool: return is_instance_valid(ball) and ball.linear_velocity.x > 0.0,
		RETURN_TIMEOUT_SECONDS
	)

	assert_true(returned, "Sam crouches and sends the low ball back")
