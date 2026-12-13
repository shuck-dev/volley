extends GutTest

# Tests that paddle-contact offset drives the return angle: centre returns flat, edges steepen.

const PADDLE_HALF_HEIGHT := 27.0
const MAX_DEGREES := 30.0
const MIN_DEGREES := 3.0


func _resolve(ball_velocity: Vector2, ball_position: Vector2) -> Variant:
	return PaddleBounceMath.bounce_direction(
		ball_velocity, ball_position, Vector2.ZERO, PADDLE_HALF_HEIGHT, MAX_DEGREES, MIN_DEGREES
	)


# --- offset-driven angle ---
func test_bounce_direction_returns_within_min_angle_band_when_hit_at_centre() -> void:
	# Centre hit: the min-angle clamp keeps the bounce off pure horizontal.
	var direction: Vector2 = _resolve(Vector2(100, 60), Vector2(0, 0))

	var angle: float = atan2(absf(direction.y), absf(direction.x))

	assert_almost_eq(rad_to_deg(angle), MIN_DEGREES, 0.01)
	assert_lt(direction.x, 0.0, "rightward incoming returns leftward")


func test_bounce_direction_steepens_when_hit_at_edge_rather_than_centre() -> void:
	var centre: Vector2 = _resolve(Vector2(100, 0), Vector2(0, 0))
	var centre_slope: float = absf(centre.y / centre.x)

	# Top-edge hit (ball above paddle centre).
	var edge: Vector2 = _resolve(Vector2(100, 0), Vector2(0, -PADDLE_HALF_HEIGHT))
	var edge_slope: float = absf(edge.y / edge.x)

	assert_gt(edge_slope, centre_slope, "Edge contact should steepen the return angle")


func test_symmetric_edges_mirror() -> void:
	var top: Vector2 = _resolve(Vector2(100, 0), Vector2(0, -PADDLE_HALF_HEIGHT))
	var bottom: Vector2 = _resolve(Vector2(100, 0), Vector2(0, PADDLE_HALF_HEIGHT))

	assert_almost_eq(top.y, -bottom.y, 0.01)


func test_direction_is_unit_length() -> void:
	var direction: Vector2 = _resolve(Vector2(100, 80), Vector2(0, -PADDLE_HALF_HEIGHT))

	assert_almost_eq(direction.length(), 1.0, 0.01)


# --- centre-hit tiebreaker: incoming y-direction carries through ---
func test_bounce_direction_returns_downward_when_descending_ball_hits_centre() -> void:
	# Dead-centre on a still paddle: incoming descending y should keep the bounce descending.
	var direction: Vector2 = _resolve(Vector2(100, 60), Vector2(0, 0))

	assert_gt(direction.y, 0.0, "Descending centre hit should leave descending")

	var angle: float = atan2(direction.y, absf(direction.x))

	assert_almost_eq(rad_to_deg(angle), MIN_DEGREES, 0.01)


func test_bounce_direction_returns_upward_when_ascending_ball_hits_centre() -> void:
	var direction: Vector2 = _resolve(Vector2(100, -60), Vector2(0, 0))

	assert_lt(direction.y, 0.0, "Ascending centre hit should leave ascending")

	var angle: float = atan2(-direction.y, absf(direction.x))

	assert_almost_eq(rad_to_deg(angle), MIN_DEGREES, 0.01)


func test_bounce_direction_defaults_downward_when_horizontal_ball_hits_centre() -> void:
	# Degenerate case: both target angle and incoming y are zero. Default to +min_angle.
	var direction: Vector2 = _resolve(Vector2(100, 0), Vector2(0, 0))

	assert_gt(direction.y, 0.0, "Default tiebreaker should send bounce below horizontal")

	var angle: float = atan2(direction.y, absf(direction.x))

	assert_almost_eq(rad_to_deg(angle), MIN_DEGREES, 0.01)


func test_no_horizontal_motion_returns_null() -> void:
	var direction: Variant = PaddleBounceMath.bounce_direction(
		Vector2(0, 60), Vector2(0, 0), Vector2.ZERO, PADDLE_HALF_HEIGHT, MAX_DEGREES, MIN_DEGREES
	)

	assert_null(direction, "A ball with no horizontal velocity has no direction to reverse")


# --- free hit: direction ---
func test_return_direction_points_right_when_horizontal_sign_positive() -> void:
	var direction: Vector2 = _free_direction(1.0, Vector2(0, 10))

	assert_gt(direction.x, 0.0)


func test_return_direction_points_left_when_horizontal_sign_negative() -> void:
	var direction: Vector2 = _free_direction(-1.0, Vector2(0, 10))

	assert_lt(direction.x, 0.0)


func test_return_direction_matches_bounce_direction_angle_when_given_its_sign() -> void:
	var ball_position := Vector2(0, -PADDLE_HALF_HEIGHT / 2.0)
	var bounced: Vector2 = _resolve(Vector2(100, 60), ball_position)

	var direction: Vector2 = _free_direction(-1.0, ball_position, 1.0)

	assert_almost_eq(direction.x, bounced.x, 0.001)
	assert_almost_eq(direction.y, bounced.y, 0.001)


# --- free hit: facing ---
func test_left_lane_faces_right() -> void:
	assert_eq(PaddleBounceMath.court_facing_sign(-300.0), 1.0)


func test_right_lane_faces_left() -> void:
	assert_eq(PaddleBounceMath.court_facing_sign(300.0), -1.0)


func test_zero_lane_faces_right() -> void:
	assert_eq(PaddleBounceMath.court_facing_sign(0.0), 1.0)


# --- free hit: launch velocity ---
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
