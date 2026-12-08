## The one typed contract the drag controller asks of every drop target, in the world or on the interface.

@abstract class_name DropSite
extends RefCounted

## Lower wins when several sites accept the same release.
@abstract func priority() -> int

@abstract func can_accept(item: HeldBall, world_position: Vector2, screen_position: Vector2) -> bool

## Returns true when the site took the item, so a refusal leaves it on the cursor.
@abstract func accept(item: HeldBall, world_position: Vector2, gesture_velocity: Vector2) -> bool


## The site `node` answers drops through, or null when it is no drop target.
static func of(node: Node) -> DropSite:
	var world_target: DropTarget = node as DropTarget

	if world_target != null:
		return world_target.drop_site

	var interface_target: ControlDropTarget = node as ControlDropTarget

	if interface_target != null:
		return interface_target.drop_site

	return null
