## An older drawing of a character, held in the newer one's pose with their feet on one line.

class_name OnionSkinOverlay
extends AnimatedSprite2D

## The tint that lets the newer drawing show through.
@export var see_through_tint := Color(0.3, 0.9, 1.0, 0.5)

## The newer drawing.
var character: AnimatedSprite2D

## Measures both drawings.
var drawn_bounds: DrawnBounds


# Physics ticks keep the older drawing in step with the interpolated character.
func _physics_process(_delta: float) -> void:
	match_character()


## Takes the character's pose and stands on the same line as its drawn feet.
func match_character() -> void:
	_match_pose()

	var character_feet: float = drawn_bounds.measure_shown(character).end.y
	var own_feet: float = drawn_bounds.measure_shown(self).end.y

	position = character.position + Vector2(0.0, character_feet - own_feet)


## Draws in the see-through tint, or solid in the drawing's own colours.
func set_see_through(is_see_through: bool) -> void:
	modulate = see_through_tint if is_see_through else Color.WHITE


func _match_pose() -> void:
	var pose: StringName = character.animation

	if not sprite_frames.has_animation(pose):
		return

	animation = pose
	frame = mini(character.frame, sprite_frames.get_frame_count(pose) - 1)
