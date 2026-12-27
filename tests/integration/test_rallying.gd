extends GutTest

const SERVE_POSITION: Vector2 = Vector2(-200, 0)
const SERVE_VELOCITY: Vector2 = Vector2(-600, 0)
const MOVE_FRAMES: int = 10
const RALLY_TIMEOUT_SECONDS: float = 5.0
const MISS_TIMEOUT_SECONDS: float = 20.0

var _venue: Venue
var _court: Court
var _paddle: PlayerPaddle


func before_each() -> void:
	VenueTestHelpers.prepare_world(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	VenueTestHelpers.own_upgrades([&"volley_count_readout"])

	_venue = await VenueTestHelpers.open_venue(self)
	_court = VenueTestHelpers.find_in_venue(_venue, "Court")
	_paddle = _court.player_paddle


func after_each() -> void:
	await get_tree().process_frame


func test_hold_up_key_then_down_key_to_move_paddle() -> void:
	var start_y: float = _paddle.global_position.y

	await InputTestHelpers.hold_key(self, KEY_UP, MOVE_FRAMES)

	var raised_y: float = _paddle.global_position.y

	assert_lt(raised_y, start_y, "the paddle rises with the Up key")

	await InputTestHelpers.hold_key(self, KEY_DOWN, MOVE_FRAMES)

	assert_gt(_paddle.global_position.y, raised_y, "the paddle drops with the Down key")


func test_return_ball_then_miss_it() -> void:
	var ball: Ball = _serve_at_paddle()

	var returned: bool = await wait_until(
		func() -> bool: return is_instance_valid(ball) and ball.linear_velocity.x > 0.0,
		RALLY_TIMEOUT_SECONDS
	)

	assert_true(returned, "the paddle sends the ball back across the court")

	var scoreboard: SegmentDisplay = VenueTestHelpers.find_in_venue(_venue, "Display")

	var counted: bool = await wait_until(
		func() -> bool: return scoreboard.value == 1, RALLY_TIMEOUT_SECONDS
	)

	assert_true(counted, "the scoreboard counts the return")

	# The test harness lets the held key go when the test ends.
	InputTestHelpers.press_key(KEY_UP)

	await wait_for_signal(BallTracker.ball_missed, MISS_TIMEOUT_SECONDS)

	assert_eq(scoreboard.value, 0, "the scoreboard starts again after the miss")


func test_serve_ball_and_dodge_it_with_paddle() -> void:
	watch_signals(_paddle)
	watch_signals(BallTracker)
	_serve_at_paddle()

	# The test harness lets the held key go when the test ends.
	InputTestHelpers.press_key(KEY_UP)

	var missed: bool = await wait_until(
		func() -> bool: return get_signal_emit_count(BallTracker, "ball_missed") > 0,
		RALLY_TIMEOUT_SECONDS
	)

	assert_true(missed, "the ball gets past the paddle")
	assert_signal_not_emitted(_paddle, "paddle_hit")


func _serve_at_paddle() -> Ball:
	var serve_position := Vector2(SERVE_POSITION.x, _paddle.global_position.y)

	return BallTestHelpers.put_ball_in_play("ball_alpha", serve_position, SERVE_VELOCITY)
