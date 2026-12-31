## Measures the drawn part of a character's frames, leaving out the empty margin around it.

class_name DrawnBounds
extends RefCounted

# Reading a texture back from the graphics card is slow, so each is measured once.
var _drawn_regions: Dictionary[Texture2D, Rect2] = {}


## Returns the drawn rectangle in pixels on court, from the sprite's position.
func measure(sprite: AnimatedSprite2D, animation: StringName, frame: int) -> Rect2:
	var texture: Texture2D = sprite.sprite_frames.get_frame_texture(animation, frame)

	if texture == null:
		return Rect2()

	var drawn_region: Rect2 = _drawn_region(texture)
	var texture_corner: Vector2 = sprite.offset - texture.get_size() / 2.0

	return Rect2(
		(texture_corner + drawn_region.position) * sprite.scale, drawn_region.size * sprite.scale
	)


## Returns the drawn rectangle of the frame the sprite is showing.
func measure_shown(sprite: AnimatedSprite2D) -> Rect2:
	return measure(sprite, sprite.animation, sprite.frame)


func _drawn_region(texture: Texture2D) -> Rect2:
	if not _drawn_regions.has(texture):
		_drawn_regions[texture] = Rect2(texture.get_image().get_used_rect())

	return _drawn_regions[texture]
