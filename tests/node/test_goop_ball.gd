extends GutTest

const GoopBallScene: PackedScene = preload("res://scenes/balls/goop_ball.tscn")
const GOOP_POSITION: Vector2 = Vector2(250, 300)
const SPLIT_POSITION: Vector2 = Vector2(550, 300)
const CLOSING_SPEED: Vector2 = Vector2(300, 0)
const MERGE_TIMEOUT_SECONDS: float = 3.0

var _goop: GoopBall
var _split: Ball


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])

	_goop = GoopBallScene.instantiate()

	BallTracker.add_child(_goop)

	_goop.global_position = GOOP_POSITION
	_split = BallTracker.spawn_temporary(GoopBallScene, SPLIT_POSITION, Vector2.ZERO)


func after_each() -> void:
	await get_tree().process_frame


func test_split_goop_merges_into_goop_it_touches() -> void:
	_goop.linear_velocity = CLOSING_SPEED
	_split.linear_velocity = -CLOSING_SPEED

	var merged: bool = await wait_until(
		func() -> bool: return not is_instance_valid(_split), MERGE_TIMEOUT_SECONDS
	)

	assert_true(merged, "the split merges into the goop it touches")
	assert_true(is_instance_valid(_goop))
