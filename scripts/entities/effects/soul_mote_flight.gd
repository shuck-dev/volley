## A launched soul mote's curve flight in its instance, the same data the shaders read.

class_name SoulMoteFlight
extends SoulMoteInstance

## The Bezier path this mote follows from its start to its end.
var curve: SoulMoteCurve

## Seconds the curve takes to reach its end.
var seconds := 1.0


func _init(
	flight_instance: int,
	carried_soul: int,
	flight_curve: SoulMoteCurve,
	flight_spawn_time: float,
	flight_seconds: float
) -> void:
	super(flight_instance, carried_soul, flight_spawn_time)
	curve = flight_curve
	seconds = flight_seconds


## Seconds on the field clock when this flight ends.
func arrival_time() -> float:
	return spawn_time + seconds


## How far along its curve the mote is at [param clock], 0 at its start to 1 at its end.
func progress_at(clock: float) -> float:
	return clampf((clock - spawn_time) / seconds, 0.0, 1.0)


## Point in world space the mote is drawn at on the field clock [param clock].
func position_at(clock: float) -> Vector2:
	return curve.point_at(progress_at(clock))


## Point in world space the mote is drawn at once it has landed or lost its instance.
func end_position() -> Vector2:
	return curve.end


## The transform the shaders unpack as this flight's curve data.
func packed_transform() -> Transform2D:
	return Transform2D(curve.start, curve.end, Vector2(spawn_time, seconds))


## The custom data the shaders unpack alongside the transform.
func packed_custom_data() -> Color:
	return Color(curve.control.x, curve.control.y, 0.0, 0.0)
