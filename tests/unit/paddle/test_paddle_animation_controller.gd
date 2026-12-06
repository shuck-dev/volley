extends GutTest

const ControllerScript: GDScript = preload("res://scripts/core/paddle_animation_controller.gd")

const BALL_POSITION := Vector2(-580.0, 0.0)
const BALL_VELOCITY := Vector2(-200.0, 0.0)
const RACKET_POSITION := Vector2(-700.0, 0.0)


func test_zone_entry_speed_scale_is_negative_one_without_sprite_frames() -> void:
	var controller = ControllerScript.new(0.0, null)

	assert_eq(
		controller.compute_zone_entry_speed_scale(
			BALL_POSITION, BALL_VELOCITY, RACKET_POSITION, true
		),
		-1.0
	)


func test_zone_entry_speed_scale_is_negative_one_when_the_swing_animation_is_missing() -> void:
	var frames := SpriteFrames.new()
	frames.add_animation(&"swing")

	var controller = ControllerScript.new(0.0, frames)

	assert_eq(
		controller.compute_zone_entry_speed_scale(
			BALL_POSITION, BALL_VELOCITY, RACKET_POSITION, true
		),
		-1.0
	)
