extends GutTest

const BOUND_Y := -400.0
const ARC_HEIGHT_MAX := 120.0
const LOWEST_Y := 300.0
const STEP_SECONDS := 1.0 / 120.0
const MAX_SECONDS := 4.0

var no_arrival_cases: Array = (
	ParameterFactory
	. named_parameters(
		["velocity", "max_seconds"],
		[
			[Vector2(300.0, 0.0), MAX_SECONDS],  # heading away from the line
			[Vector2(-300.0, 0.0), 0.5],  # arrives after the planning horizon
		]
	)
)


func test_flight_arrives_at_start_height_after_travel_time_when_flying_straight() -> void:
	var arrival: BallFlight.Arrival = _predict(Vector2(300.0, 0.0), Vector2(-300.0, 0.0))

	assert_almost_eq(arrival.position_y, 0.0, 0.01)
	assert_almost_eq(arrival.seconds, 1.0, 0.001)


func test_flight_arrives_bounced_back_up_when_floor_comes_first() -> void:
	var arrival: BallFlight.Arrival = _predict(Vector2(300.0, 200.0), Vector2(-300.0, 300.0))

	assert_almost_eq(arrival.position_y, 100.0, 0.01)
	assert_almost_eq(arrival.seconds, 1.0, 0.001)


func test_flight_arrives_under_arc_ceiling_when_climbing_above_bound() -> void:
	var arrival: BallFlight.Arrival = _predict(Vector2(300.0, -450.0), Vector2(-300.0, -100.0))

	assert_not_null(arrival)
	assert_gt(arrival.position_y, BOUND_Y - ARC_HEIGHT_MAX)


func test_flight_arrives_under_arc_ceiling_when_climbing_from_below_bound() -> void:
	var arrival: BallFlight.Arrival = _predict(Vector2(300.0, -350.0), Vector2(-300.0, -300.0))

	assert_not_null(arrival)
	assert_gt(arrival.position_y, BOUND_Y - ARC_HEIGHT_MAX)


func test_flight_returns_no_arrival(row = use_parameters(no_arrival_cases)) -> void:
	var arrival: BallFlight.Arrival = (
		BallFlight
		. predict_path_arrival(
			Vector2(300.0, 0.0),
			row.velocity,
			300.0,
			BOUND_Y,
			ARC_HEIGHT_MAX,
			LOWEST_Y,
			0.0,
			STEP_SECONDS,
			row.max_seconds,
		)
	)

	assert_null(arrival)


func _predict(position: Vector2, velocity: Vector2) -> BallFlight.Arrival:
	return (
		BallFlight
		. predict_path_arrival(
			position,
			velocity,
			velocity.length(),
			BOUND_Y,
			ARC_HEIGHT_MAX,
			LOWEST_Y,
			0.0,
			STEP_SECONDS,
			MAX_SECONDS,
		)
	)
