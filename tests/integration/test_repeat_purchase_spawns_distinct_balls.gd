extends GutTest

const ShopItemScene: PackedScene = preload("res://scenes/shop_item.tscn")
const StandardBall: BallDefinition = preload("res://resources/items/standard_ball.tres")
const SHOP_PRESS_POSITION: Vector2 = Vector2(1200, 900)
const FIRST_DROP_POSITION: Vector2 = Vector2(100, 50)
const SECOND_DROP_POSITION: Vector2 = Vector2(200, 60)

var _drag: ItemDragController
var _item: ShopItem


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [StandardBall])
	InputTestHelpers.use_real_input(self)

	_drag = ItemDragController.new()
	add_child_autofree(_drag)

	BallTestHelpers.make_drop_targets(self)

	_item = ShopItemScene.instantiate()
	_item.drag_controller = _drag
	add_child_autofree(_item)
	_item.configure(StandardBall)


func after_each() -> void:
	await get_tree().process_frame


func _buy_while_held_and_release_at(court_position: Vector2) -> void:
	await InputTestHelpers.press_at(self, SHOP_PRESS_POSITION)

	assert_true(_item.accept_payment(), "a paid-for ball should be handed to the drag controller")

	await InputTestHelpers.release_at(
		self, InputTestHelpers.screen_position_of(self, court_position)
	)

	_item.complete_purchase()


func test_second_purchase_released_on_court_spawns_a_second_distinct_ball() -> void:
	await _buy_while_held_and_release_at(FIRST_DROP_POSITION)

	var first_balls: Array[Ball] = BallTracker.get_balls()

	assert_eq(first_balls.size(), 1)

	var first_ball: Ball = first_balls[0]
	var position_before: Vector2 = first_ball.global_position
	var speed: float = first_ball.linear_velocity.length()
	var physics_frames_before: int = Engine.get_physics_frames()

	await _buy_while_held_and_release_at(SECOND_DROP_POSITION)

	var elapsed_ticks: int = Engine.get_physics_frames() - physics_frames_before
	var max_drift: float = speed * (elapsed_ticks + 1) / Engine.physics_ticks_per_second

	assert_eq(BallManager.get_owned_count(StandardBall.key), 2)

	assert_true(
		is_instance_valid(first_ball),
		"the first purchased ball should not be replaced or freed by the second purchase",
	)

	assert_lte(
		first_ball.global_position.distance_to(position_before),
		max_drift,
		"the first ball only travels under its own velocity, never to the second drop",
	)

	var balls_on_court: int = 0

	for ball: Ball in BallTracker.get_balls():
		if BallManager.is_on_court(ball.ball_key):
			balls_on_court += 1

	assert_eq(balls_on_court, 2, "both purchased balls should be distinct and both on the court")


func test_taking_a_purchase_back_leaves_the_ball_unowned() -> void:
	assert_true(_item.accept_payment())
	assert_eq(BallManager.get_owned_count(StandardBall.key), 1)

	_item.take_back()

	assert_eq(BallManager.get_owned_count(StandardBall.key), 0)
	assert_true(_item.visible, "a ball handed back returns to the shelf")
