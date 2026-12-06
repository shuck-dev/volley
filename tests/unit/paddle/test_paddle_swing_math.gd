extends GutTest

# Tests for PaddleSwingMath: pure math for when and where a swing opens.

const PaddleSwingMath: GDScript = preload("res://scripts/core/paddle_swing_math.gd")

const CONTACT_FRAME_INDEX := 3
const BASE_FPS := 5.0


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


func test_resolve_contact_frame_reads_the_table_entry() -> void:
	var table: Dictionary[StringName, int] = {&"swing_flying": 4}

	assert_eq(PaddleSwingMath.resolve_contact_frame(table, &"swing_flying", 1, 5), 4)


func test_resolve_contact_frame_falls_back_to_the_default_for_an_unlisted_animation() -> void:
	var table: Dictionary[StringName, int] = {&"swing_flying": 4}

	assert_eq(PaddleSwingMath.resolve_contact_frame(table, &"swing", 1, 3), 1)


func test_resolve_contact_frame_keeps_a_boundary_at_the_frame_count() -> void:
	var table: Dictionary[StringName, int] = {&"swing_flying": 5}

	assert_eq(PaddleSwingMath.resolve_contact_frame(table, &"swing_flying", 1, 5), 5)


func test_resolve_contact_frame_clamps_past_the_frame_count() -> void:
	var table: Dictionary[StringName, int] = {&"swing_flying": 9}

	assert_eq(PaddleSwingMath.resolve_contact_frame(table, &"swing_flying", 1, 5), 5)


func test_resolve_contact_frame_clamps_a_negative_entry_to_the_first_frame() -> void:
	var table: Dictionary[StringName, int] = {&"swing_flying": -2}

	assert_eq(PaddleSwingMath.resolve_contact_frame(table, &"swing_flying", 1, 5), 0)


func test_swing_waits_while_contact_is_further_than_the_wind_up() -> void:
	assert_eq(PaddleSwingMath.swing_start_offset(1.0, 3, 4.0), -1.0)


func test_swing_opens_at_the_start_when_contact_is_one_wind_up_away() -> void:
	assert_eq(PaddleSwingMath.swing_start_offset(0.75, 3, 4.0), 0.0)


func test_swing_opens_part_way_through_the_wind_up_for_a_closer_ball() -> void:
	assert_eq(PaddleSwingMath.swing_start_offset(0.25, 3, 4.0), 0.5)


func test_swing_opens_on_the_contact_frame_at_contact() -> void:
	assert_eq(PaddleSwingMath.swing_start_offset(0.0, 3, 4.0), 0.75)


func test_swing_opens_on_the_contact_frame_when_contact_has_passed() -> void:
	assert_eq(PaddleSwingMath.swing_start_offset(-0.5, 3, 4.0), 0.75)


func test_swing_with_no_wind_up_waits_until_contact() -> void:
	assert_eq(PaddleSwingMath.swing_start_offset(0.25, 0, 4.0), -1.0)
	assert_eq(PaddleSwingMath.swing_start_offset(0.0, 0, 4.0), 0.0)


func test_swing_without_a_frame_rate_waits_until_contact() -> void:
	assert_eq(PaddleSwingMath.swing_start_offset(0.25, 3, 0.0), -1.0)
