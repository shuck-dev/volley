extends GutTest

const ControllerScript: GDScript = preload(
	"res://scripts/core/paddle/paddle_animation_controller.gd"
)

const BALL_POSITION := Vector2(-580.0, 0.0)
const BALL_VELOCITY := Vector2(-200.0, 0.0)
const RACKET_POSITION := Vector2(-700.0, 0.0)
const SWING_FPS := 5.0
const SWING_FRAME_COUNT := 5


func _swing_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.add_animation(&"swing_grounded")
	frames.set_animation_speed(&"swing_grounded", SWING_FPS)

	for _frame in SWING_FRAME_COUNT:
		frames.add_frame(&"swing_grounded", PlaceholderTexture2D.new())

	return frames


func test_anticipated_swing_speed_scale_is_negative_one_when_there_are_no_sprite_frames() -> void:
	var controller = ControllerScript.new(0.0, null)

	assert_eq(
		controller.anticipated_swing_speed_scale(
			BALL_POSITION, BALL_VELOCITY, RACKET_POSITION, true
		),
		-1.0
	)


func test_anticipated_swing_speed_scale_is_negative_one_when_the_swing_animation_is_missing(
) -> void:
	var frames := SpriteFrames.new()
	frames.add_animation(&"swing")

	var controller = ControllerScript.new(0.0, frames)

	assert_eq(
		controller.anticipated_swing_speed_scale(
			BALL_POSITION, BALL_VELOCITY, RACKET_POSITION, true
		),
		-1.0
	)


func test_anticipated_swing_waits_when_the_ball_is_further_than_the_wind_up() -> void:
	var controller = ControllerScript.new(0.0, _swing_frames())

	assert_eq(
		controller.anticipated_swing_speed_scale(
			BALL_POSITION, BALL_VELOCITY, RACKET_POSITION, true
		),
		-1.0
	)


func test_anticipated_swing_speeds_up_for_a_ball_inside_the_wind_up() -> void:
	var controller = ControllerScript.new(0.0, _swing_frames())

	assert_gt(
		controller.anticipated_swing_speed_scale(
			RACKET_POSITION + Vector2(100.0, 0.0), Vector2(-1000.0, 0.0), RACKET_POSITION, true
		),
		1.0
	)


func test_anticipated_swing_leaves_a_ball_too_close_for_the_max_speed_to_contact() -> void:
	var controller = ControllerScript.new(0.0, _swing_frames())

	assert_eq(
		controller.anticipated_swing_speed_scale(
			RACKET_POSITION + Vector2(10.0, 0.0), Vector2(-1000.0, 0.0), RACKET_POSITION, true
		),
		-1.0
	)


func test_contact_frame_for_reads_the_paddle_stats() -> void:
	var controller = ControllerScript.new(0.0, _swing_frames())

	assert_eq(
		controller.contact_frame_for(&"swing_grounded"),
		GameRules.paddle.swing_contact_frames[&"swing_grounded"]
	)


func test_contact_frame_for_is_zero_when_the_animation_is_missing() -> void:
	var controller = ControllerScript.new(0.0, _swing_frames())

	assert_eq(controller.contact_frame_for(&"swing_flying"), 0)


func test_grounded_swing_covers_standing_and_crouched_swings_only() -> void:
	assert_true(ControllerScript.is_grounded_swing(&"swing_grounded"))
	assert_true(ControllerScript.is_grounded_swing(&"swing_grounded_low"))
	assert_false(ControllerScript.is_grounded_swing(&"swing_flying"))
	assert_false(ControllerScript.is_grounded_swing(&"ready_grounded"))
