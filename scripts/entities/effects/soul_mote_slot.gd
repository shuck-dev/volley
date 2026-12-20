## One mote's slot on the field, the handle callers keep and the data the shaders read.

@abstract class_name SoulMoteSlot
extends RefCounted

## Slot index on the field, -1 once retired.
var slot := -1

## Soul value this mote carries on landing.
var soul_value := 0

## Seconds on the field clock when this flight entered its slot.
var spawn_time := 0.0


func _init(flight_slot: int, carried_soul: int, flight_spawn_time: float) -> void:
	slot = flight_slot
	soul_value = carried_soul
	spawn_time = flight_spawn_time


## Seconds on the field clock when this flight ends, INF while its own step decides.
@abstract func arrival_time() -> float

## Point in world space the mote is drawn at on the field clock [param clock].
@abstract func position_at(clock: float) -> Vector2

## Point in world space the mote is drawn at once it has landed or lost its slot.
@abstract func end_position() -> Vector2

## The transform the shaders unpack as this flight's curve or steered data.
@abstract func packed_transform() -> Transform2D

## The custom data the shaders unpack alongside the transform.
@abstract func packed_custom_data() -> Color
