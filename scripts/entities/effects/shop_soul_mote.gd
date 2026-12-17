class_name ShopSoulMote
extends SoulMote

## Emitted when the mote reaches its destination.
signal landed(soul_value: int)

## Speed the mote travels at, in pixels per second.
@export var speed := 1200.0

## Degrees either side of the line to the destination the mote may launch at.
@export var launch_spread_degrees := 45.0

var _destination := Vector2.ZERO


## Flies the mote to [param destination], emitting [signal landed] on arrival.
func fly_to(destination: Vector2) -> void:
	_destination = destination

	_launch()


func _launch() -> void:
	var toward: Vector2 = (_destination - global_position).normalized()
	var spread := deg_to_rad(launch_spread_degrees)

	_heading = toward.rotated(randf_range(-spread, spread))


func _fly(delta: float) -> void:
	var step: float = speed * delta

	_steer_toward(_destination, delta, speed)

	global_position += _heading * step

	if global_position.distance_to(_destination) <= step:
		landed.emit(soul_value)

		queue_free()
