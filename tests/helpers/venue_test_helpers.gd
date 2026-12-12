class_name VenueTestHelpers
extends RefCounted

## The shipped venue with real input, so a test reaches every system through the player's own controls.

const VenueScene: PackedScene = preload("res://scenes/venue.tscn")


## Stands the venue up on empty autoloads that know these balls, with the shop and upgrades asked for, and waits for it to settle.
static func open_venue(
	test: GutTest,
	items: Array[BallDefinition],
	shop_unlocked: bool = false,
	owned_upgrade_keys: Array[StringName] = []
) -> Venue:
	BallTestHelpers.use_autoloads(test, items)
	InputTestHelpers.use_real_input(test)

	for upgrade_key: StringName in owned_upgrade_keys:
		SaveManager.upgrades.levels[upgrade_key] = 1

	if shop_unlocked:
		ProgressionManager.unlock_shop()

	var venue: Venue = VenueScene.instantiate()
	test.add_child_autofree(venue)

	await test.get_tree().physics_frame

	return venue


## The control of the shipped venue's interface layer called `node_name`.
static func find_control(venue: Venue, node_name: String) -> Control:
	return venue.find_child(node_name, true, false)


## Clicks a control at its centre, then waits until `opened` holds, so no fixed frame count stands in.
static func click_until(
	test: GutTest, control: Control, opened: Callable, timeout_seconds: float = 2.0
) -> bool:
	await InputTestHelpers.click_at(test, control.get_global_rect().get_center())

	return await test.wait_until(opened, timeout_seconds)
