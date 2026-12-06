class_name BallKit
extends Control

const KitSlotScene: PackedScene = preload("res://scenes/kit_slot.tscn")
const KIT_SIZE_UPGRADE := &"kit_size"

@export var slot_container: HBoxContainer
@export var drag_controller: ItemDragController

var _slots: Array[KitSlot] = []
var _hidden_key: String = ""


func _ready() -> void:
	BallManager.state_changed.connect(_on_state_changed, CONNECT_DEFERRED)
	UpgradeManager.upgrade_level_changed.connect(_on_upgrade_level_changed)
	SaveManager.save_cleared.connect(_on_save_cleared)
	_sync_slots()
	_refresh()

	drag_controller.pickup_started.connect(_on_pickup_started)
	drag_controller.drop_completed.connect(_on_drop_completed)


## The number of slots the player has bought.
func get_capacity() -> int:
	return int(UpgradeManager.get_bonus(KIT_SIZE_UPGRADE))


func _on_pickup_started(ball_key: String) -> void:
	_hide_slot_ball(ball_key)


func _on_drop_completed(ball_key: String, _release_position: Vector2) -> void:
	# Loose-in-venue items have no home slot to show again.
	if BallManager.is_loose_in_venue(ball_key):
		return

	_show_slot_ball(ball_key)


func _on_state_changed() -> void:
	_refresh()


func _on_upgrade_level_changed(upgrade_key: StringName, _level: int) -> void:
	if upgrade_key != KIT_SIZE_UPGRADE:
		return

	_sync_slots()
	_refresh()


func _on_save_cleared() -> void:
	_sync_slots()
	_refresh()


func _refresh() -> void:
	for index in _slots.size():
		var slot: KitSlot = _slots[index]
		var ball_key: String = BallManager.get_ball_in_kit_slot(index)
		slot.set_displayed_key(ball_key)
		slot.set_icon_hidden(ball_key == _hidden_key and ball_key != "")


## Hides the held ball's icon so the player sees one item (the held body), not two.
func _hide_slot_ball(ball_key: String) -> void:
	_hidden_key = ball_key
	_refresh()


func _show_slot_ball(ball_key: String) -> void:
	if _hidden_key != ball_key:
		return

	_hidden_key = ""
	_refresh()


func _sync_slots() -> void:
	if slot_container == null:
		return

	var capacity := get_capacity()

	_release_balls_past(capacity)

	while _slots.size() < capacity:
		_add_slot(_slots.size())

	while _slots.size() > capacity:
		var slot: KitSlot = _slots.pop_back()
		slot_container.remove_child(slot)
		slot.queue_free()

	visible = capacity > 0
	_fit_to_slots()


func _release_balls_past(capacity: int) -> void:
	var kept_keys: Array[String] = []

	for index in capacity:
		var ball_key: String = BallManager.get_ball_in_kit_slot(index)

		if ball_key != "":
			kept_keys.append(ball_key)

	var released := false

	for ball_key: String in BallManager.get_kit_items():
		if kept_keys.has(ball_key):
			continue

		# Stored balls show nowhere, so a ball with no slot left goes loose where the player sees it.
		BallManager.mark_loose_in_venue(ball_key)
		released = true

	if released:
		SaveManager.save()


func _add_slot(index: int) -> void:
	var slot: KitSlot = KitSlotScene.instantiate()
	slot.slot_index = index
	slot_container.add_child(slot)
	slot.pressed.connect(drag_controller.grab)
	_slots.append(slot)


## Pins the bottom-right corner, so the Kit grows leftward and stays on screen as slots are added.
func _fit_to_slots() -> void:
	var fitted := slot_container.get_combined_minimum_size()
	offset_left = offset_right - fitted.x
	offset_top = offset_bottom - fitted.y
