## Stands each bought catalogue item in the venue and fills the placement link of those that have one.

class_name CatalogueItemPlacer
extends Node2D

## Behind the paddles, which draw at zero, and in front of the shipment mat and the wall.
const ITEM_Z_INDEX: int = -1

## Lifts balls out of the placed items.
@export var drag_controller: ItemDragController

## The court whose centre the placed items aim at.
@export var court: Court

## Where the catalogue's first item stands, each later one in its own place to the right.
@export var item_spawn: Marker2D

## The dog's rest point, where it lies down once there is nothing to fetch.
@export var dog_rest: Marker2D

## The gap between placed items.
@export var item_spacing: float = 140.0

var _placed: Dictionary[StringName, Node2D] = {}


func _ready() -> void:
	for definition: CatalogueItemDefinition in CatalogueManager.bought_definitions():
		_place(definition)

	CatalogueManager.item_bought.connect(_place)


## The item standing in the venue for a catalogue key, or null until it is bought.
func find_placed(key: StringName) -> Node2D:
	if not _placed.has(key) or not is_instance_valid(_placed[key]):
		return null

	return _placed[key]


func _place(definition: CatalogueItemDefinition) -> void:
	var item: Node2D = definition.scene.instantiate()
	item.position = _spawn_position(definition)
	item.z_index = ITEM_Z_INDEX

	add_child(item)

	_placed[definition.key] = item

	var link: PlacementLink = PlacementLink.find_in(item)

	if link != null:
		link.setup(drag_controller, court.global_position, self)


func _spawn_position(definition: CatalogueItemDefinition) -> Vector2:
	if definition.key == CatalogueManager.FETCHER_DOG_KEY and dog_rest != null:
		return dog_rest.position

	var catalogue_index: int = CatalogueManager.definitions.find(definition)

	return item_spawn.position + Vector2(catalogue_index * item_spacing, 0.0)
