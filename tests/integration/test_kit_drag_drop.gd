## SH-569 Ball Kit: verifies ItemDragController's screen-space Kit path alongside the world-space drop_targets pipeline (court/venue).
extends GutTest

const ItemDragControllerScript: GDScript = preload("res://scripts/items/item_drag_controller.gd")

var _drag: ItemDragController
var _kit: BallKit


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	DragTestHelpers.enable_picking(self)

	_drag = ItemDragControllerScript.new()
	add_child_autofree(_drag)

	_kit = BallTestHelpers.make_kit(self, _drag, 1)
	_kit.position = Vector2(1500, 300)

	await get_tree().process_frame

	BallTestHelpers.make_drop_targets(self)


func after_each() -> void:
	await get_tree().process_frame


func _kit_slot_screen_position() -> Vector2:
	var slot: KitSlot = _kit.slot_container.get_child(0)

	return slot.get_global_rect().get_center()


func test_releasing_over_a_kit_slot_moves_the_ball_into_the_kit() -> void:
	var key: String = BallManager.take("ball_alpha")

	var live_ball: Ball = BallTracker.bring_into_play(key, Vector2(400, 300), Vector2(200, 0))

	await get_tree().physics_frame

	await DragTestHelpers.drag(self, live_ball.global_position, _kit_slot_screen_position())

	assert_eq(
		BallManager.get_placement(key),
		Placement.IN_KIT,
		"a release over a Kit slot should be accepted"
	)


func test_kit_slot_hit_takes_priority_over_an_overlapping_world_drop_target() -> void:
	var key: String = BallManager.take("ball_alpha")

	var live_ball: Ball = BallTracker.bring_into_play(key, Vector2(400, 300), Vector2(200, 0))

	await get_tree().physics_frame

	# The venue drop target also covers this point; the screen-space Kit hit must win.
	await DragTestHelpers.drag(self, live_ball.global_position, _kit_slot_screen_position())

	assert_eq(
		BallManager.get_placement(key),
		Placement.IN_KIT,
		"the Kit outranks the venue under the same point"
	)


func test_release_over_venue_leaves_the_ball_loose() -> void:
	var key: String = BallManager.take("ball_alpha")

	var live_ball: Ball = BallTracker.bring_into_play(key, Vector2(400, 300), Vector2(200, 0))

	await get_tree().physics_frame

	await DragTestHelpers.drag(self, live_ball.global_position, Vector2(-1500, 0))

	assert_true(
		BallManager.is_loose_in_venue(key),
		"the release lands loose in the venue when Kit is not hit"
	)


func test_kit_release_denied_everywhere_keeps_the_ball_in_the_kit() -> void:
	var key: String = BallManager.take("ball_alpha")
	BallManager.add_to_kit(key, 0)

	await DragTestHelpers.press_at(self, _kit_slot_screen_position())

	await DragTestHelpers.release_at(self, Vector2(-99999, -99999))

	assert_eq(
		BallManager.get_placement(key),
		Placement.IN_KIT,
		"a denied release must not mutate placement away from the Kit",
	)

	assert_null(
		BallTracker.get_ball_for_key(key),
		"no ghost ball should be spawned for a still-kitted item",
	)


func test_full_kit_rejects_a_different_ball_and_falls_through() -> void:
	var alpha: BallDefinition = BallTestHelpers.make_ball_item("ball_alpha")
	var beta: BallDefinition = BallTestHelpers.make_ball_item("ball_beta")
	BallManager.items.assign([alpha, beta] as Array[BallDefinition])
	var alpha_key: String = BallManager.take("ball_alpha")
	var beta_key: String = BallManager.take("ball_beta")
	BallManager.add_to_kit(alpha_key, 0)

	assert_eq(BallManager.get_kit_items().size(), 1, "precondition: the single Kit slot is full")

	var live_ball: Ball = BallTracker.bring_into_play(beta_key, Vector2(400, 300), Vector2(200, 0))

	await get_tree().physics_frame

	await DragTestHelpers.drag(self, live_ball.global_position, _kit_slot_screen_position())

	assert_true(
		BallManager.is_loose_in_venue(beta_key),
		"a full Kit slot must reject a different ball rather than swap it in",
	)
