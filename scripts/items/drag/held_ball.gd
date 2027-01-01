class_name HeldBall
extends RefCounted

## The ball the player is carrying on the cursor.
## An owned ball is carried by key alone, so dropping it on the court or venue spawns a fresh one.

const COLLISION_RADIUS: float = 7.2

# Shared placement footprint, a static var because consts cannot hold a Resource.
static var _collision_shape: CircleShape2D = _make_collision_shape()

var key: String

## Where the ball sits from the cursor, in pixels.
var hand_offset := Vector2.ZERO

# How far the ball still sits from its place, shrinking to zero.
var _offset_from_place := Vector2.ZERO

var _held_node: Node2D
var _is_temporary: bool

# Where a temporary lived before it was lifted onto the held layer, so play can return it.
var _home: Node


func _init(ball_key: String, body: Node2D, temporary: bool, home: Node = null) -> void:
	key = ball_key
	_held_node = body
	_is_temporary = temporary
	_home = home


## True for a ball an effect spawned, so it is unowned and never saved.
func is_temporary() -> bool:
	return _is_temporary


## Footprint a target uses to check the ball would fit where it is being dropped.
func collision_shape() -> Shape2D:
	return _collision_shape


## Sends the ball from where it sits towards a new [param place] in the hand.
func head_for(place: Vector2) -> void:
	_offset_from_place = hand_offset - place


## Keeps to a moving [param place], leaving [param share_left] of the way still to go.
func keep_to(place: Vector2, share_left: float) -> void:
	_offset_from_place *= share_left
	hand_offset = place + _offset_from_place


## Moves the held ball to the position, doing nothing once it has been freed.
func follow(position: Vector2) -> void:
	if is_instance_valid(_held_node):
		_held_node.global_position = position


## Puts the ball into play at [param position], a temporary rejoining itself and a keyed item anew.
func put_into_play(position: Vector2, velocity: Vector2) -> void:
	if _is_temporary:
		var ball: Ball = _held_node

		if is_instance_valid(_home) and ball.get_parent() != _home:
			ball.reparent(_home)

		ball.global_position = position
		ball.reset_physics_interpolation()
		ball.enter_play()
		ball.linear_velocity = velocity

		return

	_discard_body()
	BallTracker.bring_into_play(key, position, velocity)


## Lets the ball go and returns it, thrown if there is room to levitate it.
func release_at_rest(position: Vector2, velocity: Vector2) -> Ball:
	_discard_body()

	var ball: Ball = BallTracker.release_into_rest(key, position, velocity)

	# A ball Sam has no room to levitate could never join, so it is only a loose ball.
	if not LevitationCapacity.is_full(0):
		ball.throw.start()

	BallManager.mark_loose_in_venue(key, position)

	return ball


## Puts the ball away as a still icon and frees its body if it has one.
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
	if not is_instance_valid(_held_node):
		_held_node = null

		return

	if _is_temporary:
		var ball: Ball = _held_node

		BallTracker.free_temporary(ball)
	else:
		_held_node.queue_free()

	_held_node = null
