## The body on Sam that soul motes land on.

class_name SoulCatcher
extends StaticBody2D

## The shape a mote must touch to land.
@export var catch_shape: CollisionShape2D


## True when [param mote_shape], centred on [param point] in global space, touches the catch shape.
func catches(point: Vector2, mote_shape: Shape2D) -> bool:
	var bounds: Rect2 = catch_shape.global_transform * catch_shape.shape.get_rect()

	# Most motes are far off, so a bounds test spares them the physics server query.
	if not bounds.grow(mote_shape.get_rect().size.x).has_point(point):
		return false

	return catch_shape.shape.collide(
		catch_shape.global_transform, mote_shape, Transform2D(0.0, point)
	)
