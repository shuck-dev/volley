extends GutTest

# Tests for PaddleSwingMath: pure math for the swing-anticipation speed scale.

const PaddleSwingMath: GDScript = preload("res://scripts/core/paddle_swing_math.gd")

const CONTACT_FRAME_INDEX := 3
const BASE_FPS := 5.0
const MAX_SPEED_SCALE := 3.0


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


func test_speed_scale_doubles_when_contact_time_is_half_the_natural_duration() -> void:
	var speed_scale: float = PaddleSwingMath.speed_scale_for_contact_time(
		0.3, CONTACT_FRAME_INDEX, BASE_FPS, MAX_SPEED_SCALE
	)

	assert_almost_eq(speed_scale, 2.0, 0.001)


func test_speed_scale_clamps_to_the_max_for_a_very_close_ball() -> void:
	var speed_scale: float = PaddleSwingMath.speed_scale_for_contact_time(
		0.01, CONTACT_FRAME_INDEX, BASE_FPS, MAX_SPEED_SCALE
	)

	assert_eq(speed_scale, MAX_SPEED_SCALE)


func test_speed_scale_is_the_max_when_contact_is_at_the_animation_start() -> void:
	var speed_scale: float = PaddleSwingMath.speed_scale_for_contact_time(
		0.3, 0, BASE_FPS, MAX_SPEED_SCALE
	)

	assert_eq(speed_scale, MAX_SPEED_SCALE)


func test_speed_scale_is_the_max_when_base_fps_is_not_positive() -> void:
	var speed_scale: float = PaddleSwingMath.speed_scale_for_contact_time(
		0.3, CONTACT_FRAME_INDEX, 0.0, MAX_SPEED_SCALE
	)

	assert_eq(speed_scale, MAX_SPEED_SCALE)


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


func test_wind_up_fits_when_contact_is_at_the_animation_start() -> void:
	assert_true(PaddleSwingMath.wind_up_fits(0.0, 0, 4.0, MAX_SPEED_SCALE))


func test_wind_up_does_not_fit_when_base_fps_is_not_positive() -> void:
	assert_false(PaddleSwingMath.wind_up_fits(1.0, 3, 0.0, MAX_SPEED_SCALE))


func test_speed_scale_never_drops_below_normal_for_a_distant_ball() -> void:
	assert_eq(
		PaddleSwingMath.speed_scale_for_contact_time(
			10.0, CONTACT_FRAME_INDEX, BASE_FPS, MAX_SPEED_SCALE
		),
		1.0
	)


func test_swing_with_no_wind_up_waits_until_contact() -> void:
	assert_true(PaddleSwingMath.can_wait_for_wind_up(0.25, 0, 4.0))
	assert_false(PaddleSwingMath.can_wait_for_wind_up(0.0, 0, 4.0))


func test_swing_without_a_frame_rate_waits_until_contact() -> void:
	assert_true(PaddleSwingMath.can_wait_for_wind_up(0.25, 3, 0.0))


func test_wind_up_fits_up_to_exactly_the_max_speed() -> void:
	assert_true(PaddleSwingMath.wind_up_fits(1.0, 3, 4.0, MAX_SPEED_SCALE))
	assert_true(PaddleSwingMath.wind_up_fits(0.25, 3, 4.0, MAX_SPEED_SCALE))


func test_wind_up_does_not_fit_a_ball_too_close_for_the_max_speed() -> void:
	assert_false(PaddleSwingMath.wind_up_fits(0.125, 3, 4.0, MAX_SPEED_SCALE))
	assert_false(PaddleSwingMath.wind_up_fits(0.0, 3, 4.0, MAX_SPEED_SCALE))


func test_swing_waits_until_contact_is_one_wind_up_away() -> void:
	assert_true(PaddleSwingMath.can_wait_for_wind_up(1.0, 3, 4.0))
	assert_false(PaddleSwingMath.can_wait_for_wind_up(0.75, 3, 4.0))
