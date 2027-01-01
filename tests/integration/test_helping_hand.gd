extends GutTest

const SERVE_POSITION: Vector2 = Vector2(-200, -300)
const SERVE_VELOCITY: Vector2 = Vector2(-600, 0)
const LOW_SERVE_POSITION: Vector2 = Vector2(-200, 200)
const LOW_SERVE_VELOCITY: Vector2 = Vector2(-564, 205)
const RETURN_TIMEOUT_SECONDS: float = 5.0

var _venue: Venue


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	_venue = await VenueTestHelpers.open_venue(self)


func after_each() -> void:
	await get_tree().process_frame


func test_press_helping_hand_key_and_see_tag_say_who_plays_sam() -> void:
	VenueTestHelpers.own_upgrades([UpgradeManager.HELPING_HAND_KEY])

	var tag: BarTag = VenueTestHelpers.find_in_venue(_venue, "SoloTag")

	await InputTestHelpers.hold_key(self, KEY_SPACE, 1)

	assert_true(tag.visible)
	assert_eq(tag.label.text, "You play as Sam")

	await InputTestHelpers.hold_key(self, KEY_SPACE, 1)

	assert_eq(tag.label.text, "Sam plays alone")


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
