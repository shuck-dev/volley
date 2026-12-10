## Carries what the venue hands a placed catalogue item, on the items that need it.

class_name PlacementLink
extends Node

var drag_controller: ItemDragController
var aim_point: Vector2


## The link among the item's direct children, or null when the item needs nothing from the venue.
static func find_in(item: Node) -> PlacementLink:
	for child: Node in item.get_children():
		if child is PlacementLink:
			return child

	return null


## Hands over the drag controller that lifts balls out and the court centre the item aims at.
func setup(controller: ItemDragController, court_centre: Vector2) -> void:
	assert(controller != null, "%s needs a drag controller" % get_parent().name)

	drag_controller = controller
	aim_point = court_centre
