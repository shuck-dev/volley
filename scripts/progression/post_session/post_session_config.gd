## How long the player is paid for the time the game was closed, and what that costs the feeder.

class_name PostSessionConfig
extends Resource

## Seconds paid for autoplay before any loaded ball counts.
@export var autoplay_seconds := 600.0

## Seconds each ball loaded in the feeder adds.
@export var loaded_ball_seconds := 600.0


## The most seconds paid for with [param loaded_count] balls in the feeder and no dog to refill it.
func longest_paid_seconds(loaded_count: int) -> float:
	return autoplay_seconds + loaded_count * loaded_ball_seconds


## How many of the loaded balls the feeder uses in an absence of [param seconds_closed].
func count_used(seconds_closed: float, loaded_count: int) -> int:
	var seconds_on_feeder: float = maxf(seconds_closed - autoplay_seconds, 0.0)

	return mini(ceili(seconds_on_feeder / loaded_ball_seconds), loaded_count)
