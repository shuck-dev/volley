## The curve a soul mote flies, for the CPU to find a mote the GPU is drawing.
## It mirrors [code]flight_point[/code] in the flight shader include, so the two change together.

class_name SoulMoteCurve
extends RefCounted


## The point at [param progress], 0 at [param start] to 1 at [param end], bent by [param control].
static func point_at(start: Vector2, control: Vector2, end: Vector2, progress: float) -> Vector2:
	var remaining := 1.0 - progress

	# Both middle control points are the control point, so 3r²p and 3rp² combine into 3rp.
	var start_weight := remaining * remaining * remaining
	var control_weight := 3.0 * remaining * progress
	var end_weight := progress * progress * progress

	return start_weight * start + control_weight * control + end_weight * end


## An estimate of the curve's length in pixels, the mean of its chord and its control polygon.
static func length_estimate(start: Vector2, control: Vector2, end: Vector2) -> float:
	var chord := start.distance_to(end)
	var polygon := start.distance_to(control) + control.distance_to(end)

	return (chord + polygon) * 0.5
