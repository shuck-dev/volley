## A court floor or wall that sounds when a ball bounces on it, harder the faster the ball meets it.

class_name CourtSurface
extends StaticBody2D

## Sound the surface plays when a ball bounces on it.
@export var impact_sound: ImpactSound

## Direction the surface faces into the court.
@export var facing := Vector2.UP

## Speed into the surface, in pixels a second, below which a settling ball bounces silently.
@export var silent_below := 40.0


## Plays a bounce for a ball meeting the surface at [param ball_velocity].
func play_bounce(ball_velocity: Vector2) -> void:
	var speed := speed_into(ball_velocity, facing)

	if speed < silent_below:
		return

	impact_sound.play_impact(speed)


## Returns the world x of the side the surface turns to the court.
func face_x() -> float:
	var rectangle := shape_owner_get_shape(0, 0) as RectangleShape2D
	var shape_centre: Vector2 = global_transform * shape_owner_get_transform(0).origin

	return shape_centre.x + facing.x * rectangle.size.x / 2.0


## How fast a ball at [param ball_velocity] moves into a surface facing [param surface_facing].
static func speed_into(ball_velocity: Vector2, surface_facing: Vector2) -> float:
	return maxf(-ball_velocity.dot(surface_facing.normalized()), 0.0)
