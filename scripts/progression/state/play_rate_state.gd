## How much soul autoplay earns and how long its balls last, measured from live play.

class_name PlayRateState
extends SaveSlice

## Seconds of play after which older play counts half as much toward the soul rate.
const SOUL_HALF_LIFE_SECONDS := 600.0

## Weight each ball already missed keeps in the ball life when another is missed.
const BALL_LIFE_KEPT_PER_MISS := 0.9

## Soul earned, faded with the play that earned it.
var soul := 0.0

## Time in play summed over every ball, in seconds, faded as [member soul] is.
var soul_ball_seconds := 0.0

## Time in play summed over every ball, in seconds, faded with each miss.
var life_ball_seconds := 0.0

## Balls missed, faded with each miss.
var misses := 0.0


## Counts [param seconds] of play with [param balls] in play.
func record_play(balls: int, seconds: float) -> void:
	if balls <= 0:
		return

	var kept: float = pow(0.5, seconds / SOUL_HALF_LIFE_SECONDS)

	soul *= kept
	soul_ball_seconds = soul_ball_seconds * kept + balls * seconds
	life_ball_seconds += balls * seconds


## Counts soul the court paid out.
func record_soul(points: int) -> void:
	soul += points


## Counts one missed ball.
func record_miss() -> void:
	life_ball_seconds *= BALL_LIFE_KEPT_PER_MISS
	misses = (misses + 1.0) * BALL_LIFE_KEPT_PER_MISS


## Soul one ball earns per second in play, zero before any play is recorded.
func soul_per_ball_second() -> float:
	if soul_ball_seconds <= 0.0:
		return 0.0

	return soul / soul_ball_seconds


## Seconds one ball stays in play before a miss, or all the time recorded with no miss yet.
func ball_life_seconds() -> float:
	if misses <= 0.0:
		return life_ball_seconds

	return life_ball_seconds / misses


## Forgets every measurement.
func clear() -> void:
	soul = 0.0
	soul_ball_seconds = 0.0
	life_ball_seconds = 0.0
	misses = 0.0


## Writes the measurements as plain data.
func to_save_dict() -> Dictionary:
	return {
		"soul": soul,
		"soul_ball_seconds": soul_ball_seconds,
		"life_ball_seconds": life_ball_seconds,
		"misses": misses,
	}


## Restores the measurements, reading an absent key as nothing recorded.
func apply_save_dict(data: Dictionary) -> void:
	soul = read_float(data, "soul")
	soul_ball_seconds = read_float(data, "soul_ball_seconds")
	life_ball_seconds = read_float(data, "life_ball_seconds")
	misses = read_float(data, "misses")
