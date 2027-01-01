## Where each ball belongs in the hand, still beside the others or juggled in a loop.

class_name HandLayout
extends Resource

## The gap between balls held still, in pixels, wide enough that they land apart.
@export var still_spacing := 24.0

## How fast a ball closes on a new place, as an exponential rate per second.
@export var settle_rate := 25.0

@export_group("Juggle")
## The fewest balls the hand juggles.
@export_range(2, 5) var fewest_juggled := 3

## The time between one throw and the next, in seconds.
@export_range(0.05, 2.0, 0.01) var beat_seconds := 0.28

## How far apart the hand throws and catches, in pixels.
@export var loop_width := 60.0

## The pull on a thrown ball, in pixels per second squared.
@export var gravity := 980.0


## The place from the cursor of the ball at [param index] of [param count], at a moment in seconds.
func place_at(index: int, count: int, elapsed: float) -> Vector2:
	if count < fewest_juggled:
		return still_place(index)

	return _juggled_place(index, count, elapsed)


## The place from the cursor of a ball held still.
func still_place(index: int) -> Vector2:
	return Vector2.LEFT * still_spacing * index


func _juggled_place(index: int, count: int, elapsed: float) -> Vector2:
	var beats_since_throw: float = fposmod(elapsed / beat_seconds + index, count)

	# The hand carries one ball back to the throwing side while every other ball is in the air.
	var beats_in_flight: float = count - 1.0

	if beats_since_throw >= beats_in_flight:
		var carried: float = beats_since_throw - beats_in_flight

		return Vector2(lerpf(-loop_width / 2.0, loop_width / 2.0, carried), 0.0)

	var flown: float = beats_since_throw / beats_in_flight
	var seconds_since_throw: float = beats_since_throw * beat_seconds
	var seconds_left: float = (beats_in_flight - beats_since_throw) * beat_seconds

	# A throw that lands on its beat under gravity, so more balls mean a higher loop.
	var height: float = 0.5 * gravity * seconds_since_throw * seconds_left

	return Vector2(lerpf(loop_width / 2.0, -loop_width / 2.0, flown), -height)
