class_name VenueTestHelpers
extends RefCounted

## The shipped venue with real input, so a test reaches every system through the player's own controls.

const VenueScene: PackedScene = preload("res://scenes/venue.tscn")


## Swaps in empty autoloads that know these balls, and real input, ready for the venue to open on.
static func prepare_world(test: GutTest, items: Array[BallDefinition]) -> void:
	BallTestHelpers.use_autoloads(test, items)
	InputTestHelpers.use_real_input(test)


## Opens the shop for the save, as a new save has it hidden until the player earns it.
static func unlock_shop() -> void:
	SaveManager.unlocks.shop_unlocked = true


## Gives the save these upgrades at level one, so they stand in the venue when it opens.
static func own_upgrades(upgrade_keys: Array[StringName]) -> void:
	for upgrade_key: StringName in upgrade_keys:
		SaveManager.upgrades.levels[upgrade_key] = 1


## Stands the shipped venue up on the prepared world and waits for it to settle.
static func open_venue(test: GutTest) -> Venue:
	var venue: Venue = VenueScene.instantiate()
	test.add_child_autofree(venue)

	await test.get_tree().physics_frame

	return venue


## The node of the venue called `node_name`, wherever it sits in the venue's scenes.
static func find_in_venue(venue: Venue, node_name: String) -> Node:
	return venue.find_child(node_name, true, false)


## Clicks a control at its centre, then waits until `opened` holds, so no fixed frame count stands in.
static func click_until(
	test: GutTest, control: Control, opened: Callable, timeout_seconds: float = 2.0
) -> bool:
	await InputTestHelpers.click_at(test, control.get_global_rect().get_center())

	return await test.wait_until(opened, timeout_seconds)
