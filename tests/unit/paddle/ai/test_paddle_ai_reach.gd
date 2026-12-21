extends GutTest

const MAX_SPEED := 420.0
const ACCELERATION := 1000.0
const AIRBORNE := Vector2(-39.0, -39.0)
const GROUNDED := Vector2(8.58, 59.29)
const CONTACT_MARGIN := 75.0
const SETTLE_DISTANCE := 8.0
const TOP := -500.0
const BOTTOM := 265.0

var move_cases: Array = (
	ParameterFactory
	. named_parameters(
		["current_position", "current_velocity", "target_position", "seconds", "moves"],
		[
			[0.0, 0.0, 100.0, 0.2, false],  # too far in too little time from rest
			[0.0, 0.0, 100.0, 0.5, true],  # reaches after accelerating to full speed
			[0.0, 0.0, 100.0, 0.0, false],  # no time to cross a gap
			[0.0, 420.0, 300.0, 0.5, false],  # already at full speed, still too far
			[0.0, 420.0, 300.0, 0.8, true],  # full speed covers it in time
			[0.0, -300.0, 50.0, 0.2, false],  # moving away with no time to reverse
			[0.0, -300.0, 50.0, 2.0, true],  # reversing still leaves time to arrive
			[10.0, 0.0, 10.0, 0.0, true],  # already at target
		]
	)
)

var target_cases: Array = (
	ParameterFactory
	. named_parameters(
		["current_y", "arrival_y", "grounded", "expected"],
		[
			[100.0, 100.0, false, 100.0],  # stays inside window
			[-100.0, 100.0, false, 72.0],  # moves down to window
			[300.0, 100.0, false, 206.0],  # moves up to window
			[-600.0, -520.0, false, -500.0],  # clips at top bound
			[300.0, 250.0, false, 265.0],  # clips at floor bound
			[260.0, 350.0, true, 265.0],  # grounded low ball
			[260.0, 100.0, true, NAN],  # grounded window misses bottom
			[265.4, 361.3, true, 265.4],  # grounded 0.4 px past the floor bound holds still
			[266.1, 361.3, true, 265.0],  # grounded just past the overshoot tolerance clamps back
		]
	)
)

var can_meet_cases: Array = (
	ParameterFactory
	. named_parameters(
		["arrival_y", "current_y", "current_velocity", "seconds", "meets"],
		[
			[100.0, 0.0, 0.0, 1.0, true],  # standing ball reachable in time
			[300.0, 0.0, 0.0, 0.05, false],  # low ball too far in too little time
			[350.0, 260.0, 0.0, 0.2, true],  # grounded low ball within reach
			[-600.0, -400.0, 0.0, 0.1, false],  # ball above court bounds
			[361.3, 265.4, 0.0, 0.02, true],  # grounded 0.4 px past the floor bound at contact
		]
	)
)


func test_paddle_ai_reach_moves_to_target(row = use_parameters(move_cases)) -> void:
	assert_eq(
		(
			PaddleAIReach
			. can_move_to(
				row.current_position,
				row.current_velocity,
				row.target_position,
				row.seconds,
				MAX_SPEED,
				ACCELERATION,
			)
		),
		row.moves,
	)


func test_paddle_ai_reach_targets_hit_window(row = use_parameters(target_cases)) -> void:
	var reach: PaddleAIReach = _reach(row.arrival_y)

	var target: float = reach.target_y(row.current_y, row.grounded)

	if is_nan(row.expected):
		assert_true(is_nan(target))

		return

	assert_almost_eq(target, row.expected, 0.001)


func test_paddle_ai_reach_meets_arrival(row = use_parameters(can_meet_cases)) -> void:
	var reach: PaddleAIReach = _reach(row.arrival_y)

	assert_eq(
		reach.can_meet(row.current_y, row.current_velocity, row.seconds, MAX_SPEED, ACCELERATION),
		row.meets,
	)


func test_paddle_ai_reach_has_no_target_when_settle_exceeds_contact() -> void:
	var reach: PaddleAIReach = _reach(100.0, 4.0, SETTLE_DISTANCE)

	assert_true(is_nan(reach.target_y(-100.0)))


func test_paddle_ai_reach_cannot_move_without_speed_or_acceleration() -> void:
	assert_false(PaddleAIReach.can_move_to(0.0, 0.0, 100.0, 1.0, 0.0, ACCELERATION))
	assert_false(PaddleAIReach.can_move_to(0.0, 0.0, 100.0, 1.0, MAX_SPEED, 0.0))


func _reach(
	arrival_y: float,
	contact_margin: float = CONTACT_MARGIN,
	settle_distance: float = SETTLE_DISTANCE,
) -> PaddleAIReach:
	return PaddleAIReach.new(
		arrival_y, AIRBORNE, GROUNDED, contact_margin, settle_distance, TOP, BOTTOM
	)
