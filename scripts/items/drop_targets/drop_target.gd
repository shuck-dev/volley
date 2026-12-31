## An area that can take a released ball.

@abstract class_name DropTarget
extends Area2D

## Lower wins when several targets accept the same release, see ItemDragController.
@export var drop_priority: int = 0

## This target's face in the typed drop contract.
var drop_site: DropSite = WorldSite.new(self)

var _world: World2D


## A [DropTarget]'s face in the typed drop contract.
class WorldSite:
	extends DropSite

	var _target: DropTarget

	func _init(target: DropTarget) -> void:
		_target = target

	## Returns the priority that ranks this site against others accepting the same release.
	func priority() -> int:
		return _target.drop_priority

	## Asks the wrapped target whether it would take the item at these positions.
	func can_accept(item: HeldBall, world_position: Vector2, screen_position: Vector2) -> bool:
		return _target.can_accept(item, world_position, screen_position)

	## Hands the item to the wrapped target, returning whether it took it.
	func accept(item: HeldBall, world_position: Vector2, gesture_velocity: Vector2) -> bool:
		return _target.accept(item, world_position, gesture_velocity)


func _ready() -> void:
	_world = get_viewport().find_world_2d()
	add_to_group(&"drop_targets")


## Returns whether the target would take the item released here, without taking it.
@abstract
func can_accept(_item: HeldBall, _world_position: Vector2, _screen_position: Vector2) -> bool

## Returns true when the target actually took the item, so a refusal leaves it on the cursor.
@abstract func accept(_item: HeldBall, _world_position: Vector2, _gesture_velocity: Vector2) -> bool


## A target with no rectangular collider contains nothing, so it accepts nothing.
func contains_point(world_position: Vector2) -> bool:
	return _local_rect().has_point(_to_local(world_position))


func _local_rect() -> Rect2:
	var collision_shape: CollisionShape2D = _get_collision_shape()

	if collision_shape == null:
		return Rect2()

	var rectangle: RectangleShape2D = collision_shape.shape as RectangleShape2D

	return Rect2() if rectangle == null else rectangle.get_rect()


func _to_local(world_position: Vector2) -> Vector2:
	var collision_shape: CollisionShape2D = _get_collision_shape()

	return world_position if collision_shape == null else collision_shape.to_local(world_position)


func _projection_clear(world_position: Vector2, collision_shape: Shape2D) -> bool:
	assert(collision_mask != 0, "A drop target's collision_mask must list the layers that block it")

	if _world == null:
		return true

	var space: PhysicsDirectSpaceState2D = _world.direct_space_state

	if space == null:
		return true

	if collision_shape == null:
		return true

	var params: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	params.shape = collision_shape
	params.transform = Transform2D(0.0, world_position)

	# Monitoring is off, so this target's own mask lists the layers that block a drop.
	params.collision_mask = collision_mask
	params.collide_with_bodies = true
	params.collide_with_areas = false

	# A body freed earlier this frame is still in the space, so a drop must not collide with it.
	for hit: Dictionary in space.intersect_shape(params, 8):
		var collider: Node = hit.get("collider")

		if collider != null and not collider.is_queued_for_deletion():
			return false

	return true


func _get_collision_shape() -> CollisionShape2D:
	for child in get_children():
		var shape := child as CollisionShape2D

		if shape != null:
			return shape

	return null
