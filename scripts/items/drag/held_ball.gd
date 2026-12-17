class_name HeldBall
extends RefCounted

## A grab keeps only the key, so a drop spawns a fresh ball.

const COLLISION_RADIUS: float = 7.2

## Shared placement footprint, a static var because consts cannot hold a Resource.
static var _collision_shape: CircleShape2D = _make_collision_shape()

var key: String

## A temporary's real Ball, or the frozen proxy standing in for a keyed item.
var _body: Node2D
var _is_temporary: bool

## Where a temporary lived before it was lifted onto the held layer, to return there into play.
var _home: Node


func _init(ball_key: String, body: Node2D, temporary: bool, home: Node = null) -> void:
	key = ball_key
	_body = body
	_is_temporary = temporary
	_home = home


func is_temporary() -> bool:
	return _is_temporary


## Footprint a target uses to check the ball would fit where it is being dropped.
func collision_shape() -> Shape2D:
	return _collision_shape


func follow(position: Vector2) -> void:
	if is_instance_valid(_body):
		_body.global_position = position


## Puts the ball into play at `position`, a temporary rejoining as itself and a keyed item anew.
func put_into_play(position: Vector2, velocity: Vector2) -> void:
	if _is_temporary:
		var ball: Ball = _body

		if is_instance_valid(_home) and ball.get_parent() != _home:
			ball.reparent(_home)

		ball.global_position = position
		ball.reset_physics_interpolation()
		ball.enter_play()
		ball.linear_velocity = velocity

		return

	_discard_body()
	BallTracker.bring_into_play(key, position, velocity)


## Lets the ball go in the venue, as a throw while Sam has room to levitate it, and returns it.
func release_at_rest(position: Vector2, velocity: Vector2) -> Ball:
	_discard_body()

	var ball: Ball = BallTracker.release_into_rest(key, position, velocity)

	# A ball Sam has room to levitate can join the rally, so only then does the throw start.
	if not LevitationCapacity.is_full(0):
		ball.throw.start()

	BallManager.mark_loose_in_venue(key, position)

	return ball


## Stows the ball as a static icon, freeing any body in the world.
func store() -> void:
	_discard_body()
	BallManager.clear_loose_in_venue(key)


## Destroys the ball's body and leaves its placement as it was.
func discard() -> void:
	_discard_body()


static func _make_collision_shape() -> CircleShape2D:
	var shape := CircleShape2D.new()
	shape.radius = COLLISION_RADIUS

	return shape


func _discard_body() -> void:
	if not is_instance_valid(_body):
		_body = null

		return

	if _is_temporary:
		var ball: Ball = _body

		BallTracker.free_temporary(ball)
	else:
		_body.queue_free()

	_body = null
