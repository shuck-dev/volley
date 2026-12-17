## The heights that shape a ball's flight: where it arcs, how high it climbs and where it bounces.

class_name CourtBounds
extends RefCounted

## Height above which a ball in play arcs.
var soul_bound_y := 0.0

## Most an arc climbs above the soul bound, in pixels.
var arc_height_max := 0.0

## Top edge of the court floor, where balls bounce.
var floor_y := INF


func _init(bound_height := 0.0, arc_ceiling := 0.0, floor_top := INF) -> void:
	soul_bound_y = bound_height
	arc_height_max = arc_ceiling
	floor_y = floor_top
