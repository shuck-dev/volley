## The court heights a ball in play flies by: the soul bound, the arc ceiling and the floor.

class_name CourtHeights
extends RefCounted

## Height above which a ball in play arcs.
var bound_y := 0.0

## Most an arc climbs above the bound, in pixels.
var arc_height_max := 0.0

## Top edge of the court floor, where balls bounce.
var floor_y := INF


func _init(soul_bound_y := 0.0, arc_ceiling := 0.0, floor_top := INF) -> void:
	bound_y = soul_bound_y
	arc_height_max = arc_ceiling
	floor_y = floor_top


## Reads the heights off a court's soul bound marker, arc ceiling and floor.
static func from_court(court: Court) -> CourtHeights:
	return CourtHeights.new(
		court.soul_bound.global_position.y, court.arc_height_max, court.floor_top()
	)
