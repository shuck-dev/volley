class_name BallTestHelpers
extends RefCounted

## Shared fixtures for ball-drag and [BallTracker] test suites.

const BallKitScript: GDScript = preload("res://scripts/items/kit/ball_kit.gd")

const ItemDragControllerScript: GDScript = preload(
	"res://scripts/items/drag/item_drag_controller.gd"
)

const CourtDropTargetScript: GDScript = preload(
	"res://scripts/items/drop_targets/court_drop_target.gd"
)

const VenueDropTargetScript: GDScript = preload(
	"res://scripts/items/drop_targets/venue_drop_target.gd"
)

## Drop regions wide enough that a test releasing near the origin lands inside them.
const COURT_SIZE: Vector2 = Vector2(1600, 720)
const VENUE_SIZE: Vector2 = Vector2(4000, 2400)

## Mirror of the priorities authored in the shipped scenes.
const COURT_PRIORITY: int = 30
const VENUE_PRIORITY: int = 50

## Mirror of the blocking mask authored in the shipped court scene.
const DROP_BLOCKING_MASK: int = 3


## Swaps BallManager, BallTracker and SaveManager for empty state with saving locked, until freed.
## The drag code reads the autoloads directly, so a test must drive those, not a double.
static func use_autoloads(test: GutTest, items: Array[BallDefinition]) -> void:
	var previous_state: BallState = BallManager._state
	var previous_economy: EconomyState = SaveManager.economy
	var previous_upgrades: UpgradesState = SaveManager.upgrades
	var previous_unlocks: UnlocksState = SaveManager.unlocks
	var previous_records: RecordsState = SaveManager.records
	var previous_partners: PartnersState = SaveManager.partners
	var previous_play_rate: PlayRateState = SaveManager.play_rate
	var previous_items: Array[BallDefinition] = BallManager.items.duplicate()

	BallManager._state = BallState.new()
	SaveManager.economy = EconomyState.new()
	SaveManager.economy.soul_balance = 10000
	SaveManager.upgrades = UpgradesState.new()
	SaveManager.unlocks = UnlocksState.new()
	SaveManager.records = RecordsState.new()
	SaveManager.partners = PartnersState.new()
	SaveManager.play_rate = PlayRateState.new()

	# Every manager saves on a change, and a save here would write the swapped state over the file.
	SaveManager.lock_save()
	BallManager.items.assign(items)

	var restore: Callable = func() -> void:
		# Every ball is freed, as a test can parent an untracked body here.
		for child in BallTracker.get_children():
			BallTracker.remove_child(child)
			child.free()

		BallTracker._balls.clear()
		BallTracker._had_ball_in_play = false
		BallTracker._temporary_keys.clear()
		BallManager._state = previous_state
		SaveManager.economy = previous_economy
		SaveManager.upgrades = previous_upgrades
		SaveManager.unlocks = previous_unlocks
		SaveManager.records = previous_records
		SaveManager.partners = previous_partners
		SaveManager.play_rate = previous_play_rate
		SaveManager.unlock_save()
		BallManager.items.assign(previous_items)

	test.add_child_autofree(RestoreOnFree.new(restore))


## A drag's world of autoloads, real mouse input, a drag controller, court and venue.
static func use_drag_world(test: GutTest, items: Array[BallDefinition]) -> ItemDragController:
	use_autoloads(test, items)
	InputTestHelpers.use_real_input(test)

	var drag_controller: ItemDragController = ItemDragControllerScript.new()
	test.add_child_autofree(drag_controller)
	make_drop_targets(test)

	return drag_controller


## Takes an owned ball of this item and puts it into play at a world position.
static func put_ball_in_play(
	item_key: String, world_position: Vector2, velocity: Vector2 = Vector2(200, 0)
) -> Ball:
	var ball_key: String = BallManager.take(item_key)
	BallManager.activate(ball_key)

	return BallTracker.bring_into_play(ball_key, world_position, velocity)


## Runs a callable when GUT frees it at the end of a test.
class RestoreOnFree:
	extends Node

	var _on_free: Callable

	func _init(on_free: Callable) -> void:
		_on_free = on_free

	func _exit_tree() -> void:
		_on_free.call()


## Real [code]ball.tscn[/code] instance so every BallDefinition has an instantiable scene.
static func stub_ball_scene() -> PackedScene:
	return load("res://scenes/balls/ball.tscn")


static func make_ball_item(key: String) -> BallDefinition:
	var item := BallDefinition.new()
	item.key = key
	item.base_cost = 10
	item.scene = stub_ball_scene()

	return item


## In a CanvasLayer as in the shipped scene, so the Kit stays put on screen when the camera moves.
static func make_kit(test: Node, drag_controller: ItemDragController, capacity: int = 3) -> BallKit:
	var kit: BallKit = BallKitScript.new()
	kit.drag_controller = drag_controller

	var slot_container := HBoxContainer.new()
	slot_container.name = "SlotContainer"

	kit.add_child(slot_container)

	kit.slot_container = slot_container

	# Kit size level N grants N slots, so the level stands in for the capacity.
	SaveManager.upgrades.levels[BallKit.KIT_SIZE_UPGRADE] = capacity

	var layer := CanvasLayer.new()

	layer.add_child(kit)

	test.add_child_autofree(layer)

	return kit


## Priorities mirror the shipped scenes so precedence in a test resolves as it does in play.
static func make_drop_targets(test: Node) -> void:
	var court_target: CourtDropTarget = CourtDropTargetScript.new()
	court_target.drop_priority = COURT_PRIORITY
	court_target.collision_mask = DROP_BLOCKING_MASK

	court_target.add_child(attach_rect_shape(COURT_SIZE))

	test.add_child_autofree(court_target)

	var venue_target: VenueDropTarget = VenueDropTargetScript.new()
	venue_target.drop_priority = VENUE_PRIORITY
	venue_target.collision_mask = DROP_BLOCKING_MASK

	venue_target.add_child(attach_rect_shape(VENUE_SIZE))

	test.add_child_autofree(venue_target)


static func attach_rect_shape(size: Vector2) -> CollisionShape2D:
	var collision := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	collision.shape = rectangle

	return collision
