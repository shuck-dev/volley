extends GutTest

const ARC_HEIGHT_MAX := 120.0
const DELTA := 1.0 / 60.0


func test_arc_acceleration_returns_the_arc_bend_when_under_the_cap() -> void:
	assert_almost_eq(
		ArcMath.arc_acceleration(_launch(300.0, 20.0), ARC_HEIGHT_MAX), ArcMath.ARC_BEND, 0.001
	)


func test_arc_acceleration_returns_the_arc_bend_when_entry_is_downward() -> void:
	assert_almost_eq(
		ArcMath.arc_acceleration(Vector2(300.0, 50.0), ARC_HEIGHT_MAX), ArcMath.ARC_BEND, 0.001
	)


func test_arc_acceleration_returns_zero_when_height_max_is_zero() -> void:
	assert_eq(ArcMath.arc_acceleration(_launch(300.0, 45.0), 0.0), 0.0)


func test_arc_acceleration_returns_a_finite_bend_when_climbing_at_the_cap() -> void:
	var bend: float = ArcMath.arc_acceleration(_launch(720.0, 45.0), ARC_HEIGHT_MAX, ARC_HEIGHT_MAX)

	assert_gt(bend, ArcMath.ARC_BEND)
	assert_true(is_finite(bend))


func test_apex_stays_under_the_cap_for_every_shot(params = use_parameters(_shots())) -> void:
	var apex: float = _fly_to_apex(_launch(params[0], params[1]), 0.0)

	assert_lte(apex, ARC_HEIGHT_MAX, "%s px/s at %s degrees" % params)


func test_apex_stays_under_the_cap_after_crossing_the_bound_mid_frame() -> void:
	var apex: float = _fly_to_apex(_launch(720.0, 70.0), 12.0)

	assert_lte(apex, ARC_HEIGHT_MAX)


func test_apex_peaks_near_the_cap_when_a_steep_shot_is_capped() -> void:
	var apex: float = _fly_to_apex(_launch(720.0, 70.0), 0.0)

	assert_gt(apex, ARC_HEIGHT_MAX * 0.9, "a capped arc should reach most of the way up")


func test_apex_keeps_its_natural_height_when_the_arc_is_under_the_cap() -> void:
	var apex: float = _fly_to_apex(_launch(300.0, 20.0), 0.0)

	assert_lt(apex, ARC_HEIGHT_MAX * 0.5, "a low drive should stay well under the cap")


func test_apex_counts_the_height_already_climbed_when_resolving_mid_arc() -> void:
	var apex: float = _fly_to_apex(_launch(720.0, 60.0), 100.0)

	assert_lte(apex, ARC_HEIGHT_MAX)


func test_arc_step_holds_the_speed() -> void:
	var velocity: Vector2 = ArcMath.arc_step(
		_launch(500.0, 45.0), 500.0, ARC_HEIGHT_MAX, 0.0, DELTA
	)

	assert_almost_eq(velocity.length(), 500.0, 0.001)


func test_arc_step_turns_the_climb_downward() -> void:
	var launch: Vector2 = _launch(500.0, 45.0)
	var velocity: Vector2 = ArcMath.arc_step(launch, 500.0, ARC_HEIGHT_MAX, 0.0, DELTA)

	assert_gt(velocity.y, launch.y)


func test_arc_step_slows_a_dead_vertical_climb() -> void:
	var velocity: Vector2 = ArcMath.arc_step(
		Vector2(0.0, -300.0), 300.0, ARC_HEIGHT_MAX, 0.0, DELTA
	)

	assert_eq(velocity.x, 0.0)
	assert_gt(velocity.y, -300.0)


func _shots() -> Array:
	return [
		[720.0, 20.0],
		[720.0, 28.0],
		[720.0, 30.0],
		[720.0, 45.0],
		[720.0, 70.0],
		[720.0, 89.9],
		[720.0, 89.99],
		[300.0, 70.0],
		[450.0, 70.0],
		[300.0, 90.0],
	]


func _launch(speed: float, degrees: float) -> Vector2:
	var angle: float = deg_to_rad(degrees)

	return Vector2(cos(angle), -sin(angle)) * speed


func _fly_to_apex(velocity: Vector2, start_height: float) -> float:
	var speed: float = velocity.length()
	var height: float = start_height
	var apex: float = start_height

	for frame in 600:
		velocity = ArcMath.arc_step(velocity, speed, ARC_HEIGHT_MAX, height, DELTA)
		height -= velocity.y * DELTA
		apex = maxf(apex, height)

		if velocity.y >= 0.0:
			break

	return apex
