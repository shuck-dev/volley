## The typed contract the drag controller asks of every drop target, world or interface.

@abstract class_name DropSite
extends RefCounted

## Ranks this site against others accepting the same release, the lowest number winning.
@abstract func priority() -> int

## Where the site takes a ball that sits [param hand_offset] from the cursor.
@abstract func landing_point(cursor_position: Vector2, hand_offset: Vector2) -> Vector2

## Whether the site would take the item released here.
@abstract func can_accept(item: HeldBall, world_position: Vector2, screen_position: Vector2) -> bool

## Returns true if it takes the item, or false to leave it on the cursor.
@abstract func accept(item: HeldBall, world_position: Vector2, gesture_velocity: Vector2) -> bool


## The site [param node] answers drops through, or null when it is no drop target.
static func of(node: Node) -> DropSite:
	var world_target: DropTarget = node as DropTarget

	if world_target != null:
		return world_target.drop_site

	var interface_target: ControlDropTarget = node as ControlDropTarget

	if interface_target != null:
		return interface_target.drop_site

	return null
