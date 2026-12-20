extends GutTest

const TRAIL_SECONDS := 0.1
const LANDING_DISTANCE := 18.0

var landing_cases: Array = (
	ParameterFactory
	. named_parameters(
		["age", "distance", "expected"],
		[
			[0.0, 0.0, false],  # on target during drift does not land
			[2.0 - 0.01, 0.0, false],  # just before attract delay
			[2.0, LANDING_DISTANCE, true],  # exactly delay and landing distance
			[2.0, LANDING_DISTANCE + 0.01, false],  # just outside landing distance
			[3.0, 0.0, true],  # on target after attract delay
		]
	)
)

var _tuning: SteeredSoulMoteFlight.Tuning


func before_all() -> void:
	_tuning = SteeredSoulMoteFlight.Tuning.new(
		2.0, 500.0, 200.0, 240.0, TRAIL_SECONDS, LANDING_DISTANCE
	)


func test_steered_mote_drifts_on_fixed_heading_before_attract_delay() -> void:
	var flight := _make_flight(Vector2.ZERO, Vector2.RIGHT, _tuning.drift_start_speed(), 0.0)
	var delta := 0.5
	var expected_speed := _tuning.drift_start_speed() * (1.0 - delta / _tuning.attract_delay)
	var expected_position := Vector2.RIGHT * expected_speed * delta

	flight.advance(delta, Vector2(0.0, 1000.0), delta, _tuning)

	assert_almost_eq(flight.speed, expected_speed, 0.001)
	assert_almost_eq(flight.position, expected_position, Vector2(0.001, 0.001))
	assert_eq(flight.heading, Vector2.RIGHT)


func test_steered_mote_turns_within_turn_rate_when_homing() -> void:
	var flight := _make_flight(Vector2.ZERO, Vector2.RIGHT, _tuning.attract_speed, 0.0)
	var delta := 0.01
	flight.age = _tuning.attract_delay - delta

	var maximum_turn := deg_to_rad(_tuning.turn_rate_degrees_per_second) * delta
	var expected_heading := Vector2.RIGHT.rotated(maximum_turn)

	flight.advance(delta, Vector2(0.0, 1000.0), _tuning.attract_delay, _tuning)

	assert_almost_eq(flight.heading, expected_heading, Vector2(0.0001, 0.0001))


func test_steered_mote_ramps_speed_toward_attract_speed_when_homing() -> void:
	var flight := _make_flight(Vector2.ZERO, Vector2.RIGHT, 0.0, 0.0)
	var delta := 0.25
	flight.age = _tuning.attract_delay

	flight.advance(delta, Vector2(1000.0, 0.0), _tuning.attract_delay + delta, _tuning)

	assert_almost_eq(flight.speed, _tuning.attract_speed * delta, 0.001)


func test_steered_mote_keeps_heading_when_target_is_at_position() -> void:
	var flight := _make_flight(Vector2(50.0, 50.0), Vector2.RIGHT, _tuning.attract_speed, 0.0)

	flight.turn_toward(flight.position, 0.1, _tuning.turn_rate_degrees_per_second)

	assert_eq(flight.heading, Vector2.RIGHT)


func test_steered_mote_turns_faster_within_turning_radius() -> void:
	var flight := _make_flight(Vector2.ZERO, Vector2.RIGHT, _tuning.attract_speed, 0.0)
	var target := Vector2(0.0, 10.0)

	flight.turn_toward(target, 0.05, _tuning.turn_rate_degrees_per_second)

	assert_almost_eq(flight.heading, Vector2.DOWN, Vector2(0.0001, 0.0001))


func test_steered_mote_trims_old_trail_points_and_interpolates_tail() -> void:
	var flight := _make_flight(Vector2.ZERO, Vector2.RIGHT, 0.0, 0.0)
	var trail_seconds := 0.5
	flight.position = Vector2(10.0, 0.0)
	flight.record_trail(1.0, trail_seconds)
	flight.position = Vector2(20.0, 0.0)

	flight.record_trail(2.0, trail_seconds)

	assert_eq(flight.trail_positions, [Vector2(10.0, 0.0), Vector2(20.0, 0.0)])
	assert_almost_eq(flight.trail_tail, Vector2(15.0, 0.0), Vector2(0.001, 0.001))


func test_steered_mote_keeps_single_point_trail_when_no_time_has_passed() -> void:
	var flight := _make_flight(Vector2(5.0, 6.0), Vector2.RIGHT, 0.0, 0.0)
	flight.position = Vector2(7.0, 8.0)

	flight.record_trail(0.0, 1.0)

	assert_eq(flight.trail_positions.size(), 1)
	assert_eq(flight.trail_positions[0], Vector2(7.0, 8.0))
	assert_eq(flight.trail_tail, Vector2(7.0, 8.0))


func test_steered_mote_holds_position_when_advance_has_zero_delta_before_spawn() -> void:
	var flight := _make_flight(Vector2(5.0, 6.0), Vector2.RIGHT, _tuning.drift_start_speed(), 10.0)

	flight.advance(0.0, Vector2(100.0, 100.0), 9.0, _tuning)

	assert_eq(flight.position, Vector2(5.0, 6.0))
	assert_eq(flight.heading, Vector2.RIGHT)
	assert_eq(flight.trail_positions.size(), 1)
	assert_eq(flight.trail_tail, flight.position)


func test_steered_mote_lands_after_attract_delay_within_landing_distance(
	row = use_parameters(landing_cases)
) -> void:
	var target := Vector2(100.0, 200.0)
	var flight := _make_flight(
		target + Vector2(row.distance, 0.0), Vector2.RIGHT, _tuning.attract_speed, 0.0
	)
	flight.age = row.age

	var landed := flight.has_landed(target, _tuning)

	assert_eq(landed, row.expected)


func test_steered_mote_packs_position_trail_tail_and_heading_for_shader() -> void:
	var flight := _make_flight(Vector2(30.0, 40.0), Vector2.UP, _tuning.attract_speed, 0.0)
	flight.position = Vector2(120.0, 80.0)
	flight.trail_tail = Vector2(100.0, 60.0)
	flight.heading = Vector2(0.6, 0.8)

	var transform := flight.packed_transform()
	var custom := flight.packed_custom_data()

	assert_eq(transform.x, flight.position)
	assert_eq(transform.y, flight.trail_tail)
	assert_eq(transform.origin, flight.heading)
	assert_gt(custom.b, 0.5)


func test_steered_mote_arrival_time_is_infinite() -> void:
	var flight := _make_flight(Vector2.ZERO, Vector2.RIGHT, 0.0, 3.0)

	assert_eq(flight.arrival_time(), INF)


func _make_flight(
	start: Vector2, heading: Vector2, speed: float, spawn_time: float
) -> SteeredSoulMoteFlight:
	return SteeredSoulMoteFlight.new(0, 1, start, heading, speed, spawn_time)
