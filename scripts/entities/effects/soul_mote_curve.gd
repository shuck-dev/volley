## The curve a soul mote flies, for the CPU to find a mote the GPU is drawing.
## It mirrors [code]flight_point[/code] and [code]flight_end[/code] in the flight shader include.

class_name SoulMoteCurve
extends RefCounted

## The shortest homing leg, keeping a flight with no drift leg from dividing by zero.
## It matches [code]SHORTEST_HOMING_SPAN[/code] in the flight shader include.
const SHORTEST_HOMING_SPAN := 0.0001

var start := Vector2.ZERO

## The point the curve bends towards between its ends.
var control := Vector2.ZERO

var end := Vector2.ZERO


func _init(curve_start: Vector2, curve_control: Vector2, curve_end: Vector2) -> void:
	start = curve_start
	control = curve_control
	end = curve_end


## The point at [param progress], 0 at [member start] to 1 at [member end].
func point_at(progress: float) -> Vector2:
	var remaining := 1.0 - progress

	# Both middle control points are the control point, so 3r²p and 3rp² combine into 3rp.
	var start_weight := remaining * remaining * remaining
	var control_weight := 3.0 * remaining * progress
	var end_weight := progress * progress * progress

	return start_weight * start + control_weight * control + end_weight * end


## An estimate of the curve's length in pixels, the mean of its chord and its control polygon.
func length_estimate() -> float:
	var chord := start.distance_to(end)
	var polygon := start.distance_to(control) + control.distance_to(end)

	return (chord + polygon) * 0.5


## The same curve ending at [param new_end] instead, for a flight whose end moves.
func ending_at(new_end: Vector2) -> SoulMoteCurve:
	return SoulMoteCurve.new(start, control, new_end)


## How far a flight has turned towards its catcher at [param progress], from 0 to 1.
static func homing_at(progress: float, drift_share: float) -> float:
	if progress >= 1.0:
		return 1.0

	var homing_span := maxf(1.0 - drift_share, SHORTEST_HOMING_SPAN)
	var homing_progress := clampf((progress - drift_share) / homing_span, 0.0, 1.0)

	return smoothstep(0.0, 1.0, homing_progress)
