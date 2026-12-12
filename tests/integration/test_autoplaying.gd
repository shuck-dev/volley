extends GutTest

const CourtScene: PackedScene = preload("res://scenes/court.tscn")
const TagScene: PackedScene = preload("res://scenes/hud/bar_tag.tscn")
const AutoIndicatorScript: GDScript = preload("res://scripts/court/auto_indicator.gd")

var _court: Court
var _tag: BarTag


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	InputTestHelpers.use_real_input(self)

	_court = CourtScene.instantiate()
	add_child_autofree(_court)

	var anchor := Control.new()
	add_child_autofree(anchor)

	_tag = TagScene.instantiate()
	_tag.rises_from = anchor
	add_child_autofree(_tag)

	var indicator: Node = AutoIndicatorScript.new()
	indicator.court = _court
	indicator.tag = _tag
	indicator.anchor = anchor
	add_child_autofree(indicator)

	await get_tree().physics_frame


func after_each() -> void:
	await get_tree().process_frame


func test_pressing_the_autoplay_key_with_no_ball_in_play_raises_the_autoplay_tag() -> void:
	assert_eq(BallTracker.count_balls_in_play(), 0, "precondition: no ball is in play")

	await InputTestHelpers.hold_key(self, KEY_SPACE, 1)

	assert_true(_tag.visible)
	assert_eq(_tag.label.text, "Autoplay on")


func test_autoplay_drives_sam_to_return_the_next_ball_when_switched_on_with_no_ball_in_play(
) -> void:
	await InputTestHelpers.hold_key(self, KEY_SPACE, 1)

	var ball: Ball = BallTestHelpers.put_ball_in_play(
		"ball_alpha", Vector2(-200, -300), Vector2(-600, 0)
	)

	var returned: bool = await wait_until(
		func() -> bool: return is_instance_valid(ball) and ball.linear_velocity.x > 0.0, 5.0
	)

	assert_true(returned, "Sam sends the ball back without the player moving")
