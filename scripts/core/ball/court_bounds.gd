## The limits that shape a ball's flight on the court.

class_name CourtBounds
extends RefCounted

## World y above which a ball in play arcs.
var soul_bound_y := 0.0

## Most an arc climbs above the soul bound, in pixels.
var arc_height_max := 0.0

## Top edge of the court floor's collider.
var floor_y := INF

## World x of the face of the wall opposite the player.
var wall_x := INF


func _init(bound_height := 0.0, arc_ceiling := 0.0, floor_top := INF, wall_face := INF) -> void:
	soul_bound_y = bound_height
	arc_height_max = arc_ceiling
	floor_y = floor_top
	wall_x = wall_face
