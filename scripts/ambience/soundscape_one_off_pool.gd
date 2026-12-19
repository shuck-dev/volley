## Takes played one at a time from random points in an area, with a rest between plays.

class_name SoundscapeOneOffPool
extends Resource

## Recordings one of which plays at each firing, a fresh pick each time.
@export var takes: Array[AudioStream] = []

## Shortest rest between two plays, in seconds.
@export var minimum_gap_seconds := 8.0

## Longest rest between two plays, in seconds.
@export var maximum_gap_seconds := 20.0

## Area a play can sound from, in venue coordinates.
@export var area := Rect2()


## Seconds until the next play, from [param fraction] in the range 0 to 1.
func gap_seconds(fraction: float) -> float:
	return lerpf(minimum_gap_seconds, maximum_gap_seconds, clampf(fraction, 0.0, 1.0))


## A point inside [member area], from [param fractions] in the range 0 to 1 on each axis.
func point_at(fractions: Vector2) -> Vector2:
	return area.position + area.size * fractions.clamp(Vector2.ZERO, Vector2.ONE)
