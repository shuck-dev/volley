extends GutTest

const ATTRACT_DELAY := 2.0
const ATTRACT_SPEED := 500.0
const DRIFT_DISTANCE := 200.0
const TURN_RATE_DEGREES_PER_SECOND := 240.0
const TRAIL_SECONDS := 0.1
const LANDING_DISTANCE := 18.0

var _tuning: SteeredSoulMoteFlight.Tuning


func before_all() -> void:
	_tuning = SteeredSoulMoteFlight.Tuning.new(
		ATTRACT_DELAY,
		ATTRACT_SPEED,
		DRIFT_DISTANCE,
		TURN_RATE_DEGREES_PER_SECOND,
		TRAIL_SECONDS,
		LANDING_DISTANCE
	)


func test_steered_mote_drifts_on_fixed_heading_with_ramping_speed() -> void:
	var flight := _make_flight(Vector2.ZERO, Vector2.RIGHT, _tuning.drift_start_speed(), 0.0)
	var delta := 0.5
	var expected_speed := _tuning.drift_start_speed() * (1.0 - delta / ATTRACT_DELAY)
	var expected_position := Vector2.RIGHT * expected_speed * delta

	flight.advance(delta, Vector2(0.0, 1000.0), delta, _tuning)

	assert_almost_eq(flight.speed, expected_speed, 0.001)
	assert_almost_eq(flight.position, expected_position, Vector2(0.001, 0.001))
	assert_eq(flight.heading, Vector2.RIGHT)


func test_steered_mote_caps_turn_rate_and_ramps_speed_when_homing() -> void:
	var flight := _make_flight(Vector2.ZERO, Vector2.RIGHT, 0.0, 0.0)
	var delta := 0.25
	var maximum_turn := deg_to_rad(TURN_RATE_DEGREES_PER_SECOND) * delta
	var expected_heading := Vector2.RIGHT.rotated(maximum_turn)
	var expected_speed := ATTRACT_SPEED * delta
	flight.age = ATTRACT_DELAY

	flight.advance(delta, Vector2(0.0, 1000.0), ATTRACT_DELAY + delta, _tuning)

	assert_almost_eq(flight.heading, expected_heading, Vector2(0.0001, 0.0001))
	assert_almost_eq(flight.speed, expected_speed, 0.001)


func test_steered_mote_keeps_heading_at_target_and_turns_faster_near_catcher() -> void:
	var flight_at_target := _make_flight(Vector2(50.0, 50.0), Vector2.RIGHT, ATTRACT_SPEED, 0.0)

	flight_at_target.turn_toward(flight_at_target.position, 0.1, TURN_RATE_DEGREES_PER_SECOND)

	var near_catcher_flight := _make_flight(Vector2.ZERO, Vector2.RIGHT, ATTRACT_SPEED, 0.0)

	near_catcher_flight.turn_toward(Vector2(0.0, 10.0), 0.05, TURN_RATE_DEGREES_PER_SECOND)

	assert_eq(flight_at_target.heading, Vector2.RIGHT)
	assert_almost_eq(near_catcher_flight.heading, Vector2.DOWN, Vector2(0.0001, 0.0001))


func test_steered_mote_trims_trail_and_keeps_single_point_when_no_time_passed() -> void:
	var flight := _make_flight(Vector2.ZERO, Vector2.RIGHT, 0.0, 0.0)
	var trail_seconds := 0.5
	flight.position = Vector2(10.0, 0.0)
	flight.record_trail(1.0, trail_seconds)
	flight.position = Vector2(20.0, 0.0)

	flight.record_trail(2.0, trail_seconds)

	var single_point_flight := _make_flight(Vector2(5.0, 6.0), Vector2.RIGHT, 0.0, 0.0)
	single_point_flight.position = Vector2(7.0, 8.0)

	single_point_flight.record_trail(0.0, 1.0)

	assert_eq(flight.trail_positions, [Vector2(10.0, 0.0), Vector2(20.0, 0.0)])
	assert_almost_eq(flight.trail_tail, Vector2(15.0, 0.0), Vector2(0.001, 0.001))
	assert_eq(single_point_flight.trail_positions, [Vector2(7.0, 8.0)])
	assert_eq(single_point_flight.trail_tail, Vector2(7.0, 8.0))


func test_steered_mote_lands_after_attract_delay_within_landing_distance() -> void:
	var target := Vector2(100.0, 200.0)
	var on_target_during_drift := _make_flight(target, Vector2.RIGHT, ATTRACT_SPEED, 0.0)
	var just_before_delay := _make_flight(target, Vector2.RIGHT, ATTRACT_SPEED, 0.0)
	just_before_delay.age = ATTRACT_DELAY - 0.01

	var at_delay_edge := _make_flight(
		target + Vector2(LANDING_DISTANCE, 0.0), Vector2.RIGHT, ATTRACT_SPEED, 0.0
	)

	at_delay_edge.age = ATTRACT_DELAY

	var outside_landing := _make_flight(
		target + Vector2(LANDING_DISTANCE + 0.01, 0.0), Vector2.RIGHT, ATTRACT_SPEED, 0.0
	)

	outside_landing.age = ATTRACT_DELAY + 1.0

	var after_delay_on_target := _make_flight(target, Vector2.RIGHT, ATTRACT_SPEED, 0.0)
	after_delay_on_target.age = ATTRACT_DELAY + 1.0

	assert_false(on_target_during_drift.has_landed(target, _tuning))
	assert_false(just_before_delay.has_landed(target, _tuning))
	assert_true(at_delay_edge.has_landed(target, _tuning))
	assert_false(outside_landing.has_landed(target, _tuning))
	assert_true(after_delay_on_target.has_landed(target, _tuning))


func test_steered_mote_packs_flight_for_shader_and_arrival_time_is_infinite() -> void:
	var flight := _make_flight(Vector2(30.0, 40.0), Vector2.UP, ATTRACT_SPEED, 3.0)
	flight.position = Vector2(120.0, 80.0)
	flight.trail_tail = Vector2(100.0, 60.0)
	flight.heading = Vector2(0.6, 0.8)

	var transform := flight.packed_transform()
	var custom := flight.packed_custom_data()

	assert_eq(transform.x, flight.position)
	assert_eq(transform.y, flight.trail_tail)
	assert_eq(transform.origin, flight.heading)
	assert_gt(custom.b, 0.5)
	assert_eq(flight.arrival_time(), INF)


func _make_flight(
	start: Vector2, heading: Vector2, speed: float, spawn_time: float
) -> SteeredSoulMoteFlight:
	return SteeredSoulMoteFlight.new(0, 1, start, heading, speed, spawn_time)
