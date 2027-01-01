## How long the player can be paid for the time the game was closed.

class_name PostSessionConfig
extends Resource

## Seconds paid for Sam playing alone before any loaded ball counts.
@export var solo_seconds := 600.0

## Seconds each ball loaded in the feeder adds.
@export var loaded_ball_seconds := 600.0

## Seconds the game must stay closed before any of the time is paid.
@export var shortest_paid_break_seconds := 300.0


## Whether the player was away long enough to be paid.
func is_paid_break(seconds_closed: float) -> bool:
	return seconds_closed >= shortest_paid_break_seconds


## The most seconds paid for with [param loaded_count] balls in the feeder and no dog to refill it.
func longest_paid_seconds(loaded_count: int) -> float:
	return solo_seconds + loaded_count * loaded_ball_seconds
