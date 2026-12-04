## SH-569 Ball Kit: verifies ItemDragController's screen-space Kit path alongside the world-space drop_targets pipeline (court/venue).
extends GutTest

const ItemDragControllerScript: GDScript = preload("res://scripts/items/item_drag_controller.gd")

const BALL_START_POSITION: Vector2 = Vector2(400, 300)
const KIT_POSITION: Vector2 = Vector2(1500, 300)
const CAMERA_PAN: Vector2 = Vector2(10000, 0)
const VENUE_SCREEN_POSITION: Vector2 = Vector2(-1500, 0)
const NOWHERE_SCREEN_POSITION: Vector2 = Vector2(-99999, -99999)

var _drag: ItemDragController
var _kit: BallKit


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [BallTestHelpers.make_ball_item("ball_alpha")])
	InputTestHelpers.use_real_input(self)

	_drag = ItemDragControllerScript.new()
	add_child_autofree(_drag)

	_kit = BallTestHelpers.make_kit(self, _drag, 1)
	_kit.position = KIT_POSITION

	await get_tree().process_frame

	BallTestHelpers.make_drop_targets(self)


func after_each() -> void:
	await get_tree().process_frame


func _kit_slot_screen_position() -> Vector2:
	var slot: KitSlot = _kit.slot_container.get_child(0)

	return slot.get_global_rect().get_center()


func _kit_slot_world_position() -> Vector2:
	return get_viewport().canvas_transform.affine_inverse() * _kit_slot_screen_position()


func _venue_covers(world_position: Vector2) -> bool:
	var venue_size: Vector2 = BallTestHelpers.VENUE_SIZE

	return Rect2(-venue_size / 2, venue_size).has_point(world_position)


func _bring_into_play_on_screen_at(key: String, screen_position: Vector2) -> Ball:
	var world_position: Vector2 = get_viewport().canvas_transform.affine_inverse() * screen_position

	return BallTracker.bring_into_play(key, world_position, Vector2(200, 0))


func test_releasing_over_a_kit_slot_moves_the_ball_into_the_kit() -> void:
	get_viewport().canvas_transform = Transform2D(0.0, -CAMERA_PAN)
	var key: String = BallManager.take("ball_alpha")
	var live_ball: Ball = _bring_into_play_on_screen_at(key, BALL_START_POSITION)

	assert_false(
		_venue_covers(_kit_slot_world_position()),
		"precondition: no world drop target sits under the Kit slot",
	)

	await InputTestHelpers.drag_ball(self, live_ball, _kit_slot_screen_position())

	assert_eq(BallManager.get_placement(key), Placement.IN_KIT)


func test_kit_slot_hit_takes_priority_over_an_overlapping_world_drop_target() -> void:
	var key: String = BallManager.take("ball_alpha")
	var live_ball: Ball = _bring_into_play_on_screen_at(key, BALL_START_POSITION)

	assert_true(
		_venue_covers(_kit_slot_world_position()),
		"precondition: the venue drop target also sits under the Kit slot",
	)

	await InputTestHelpers.drag_ball(self, live_ball, _kit_slot_screen_position())

	assert_eq(BallManager.get_placement(key), Placement.IN_KIT)


func test_release_over_venue_leaves_the_ball_loose() -> void:
	var key: String = BallManager.take("ball_alpha")
	var live_ball: Ball = _bring_into_play_on_screen_at(key, BALL_START_POSITION)

	await InputTestHelpers.drag_ball(self, live_ball, VENUE_SCREEN_POSITION)

	assert_true(BallManager.is_loose_in_venue(key))


func test_kit_release_denied_everywhere_keeps_the_ball_in_the_kit() -> void:
	var key: String = BallManager.take("ball_alpha")
	BallManager.add_to_kit(key, 0)
	watch_signals(_drag)

	await InputTestHelpers.press_at(self, _kit_slot_screen_position())

	assert_signal_emitted(_drag, "pickup_started", "precondition: the press grabs the kitted ball")

	await InputTestHelpers.release_at(self, NOWHERE_SCREEN_POSITION)

	assert_signal_not_emitted(_drag, "drop_completed", "no target anywhere accepts this release")
	assert_eq(BallManager.get_placement(key), Placement.IN_KIT)
	assert_null(BallTracker.get_ball_for_key(key), "no ghost ball for a still-kitted item")


func test_full_kit_rejects_a_different_ball_and_falls_through() -> void:
	var alpha: BallDefinition = BallTestHelpers.make_ball_item("ball_alpha")
	var beta: BallDefinition = BallTestHelpers.make_ball_item("ball_beta")
	BallManager.items.assign([alpha, beta] as Array[BallDefinition])
	var alpha_key: String = BallManager.take("ball_alpha")
	var beta_key: String = BallManager.take("ball_beta")
	BallManager.add_to_kit(alpha_key, 0)
	var live_ball: Ball = _bring_into_play_on_screen_at(beta_key, BALL_START_POSITION)

	assert_eq(BallManager.get_kit_items().size(), 1, "precondition: the single Kit slot is full")

	await InputTestHelpers.drag_ball(self, live_ball, _kit_slot_screen_position())

	assert_true(
		BallManager.is_loose_in_venue(beta_key),
		"a full Kit slot must reject a different ball rather than swap it in",
	)
