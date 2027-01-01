extends GutTest

const BEAT_SECONDS: float = 0.5
const WIDTH: float = 20.0
const GRAVITY: float = 800.0

var _juggle := HandJuggle.new(BEAT_SECONDS, WIDTH, GRAVITY)


func test_thrown_ball_peaks_above_hand_halfway_through_flight() -> void:
	# Three balls fly for two beats, and a one second flight at this gravity peaks at 100 pixels.
	assert_almost_eq(_juggle.offset_at(0, 3, BEAT_SECONDS), Vector2(0, -100), Vector2(0.1, 0.1))


func test_hand_holds_one_ball_while_others_are_in_air() -> void:
	var mid_beat: float = BEAT_SECONDS / 2.0
	var balls_in_hand: int = 0

	for index in 5:
		if is_zero_approx(_juggle.offset_at(index, 5, mid_beat).y):
			balls_in_hand += 1

	assert_eq(balls_in_hand, 1)
