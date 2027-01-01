## The glove that stands in for the player's cursor.

class_name PluckGlove
extends CanvasLayer

const CAPTURE_CHANGED_EVENT: String = "pointerlockchange"

## Carries the ball the player holds.
@export var drag_controller: ItemDragController

## The shop the player buys balls from.
@export var shop: Shop

## The court Sam plays on.
@export var court: Court

@export_group("Helping Hand")
## The halo over the glove.
@export var halo: HelpingHandHalo

## The hand closed around Sam's halo.
@export var halo_hand: Sprite2D

@export_group("Fading")
## Seconds the glove stays shown after the mouse was last used.
@export var shown_seconds := 3.0

## Seconds the glove takes to fade out.
@export var fade_seconds := 0.5

@export_group("Hands")
## Holds every pose of the hand.
@export var hands: Node2D

## The hand with nothing to do.
@export var resting_hand: Sprite2D

## The hand opened over a ball or Sam when the player can take them.
@export var reaching_hand: Sprite2D

## The hand closed around a ball or Sam.
@export var holding_hand: Sprite2D

## The hand pointing at a button or slider.
@export var pointing_hand: Sprite2D

var _is_pointer_inside: bool = true
var _is_pointer_captured: bool = false
var _seconds_since_use := 0.0
var _web_page: JavaScriptObject
var _capture_listener: JavaScriptObject


func _ready() -> void:
	_hide_pointer()
	halo.setup(court.solo_controller)

	if OS.has_feature("web"):
		_web_page = JavaScriptBridge.get_interface("document")
		_capture_listener = JavaScriptBridge.create_callback(_on_capture_changed)

		_web_page.call("addEventListener", CAPTURE_CHANGED_EVENT, _capture_listener)


func _input(event: InputEvent) -> void:
	# Godot sends a mouse motion of its own whenever the cursor's shape changes.
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_MOUSE:
		_seconds_since_use = 0.0


func _process(delta: float) -> void:
	var is_mouse: bool = not PointerTracker.is_touch()
	var item: ShopItem = shop.item_being_paid_for() if is_mouse else null

	hands.visible = is_mouse and (_is_pointer_inside or item != null)

	var is_busy: bool = (
		item != null
		or drag_controller.is_holding()
		or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	)

	_fade_when_unused(delta, is_busy)

	# Sam keeps his halo unless a hand in full view holds it.
	court.player_paddle.halo.visible = true

	if item != null:
		_show_hand(holding_hand)

		hands.position = item.soul_target()
		_lock_pointer(hands.position)

		return

	_unlock_pointer()

	if not hands.visible:
		return

	_show_hand(_current_hand())

	hands.position = get_viewport().get_mouse_position()


func _physics_process(_delta: float) -> void:
	if PointerTracker.is_touch():
		return

	var pointer_position: Vector2 = PointerTracker.world_position(drag_controller)

	var grabbable: Array[GrabArea] = GrabArea.pickable_at(
		drag_controller.get_world_2d(), pointer_position
	)

	Input.set_default_cursor_shape(
		Input.CURSOR_ARROW if grabbable.is_empty() else Input.CURSOR_POINTING_HAND
	)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_MOUSE_ENTER:
			_is_pointer_inside = true

		NOTIFICATION_WM_MOUSE_EXIT:
			_is_pointer_inside = false


func _exit_tree() -> void:
	if _web_page != null:
		_web_page.call("removeEventListener", CAPTURE_CHANGED_EVENT, _capture_listener)

	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _fade_when_unused(delta: float, is_busy: bool) -> void:
	_seconds_since_use = 0.0 if is_busy else _seconds_since_use + delta

	hands.modulate.a = 1.0 - smoothstep(0.0, fade_seconds, _seconds_since_use - shown_seconds)


func _lock_pointer(viewport_position: Vector2) -> void:
	# A browser can only capture the pointer, and capturing it on a desktop moves it to the centre.
	if OS.has_feature("web"):
		if not _is_pointer_captured:
			_is_pointer_captured = true

			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif get_window().has_focus():
		get_viewport().warp_mouse(viewport_position)


func _unlock_pointer() -> void:
	if _is_pointer_captured:
		_is_pointer_captured = false

		_hide_pointer()
	elif (
		Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
		and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	):
		# A SpinBox shows the pointer again after a drag, and may await its own capture during one.
		_hide_pointer()


func _on_capture_changed(_event_arguments: Array) -> void:
	# A capture granted after its payment is over still reads as hidden, unlike a SpinBox's own.
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		_hide_pointer()


func _hide_pointer() -> void:
	if _is_pointer_captured:
		return

	# On the web only a change of mode lets a capture go, and a late one still reads as hidden.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _current_hand() -> Sprite2D:
	if drag_controller.is_holding():
		return holding_hand

	if court.player_paddle.is_dragged():
		return _hand_for_sam()

	if _is_over_usable_control():
		return pointing_hand

	if Input.get_current_cursor_shape() == Input.CURSOR_POINTING_HAND:
		return reaching_hand

	return _hand_for_sam()


func _hand_for_sam() -> Sprite2D:
	var sam: PlayerPaddle = court.player_paddle

	if not UpgradeManager.is_owned(UpgradeManager.HELPING_HAND_KEY):
		return resting_hand

	if sam.is_halo_in_reach():
		return halo_hand

	if sam.is_dragged():
		return holding_hand

	return reaching_hand if sam.is_hovered() else resting_hand


func _is_over_usable_control() -> bool:
	var hovered: Control = get_viewport().gui_get_hovered_control()
	var button := hovered as BaseButton

	if button != null:
		return not button.disabled

	var slider := hovered as Slider

	return slider != null and slider.editable


func _show_hand(shown_hand: Sprite2D) -> void:
	for hand: Sprite2D in [resting_hand, reaching_hand, holding_hand, pointing_hand, halo_hand]:
		hand.visible = hand == shown_hand

	var is_holding_halo: bool = shown_hand == halo_hand

	court.player_paddle.halo.visible = not is_holding_halo or hands.modulate.a < 1.0

	halo.visible = not is_holding_halo
	halo.position = shown_hand.transform * shown_hand.get_rect().get_center()
