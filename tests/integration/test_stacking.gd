extends GutTest

const FLOOR_Y: float = 200.0
const BALL_SPACING: float = 80.0
const SETTLE_FRAMES: int = 180
const FALL_FRAMES: int = 60


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	_make_floor()

	await get_tree().process_frame


func test_balls_resting_on_a_released_ball_drop_into_its_place() -> void:
	var stack: Array[Ball] = []

	for index in 3:
		var key: String = BallManager.take("ball_alpha")
		var position := Vector2(0.0, FLOOR_Y - BALL_SPACING * (index + 1))

		stack.append(BallTracker.release_into_rest(key, position, Vector2.ZERO))

	await wait_physics_frames(SETTLE_FRAMES)

	var bottom_settled_y: float = stack[0].global_position.y
	var middle_settled_y: float = stack[1].global_position.y

	BallTracker.release_ball(stack[0].ball_key)

	await wait_physics_frames(FALL_FRAMES)

	assert_almost_eq(stack[1].global_position.y, bottom_settled_y, 1.0)
	assert_almost_eq(stack[2].global_position.y, middle_settled_y, 1.0)


func _make_floor() -> void:
	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(0.0, FLOOR_Y + 20.0)

	floor_body.add_child(BallTestHelpers.attach_rect_shape(Vector2(2000.0, 40.0)))

	add_child_autofree(floor_body)
