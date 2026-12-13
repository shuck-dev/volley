extends GutTest

# Tests the free hit: a paddle strike on a ball with no rally direction to reverse.

const PADDLE_HALF_HEIGHT := 27.0
const MAX_DEGREES := 30.0
const MIN_DEGREES := 3.0


# --- direction ---
func test_return_direction_points_right_when_horizontal_sign_positive() -> void:
	var direction: Vector2 = _free_direction(1.0, Vector2(0, 10))

	assert_gt(direction.x, 0.0)


func test_return_direction_points_left_when_horizontal_sign_negative() -> void:
	var direction: Vector2 = _free_direction(-1.0, Vector2(0, 10))

	assert_lt(direction.x, 0.0)


func test_return_direction_matches_bounce_direction_angle_when_given_its_sign() -> void:
	var ball_position := Vector2(0, -PADDLE_HALF_HEIGHT / 2.0)
	var bounced: Vector2 = PaddleBounceMath.bounce_direction(
		Vector2(100, 60), ball_position, Vector2.ZERO, PADDLE_HALF_HEIGHT, MAX_DEGREES, MIN_DEGREES
	)

	var direction: Vector2 = _free_direction(-1.0, ball_position, 1.0)

	assert_almost_eq(direction.x, bounced.x, 0.001)
	assert_almost_eq(direction.y, bounced.y, 0.001)


# --- facing ---
func test_left_lane_faces_right() -> void:
	assert_eq(PaddleBounceMath.court_facing_sign(-300.0), 1.0)


func test_right_lane_faces_left() -> void:
	assert_eq(PaddleBounceMath.court_facing_sign(300.0), -1.0)


func test_zero_lane_faces_right() -> void:
	assert_eq(PaddleBounceMath.court_facing_sign(0.0), 1.0)


# --- launch velocity ---
func test_still_ball_takes_swing_speed_along_direction() -> void:
	var velocity: Vector2 = PaddleBounceMath.free_launch_velocity(
		Vector2.ZERO, Vector2.RIGHT, 200.0, 1000.0
	)

	assert_eq(velocity, Vector2(200.0, 0.0))


func test_motion_toward_paddle_is_cancelled_before_swing_adds() -> void:
	var velocity: Vector2 = PaddleBounceMath.free_launch_velocity(
		Vector2(-150.0, 40.0), Vector2.RIGHT, 200.0, 1000.0
	)

	assert_eq(velocity, Vector2(200.0, 40.0))


func test_motion_along_launch_adds_to_swing_speed() -> void:
	var velocity: Vector2 = PaddleBounceMath.free_launch_velocity(
		Vector2(150.0, 0.0), Vector2.RIGHT, 200.0, 1000.0
	)

	assert_eq(velocity, Vector2(350.0, 0.0))


func test_launch_speed_never_exceeds_max_speed() -> void:
	var velocity: Vector2 = PaddleBounceMath.free_launch_velocity(
		Vector2(900.0, 0.0), Vector2.RIGHT, 500.0, 1000.0
	)

	assert_almost_eq(velocity.length(), 1000.0, 0.01)
	assert_gt(velocity.x, 0.0)


func _free_direction(
	horizontal_sign: float, ball_position: Vector2, incoming_y_sign: float = 0.0
) -> Vector2:
	return (
		PaddleBounceMath
		. return_direction(
			horizontal_sign,
			incoming_y_sign,
			ball_position,
			Vector2.ZERO,
			PADDLE_HALF_HEIGHT,
			MAX_DEGREES,
			MIN_DEGREES,
		)
	)
