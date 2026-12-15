## Hand-written digits as single strokes of light, and the maths for writing them on.

class_name LightScript
extends RefCounted

## The box each digit is written in, its width one unit.
const GLYPH_BOX := Vector2(1.0, 1.4)

# Plain arrays, since a constant Array[PackedVector2Array] built from them reads back garbage.
const _DIGIT_POINTS: Array = [
	[
		Vector2(0.55, 0.05),
		Vector2(0.25, 0.15),
		Vector2(0.1, 0.55),
		Vector2(0.18, 1.05),
		Vector2(0.45, 1.35),
		Vector2(0.75, 1.25),
		Vector2(0.9, 0.85),
		Vector2(0.88, 0.35),
		Vector2(0.68, 0.07),
		Vector2(0.45, 0.12),
	],
	[
		Vector2(0.28, 0.32),
		Vector2(0.6, 0.05),
		Vector2(0.56, 0.7),
		Vector2(0.5, 1.35),
	],
	[
		Vector2(0.15, 0.32),
		Vector2(0.38, 0.07),
		Vector2(0.72, 0.1),
		Vector2(0.84, 0.38),
		Vector2(0.68, 0.72),
		Vector2(0.35, 1.05),
		Vector2(0.1, 1.32),
		Vector2(0.5, 1.24),
		Vector2(0.92, 1.3),
	],
	[
		Vector2(0.15, 0.2),
		Vector2(0.45, 0.05),
		Vector2(0.8, 0.16),
		Vector2(0.78, 0.46),
		Vector2(0.45, 0.66),
		Vector2(0.84, 0.86),
		Vector2(0.84, 1.2),
		Vector2(0.5, 1.36),
		Vector2(0.14, 1.2),
	],
	[
		Vector2(0.72, 1.36),
		Vector2(0.66, 0.05),
		Vector2(0.1, 0.9),
		Vector2(0.95, 0.88),
	],
	[
		Vector2(0.86, 0.05),
		Vector2(0.32, 0.08),
		Vector2(0.22, 0.6),
		Vector2(0.56, 0.5),
		Vector2(0.86, 0.76),
		Vector2(0.84, 1.16),
		Vector2(0.5, 1.36),
		Vector2(0.15, 1.2),
	],
	[
		Vector2(0.76, 0.08),
		Vector2(0.36, 0.3),
		Vector2(0.13, 0.8),
		Vector2(0.26, 1.25),
		Vector2(0.6, 1.36),
		Vector2(0.86, 1.05),
		Vector2(0.7, 0.7),
		Vector2(0.36, 0.72),
		Vector2(0.16, 0.96),
	],
	[
		Vector2(0.1, 0.12),
		Vector2(0.9, 0.08),
		Vector2(0.56, 0.65),
		Vector2(0.36, 1.36),
	],
	[
		Vector2(0.62, 0.08),
		Vector2(0.26, 0.2),
		Vector2(0.3, 0.5),
		Vector2(0.75, 0.84),
		Vector2(0.76, 1.2),
		Vector2(0.46, 1.36),
		Vector2(0.18, 1.15),
		Vector2(0.3, 0.8),
		Vector2(0.75, 0.46),
		Vector2(0.8, 0.18),
		Vector2(0.6, 0.08),
	],
	[
		Vector2(0.85, 0.4),
		Vector2(0.6, 0.65),
		Vector2(0.25, 0.56),
		Vector2(0.2, 0.25),
		Vector2(0.5, 0.05),
		Vector2(0.86, 0.2),
		Vector2(0.86, 0.52),
		Vector2(0.7, 1.0),
		Vector2(0.45, 1.36),
	],
]


## One digit as the points its pen stroke passes through, inside GLYPH_BOX.
static func digit_stroke(digit: int) -> PackedVector2Array:
	var points: Array = _DIGIT_POINTS[digit]

	return PackedVector2Array(points)


## The stroke through `points` rounded into a curve, with `steps` points between each pair.
static func smooth(points: PackedVector2Array, steps: int) -> PackedVector2Array:
	if points.size() < 3 or steps < 1:
		return points

	var curve := PackedVector2Array()
	var last := points.size() - 1

	for index in last:
		var before: Vector2 = points[maxi(index - 1, 0)]
		var start: Vector2 = points[index]
		var end: Vector2 = points[index + 1]
		var after: Vector2 = points[mini(index + 2, last)]

		for step in steps:
			curve.append(_catmull_rom(before, start, end, after, float(step) / steps))

	curve.append(points[last])

	return curve


## The part of a stroke a pen has written once `progress` of its length, from 0 to 1, is done.
static func written_part(points: PackedVector2Array, progress: float) -> PackedVector2Array:
	if points.size() < 2 or progress >= 1.0:
		return points

	if progress <= 0.0:
		return PackedVector2Array()

	var remaining := _length_of(points) * progress
	var written := PackedVector2Array([points[0]])

	for index in range(1, points.size()):
		var segment_length: float = points[index - 1].distance_to(points[index])

		if remaining <= segment_length:
			written.append(points[index - 1].lerp(points[index], remaining / segment_length))

			return written

		remaining -= segment_length
		written.append(points[index])

	return written


## Which digits of `new_value`, counted from its left, differ from `old_value` at the same place.
static func changed_digits(old_value: int, new_value: int) -> Array[int]:
	var old_text := str(old_value)
	var new_text := str(new_value)
	var changed: Array[int] = []

	for index in new_text.length():
		var old_index := index - (new_text.length() - old_text.length())

		if old_index < 0 or old_text[old_index] != new_text[index]:
			changed.append(index)

	return changed


static func _catmull_rom(
	before: Vector2, start: Vector2, end: Vector2, after: Vector2, weight: float
) -> Vector2:
	var squared := weight * weight
	var cubed := squared * weight

	return (
		0.5
		* (
			2.0 * start
			+ (end - before) * weight
			+ (2.0 * before - 5.0 * start + 4.0 * end - after) * squared
			+ (3.0 * start - before - 3.0 * end + after) * cubed
		)
	)


static func _length_of(points: PackedVector2Array) -> float:
	var length := 0.0

	for index in range(1, points.size()):
		length += points[index - 1].distance_to(points[index])

	return length
