## Stands each owned upgrade's scene in the venue and fills the placement link of those with one.

class_name VenueItemPlacer
extends Node2D

## Behind the paddles, which draw at zero, and in front of the shipment mat and the wall.
const ITEM_Z_INDEX: int = -1

## Lifts balls out of the placed items.
@export var drag_controller: ItemDragController

## The court whose centre the placed items aim at.
@export var court: Court

## Only its x is read: where the first placed item stands, each later one to the right.
@export var item_spawn: Marker2D

## The dog's rest point, where it lies down once there is nothing to fetch.
@export var dog_rest: Marker2D

## The gap between placed items.
@export var item_spacing: float = 140.0

var _placed: Dictionary[StringName, Node2D] = {}


func _ready() -> void:
	for definition: UpgradeDefinition in UpgradeManager.owned_item_definitions():
		_place(definition)

	UpgradeManager.upgrade_level_changed.connect(_on_upgrade_level_changed)


## The item standing in the venue for an upgrade key, or null until it is bought.
func find_placed(key: StringName) -> Node2D:
	if not _placed.has(key) or not is_instance_valid(_placed[key]):
		return null

	return _placed[key]


func _on_upgrade_level_changed(upgrade_key: StringName, _level: int) -> void:
	var definition: UpgradeDefinition = UpgradeManager.definitions[upgrade_key]

	if definition.scene == null or _placed.has(upgrade_key):
		return

	_place(definition)


func _place(definition: UpgradeDefinition) -> void:
	var item: Node2D = definition.scene.instantiate()
	item.position = _spawn_position(definition)
	item.z_index = ITEM_Z_INDEX

	add_child(item)

	_placed[definition.key] = item

	var link: PlacementLink = PlacementLink.find_in(item)

	if link != null:
		link.setup(drag_controller, court.global_position, self)


func _spawn_position(definition: UpgradeDefinition) -> Vector2:
	if definition.key == UpgradeManager.FETCHER_DOG_KEY and dog_rest != null:
		return dog_rest.position

	var item_index: int = UpgradeManager.item_definitions().find(definition)

	var floor_y: float = to_local(Vector2(0.0, court.floor_top())).y

	return Vector2(item_spawn.position.x + item_index * item_spacing, floor_y)
