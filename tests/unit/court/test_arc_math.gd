extends GutTest

const ARC_HEIGHT_MAX := 120.0
const DELTA := 1.0 / 60.0


func test_arc_under_the_cap_keeps_the_arc_bend() -> void:
	assert_almost_eq(
		ArcMath.arc_acceleration(_launch(300.0, 20.0), ARC_HEIGHT_MAX), ArcMath.ARC_BEND, 0.001
	)


func test_downward_entry_gets_the_arc_bend() -> void:
	assert_almost_eq(
		ArcMath.arc_acceleration(Vector2(300.0, 50.0), ARC_HEIGHT_MAX), ArcMath.ARC_BEND, 0.001
	)


func test_zero_height_max_gets_no_bend() -> void:
	assert_eq(ArcMath.arc_acceleration(_launch(300.0, 45.0), 0.0), 0.0)


func test_apex_stays_under_the_cap_for_every_shot(params = use_parameters(_shots())) -> void:
	var apex: float = _fly_to_apex(_launch(params[0], params[1]), 0.0)

	assert_lte(apex, ARC_HEIGHT_MAX, "%s px/s at %s degrees" % params)


func test_capped_steep_shot_peaks_near_the_cap() -> void:
	var apex: float = _fly_to_apex(_launch(720.0, 70.0), 0.0)

	assert_gt(apex, ARC_HEIGHT_MAX * 0.9)


func test_arc_under_the_cap_keeps_its_natural_height() -> void:
	var apex: float = _fly_to_apex(_launch(300.0, 20.0), 0.0)

	assert_lt(apex, ARC_HEIGHT_MAX * 0.5)


func test_mid_arc_resolve_counts_the_height_already_climbed() -> void:
	var climbed := 100.0
	var apex: float = _fly_to_apex(_launch(720.0, 60.0), climbed)

	assert_lte(climbed + apex, ARC_HEIGHT_MAX)


func test_arc_step_holds_the_speed() -> void:
	var velocity: Vector2 = ArcMath.arc_step(_launch(500.0, 45.0), 900.0, 500.0, DELTA)

	assert_almost_eq(velocity.length(), 500.0, 0.001)


func _shots() -> Array:
	return [
		[720.0, 20.0],
		[720.0, 45.0],
		[720.0, 70.0],
		[300.0, 70.0],
		[450.0, 70.0],
		[720.0, 89.9],
		[300.0, 90.0]
	]


func _launch(speed: float, degrees: float) -> Vector2:
	var angle: float = deg_to_rad(degrees)

	return Vector2(cos(angle), -sin(angle)) * speed


func _fly_to_apex(velocity: Vector2, height_climbed: float) -> float:
	var speed: float = velocity.length()
	var acceleration: float = ArcMath.arc_acceleration(velocity, ARC_HEIGHT_MAX, height_climbed)
	var height := 0.0
	var apex := 0.0

	for frame in 600:
		velocity = ArcMath.arc_step(velocity, acceleration, speed, DELTA)
		height -= velocity.y * DELTA
		apex = maxf(apex, height)

		if velocity.y >= 0.0:
			break

	return apex
