## The body on Sam that soul motes land on.

class_name SoulCatcher
extends StaticBody2D

## The shape a mote must touch to land.
@export var catch_shape: CollisionShape2D


## True when [param mote_shape], centred on [param point] in global space, touches the catch shape.
func catches(point: Vector2, mote_shape: Shape2D) -> bool:
	return catch_shape.shape.collide(
		catch_shape.global_transform, mote_shape, Transform2D(0.0, point)
	)
