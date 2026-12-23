extends GutTest

const CURVE_START := Vector2(10.0, 20.0)
const CURVE_CONTROL := Vector2(70.0, 120.0)
const CURVE_END := Vector2(200.0, 20.0)
const SPAWN_TIME := 3.0
const SECONDS := 4.0

var progress_cases: Array = (
	ParameterFactory
	. named_parameters(
		["clock", "expected"],
		[
			[SPAWN_TIME - 1.0, 0.0],  # before spawn clamps to start
			[SPAWN_TIME, 0.0],  # at spawn
			[SPAWN_TIME + SECONDS * 0.25, 0.25],  # quarter way
			[SPAWN_TIME + SECONDS, 1.0],  # at arrival
			[SPAWN_TIME + SECONDS + 1.0, 1.0],  # after arrival clamps to end
		]
	)
)

var _curve: SoulMoteCurve


func before_all() -> void:
	_curve = SoulMoteCurve.new(CURVE_START, CURVE_CONTROL, CURVE_END)


func test_flight_arrival_time_adds_seconds_to_spawn_time() -> void:
	var flight := _make_flight()

	assert_eq(flight.arrival_time(), SPAWN_TIME + SECONDS)


func test_flight_progress_clamps_to_curve_bounds(row = use_parameters(progress_cases)) -> void:
	var flight := _make_flight()

	assert_almost_eq(flight.progress_at(row.clock), row.expected, 0.001)


func test_flight_packs_curve_and_time_for_shader() -> void:
	var flight := _make_flight()

	var transform := flight.packed_transform()
	var custom := flight.packed_custom_data()

	assert_eq(transform.x, CURVE_START)
	assert_eq(transform.y, CURVE_END)
	assert_eq(transform.origin, Vector2(SPAWN_TIME, SECONDS))
	assert_almost_eq(custom.r, CURVE_CONTROL.x, 0.001)
	assert_almost_eq(custom.g, CURVE_CONTROL.y, 0.001)
	assert_lt(custom.b, 0.5)


func test_flight_draws_at_curve_position_for_clock_and_ends_at_curve_end() -> void:
	var flight := _make_flight()
	var expected_midpoint := _curve.point_at(0.5)

	assert_eq(flight.position_at(SPAWN_TIME + SECONDS * 0.5), expected_midpoint)
	assert_eq(flight.end_position(), CURVE_END)


func _make_flight() -> SoulMoteFlight:
	return SoulMoteFlight.new(2, 7, _curve, SPAWN_TIME, SECONDS)
