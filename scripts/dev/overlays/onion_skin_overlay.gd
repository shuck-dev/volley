## A see-through older drawing of a character, held in the pose of the newer one beneath it.

class_name OnionSkinOverlay
extends AnimatedSprite2D

const LOW_STANCE_SUFFIX := "_low"

## The newer drawing.
var character: AnimatedSprite2D

var _drawn_bounds := DrawnBounds.new()


# Physics ticks keep the older drawing in step with the interpolated character.
func _physics_process(_delta: float) -> void:
	if visible:
		match_character()


## Takes the character's pose and stands on the same line as its drawn feet.
func match_character() -> void:
	_match_pose()

	var character_feet: float = _drawn_bounds.measure_shown(character).end.y
	var own_feet: float = _drawn_bounds.measure_shown(self).end.y

	position = character.position + Vector2(0.0, character_feet - own_feet)


## Returns the older drawing's size in the character's pose, in pixels on court.
func drawn_size() -> Vector2:
	_match_pose()

	return _drawn_bounds.measure_shown(self).size


# The older drawing has no low stances, so it stands for them.
func _match_pose() -> void:
	var pose: StringName = character.animation

	if not sprite_frames.has_animation(pose):
		pose = StringName(String(pose).trim_suffix(LOW_STANCE_SUFFIX))

	if not sprite_frames.has_animation(pose):
		return

	animation = pose
	frame = mini(character.frame, sprite_frames.get_frame_count(pose) - 1)
