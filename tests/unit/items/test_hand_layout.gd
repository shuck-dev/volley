extends GutTest

const BEAT_SECONDS: float = 0.5
const TOLERANCE: Vector2 = Vector2(0.1, 0.1)

var _layout: HandLayout


func before_all() -> void:
	_layout = HandLayout.new()
	_layout.beat_seconds = BEAT_SECONDS
	_layout.loop_width = 20.0
	_layout.gravity = 800.0


func test_thrown_ball_peaks_above_hand_halfway_through_flight() -> void:
	# Three balls fly for two beats, and a one second flight at this gravity peaks at 100 pixels.
	assert_almost_eq(_layout.place_at(0, 3, BEAT_SECONDS), Vector2(0, -100), TOLERANCE)


func test_hand_holds_one_ball_while_others_are_in_air() -> void:
	var mid_beat: float = BEAT_SECONDS / 2.0
	var balls_in_hand: int = 0

	for index in 5:
		if is_zero_approx(_layout.place_at(index, 5, mid_beat).y):
			balls_in_hand += 1

	assert_eq(balls_in_hand, 1)


func test_caught_ball_is_carried_back_to_throwing_side() -> void:
	# Three quarters through the carry, the ball is halfway from the cursor to the throwing side.
	assert_almost_eq(_layout.place_at(0, 3, BEAT_SECONDS * 2.75), Vector2(5, 0), TOLERANCE)


func test_ball_stays_still_when_two_are_held() -> void:
	assert_eq(_layout.place_at(1, 2, BEAT_SECONDS), _layout.place_at(1, 2, BEAT_SECONDS * 1.5))
