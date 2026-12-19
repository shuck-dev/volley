## A court floor or wall that sounds when a ball lands on it, harder the faster the ball meets it.

class_name CourtSurface
extends StaticBody2D

## Sound the surface plays when a ball lands on it.
@export var impact_sound: ImpactSound

## Direction the surface faces into the court, so only the ball's speed into the surface counts.
@export var facing := Vector2.UP

## Speed into the surface, in pixels a second, below which a settling ball lands silently.
@export var silent_below := 40.0


## Plays a landing for a ball meeting the surface at [param ball_velocity].
func play_landing(ball_velocity: Vector2) -> void:
	var speed := speed_into(ball_velocity, facing)

	if speed < silent_below:
		return

	impact_sound.play_impact(speed)


## How fast a ball at [param ball_velocity] moves into a surface facing [param surface_facing].
static func speed_into(ball_velocity: Vector2, surface_facing: Vector2) -> float:
	return maxf(-ball_velocity.dot(surface_facing.normalized()), 0.0)
