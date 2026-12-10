## Carries what the venue hands a placed catalogue item, on the items that need it.

class_name PlacementLink
extends Node

## Lifts balls out of the item that carries this link.
var drag_controller: ItemDragController
var aim_point: Vector2

## The placer that stood the item, which knows the other items standing in the venue.
var placer: CatalogueItemPlacer


## The link among the item's direct children, or null when the item needs nothing from the venue.
static func find_in(item: Node) -> PlacementLink:
	for child: Node in item.get_children():
		var link := child as PlacementLink

		if link != null:
			return link

	return null


## Hands over what the venue gives a placed item: its ball lifter, aim point and placer.
func setup(
	controller: ItemDragController, court_centre: Vector2, item_placer: CatalogueItemPlacer
) -> void:
	assert(controller != null, "%s needs a drag controller" % get_parent().name)
	assert(item_placer != null, "%s needs its placer" % get_parent().name)

	drag_controller = controller
	aim_point = court_centre
	placer = item_placer


## The placed item standing in the venue for a catalogue key, or null until it is bought.
func find_placed(key: StringName) -> Node2D:
	return placer.find_placed(key)
