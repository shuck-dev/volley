extends GutTest

# Tests for PaddleSwingMath: pure math for when and how fast a swing meets the ball.

const PaddleSwingMath: GDScript = preload("res://scripts/core/paddle/paddle_swing_math.gd")

const MAX_SPEED_SCALE := 3.0

# A 3-frame wind-up at 4 fps takes 0.75s.
var speed_scale_cases: Array = (
	ParameterFactory
	. named_parameters(
		["time_to_contact", "contact_frame", "fps", "expected"],
		[
			[1.0, 3, 4.0, -1.0],  # further than a wind-up away: wait
			[0.75, 3, 4.0, 1.0],  # one wind-up away: start at normal speed
			[0.375, 3, 4.0, 2.0],  # closer: speed up
			[0.25, 3, 4.0, 3.0],  # exactly the cap
			[0.125, 3, 4.0, -1.0],  # too close even at the cap: leave it to contact
			[0.0, 3, 4.0, -1.0],  # contact is now
			[0.5, 0, 4.0, -1.0],  # no wind-up to play
			[0.0, 0, 4.0, -1.0],  # no wind-up, even at contact: the contact swing covers it
			[0.5, 3, 0.0, -1.0],  # a swing authored at 0 fps never plays
		]
	)
)

# With a default of 1 and 5 frames, null meaning swing_flying has no entry.
var contact_frame_cases: Array = (
	ParameterFactory
	. named_parameters(
		["table_entry", "expected"],
		[
			[4, 4],  # reads the entry
			[null, 1],  # unlisted animation falls back to the default
			[5, 5],  # a boundary at the frame count is kept
			[9, 5],  # past the frame count clamps to it
			[-2, 0],  # negative clamps to the first frame
		]
	)
)


func test_time_to_contact_computes_seconds_from_distance_and_speed() -> void:
	var seconds: float = PaddleSwingMath.time_to_contact(
		Vector2(-700.0, 0.0), Vector2(-580.0, 0.0), Vector2(-200.0, 0.0)
	)

	assert_almost_eq(seconds, 0.6, 0.001)


func test_time_to_contact_accounts_for_a_diagonal_approach() -> void:
	# 60-80-100 triangle: straight-line distance 100 at speed 100 gives 1.0s.
	var seconds: float = PaddleSwingMath.time_to_contact(
		Vector2(-700.0, 0.0), Vector2(-640.0, -80.0), Vector2(-60.0, 80.0)
	)

	assert_almost_eq(seconds, 1.0, 0.001)


func test_time_to_contact_returns_negative_one_when_ball_is_effectively_stationary() -> void:
	var seconds: float = PaddleSwingMath.time_to_contact(
		Vector2(-700.0, 0.0), Vector2(-580.0, 0.0), Vector2(0.5, 0.0)
	)

	assert_eq(seconds, -1.0)


func test_anticipated_speed_scale(row = use_parameters(speed_scale_cases)) -> void:
	assert_eq(
		PaddleSwingMath.anticipated_speed_scale(
			row.time_to_contact, row.contact_frame, row.fps, MAX_SPEED_SCALE
		),
		row.expected
	)


func test_resolve_contact_frame(row = use_parameters(contact_frame_cases)) -> void:
	var table: Dictionary[StringName, int] = {}

	if row.table_entry != null:
		table[&"swing_flying"] = row.table_entry

	assert_eq(PaddleSwingMath.resolve_contact_frame(table, &"swing_flying", 1, 5), row.expected)
