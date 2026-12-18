extends GutTest

const ORIGIN := Vector2.ZERO
const TICK := 0.1
const TURN_RATE := 90.0


func test_mote_turns_at_turn_rate_toward_destination_when_far_off() -> void:
	var heading := SoulMote.steered_heading(
		Vector2.RIGHT, ORIGIN, Vector2(0.0, -1000.0), TICK, 10.0, TURN_RATE
	)

	assert_almost_eq(heading.angle(), deg_to_rad(-TURN_RATE * TICK), 0.0001)


func test_mote_turns_harder_when_destination_sits_inside_turning_circle() -> void:
	var speed := 500.0
	var distance := 100.0
	var turning_radius := speed / deg_to_rad(TURN_RATE)

	var heading := SoulMote.steered_heading(
		Vector2.RIGHT, ORIGIN, Vector2(0.0, -distance), TICK, speed, TURN_RATE
	)

	assert_almost_eq(
		heading.angle(), deg_to_rad(-TURN_RATE * TICK * turning_radius / distance), 0.0001
	)


func test_mote_keeps_heading_when_already_at_destination() -> void:
	var heading := SoulMote.steered_heading(Vector2.UP, ORIGIN, ORIGIN, TICK, 10.0, TURN_RATE)

	assert_eq(heading, Vector2.UP)
