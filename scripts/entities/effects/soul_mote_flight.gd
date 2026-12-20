## One mote's flight in its slot, the same data the shaders read, and the handle callers keep.

class_name SoulMoteFlight
extends RefCounted

var slot := 0
var soul_value := 0
var curve: SoulMoteCurve
var spawn_time := 0.0
var seconds := 1.0


func _init(
	flight_slot: int,
	carried_soul: int,
	flight_curve: SoulMoteCurve,
	flight_spawn_time: float,
	flight_seconds: float
) -> void:
	slot = flight_slot
	soul_value = carried_soul
	curve = flight_curve
	spawn_time = flight_spawn_time
	seconds = flight_seconds


## Seconds on the field clock when this flight ends.
func arrival_time() -> float:
	return spawn_time + seconds


## How far along its curve the mote is at [param clock], 0 at its start to 1 at its end.
func progress_at(clock: float) -> float:
	return clampf((clock - spawn_time) / seconds, 0.0, 1.0)


## The transform the shaders unpack as this flight's curve data.
func packed_transform() -> Transform2D:
	return Transform2D(curve.start, curve.end, Vector2(spawn_time, seconds))


## The custom data the shaders unpack alongside the transform.
func packed_custom_data() -> Color:
	return Color(curve.control.x, curve.control.y, 0.0, 0.0)
