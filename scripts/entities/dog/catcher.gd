## Finds a ball in [constant Ball.OUT_REST] that is off the floor at the dog's mouth.

class_name Catcher
extends Node

## The balls the dog carries.
@export var carried: CarriedBalls

## How close to the mouth the middle of a ball counts as caught, in pixels.
@export var catch_reach: float = 22.0

## How far off the floor the bottom of a ball counts as in the air, in pixels.
@export var air_gap: float = 4.0


## Whether a ball this far from the mouth and this far off the floor is caught, all in pixels.
static func is_caught(
	mouth_distance: float, floor_gap: float, max_distance: float, min_gap: float
) -> bool:
	return mouth_distance <= max_distance and floor_gap > min_gap


## The first catchable ball at least [param stack_clearance] pixels from Sam's stack, or null.
func ball_at_mouth(stack_clearance: float) -> Ball:
	var stack_x: float = BallTracker.get_ball_drop_point().x

	for ball: Ball in BallTracker.get_balls():
		if FetchPlanner.is_on_stack(ball.global_position.x, stack_x, stack_clearance):
			continue

		if _is_catchable(ball) and _is_at_mouth(ball):
			return ball

	return null


# A thrown ball may still join the rally, so catching it would take the player's throw.
func _is_catchable(ball: Ball) -> bool:
	return (
		FetchPlanner.is_fetchable(ball.play_state, ball.is_temporary)
		and not ball.throw.is_in_flight()
		and not BallTracker.is_loose(ball)
	)


func _is_at_mouth(ball: Ball) -> bool:
	var mouth_distance: float = ball.global_position.distance_to(carried.mouth_global_position())
	var floor_gap: float = BallTracker.get_floor_top() - ball.global_position.y - ball.get_radius()

	return is_caught(mouth_distance, floor_gap, catch_reach, air_gap)
