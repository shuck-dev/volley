## The glove the player's cursor wears, posed by what the cursor is over and closed around a ball.

class_name PluckGlove
extends CanvasLayer

## Carries the ball the player holds.
@export var drag_controller: ItemDragController

## The shop the player buys balls from.
@export var shop: Shop

## The sprite that shows the glove.
@export var hand: Sprite2D

@export_group("Gestures")
## The pose the hand takes for each cursor shape.
@export var gestures: Dictionary[Input.CursorShape, GloveGesture] = {}

## The pose for a cursor shape with no gesture of its own.
@export var resting_gesture: GloveGesture

## The pose around a held ball.
@export var holding_gesture: GloveGesture

## The pose over a button or slider the player can use.
@export var pointing_gesture: GloveGesture

var _is_pointer_inside: bool = true
var _is_pointer_captured: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _process(_delta: float) -> void:
	var is_mouse: bool = not PointerTracker.is_touch()
	var item: ShopItem = shop.item_being_paid_for() if is_mouse else null

	hand.visible = is_mouse and (_is_pointer_inside or item != null)

	if item != null:
		_show_gesture(holding_gesture)

		hand.position = item.soul_target()
		_lock_pointer(hand.position)

		return

	_unlock_pointer()

	if not hand.visible:
		return

	_show_gesture(_current_gesture())

	hand.position = get_viewport().get_mouse_position()


func _physics_process(_delta: float) -> void:
	# A touch shows no glove, and changing the shape would send a mouse event that ends the touch.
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
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _lock_pointer(viewport_position: Vector2) -> void:
	# A browser can only capture the pointer, and capturing it on a desktop moves it to the centre.
	if not OS.has_feature("web"):
		get_viewport().warp_mouse(viewport_position)
	elif not _is_pointer_captured:
		_is_pointer_captured = true

		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unlock_pointer() -> void:
	if not _is_pointer_captured:
		return

	_is_pointer_captured = false

	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _current_gesture() -> GloveGesture:
	# A hovered button asks for its own shape, which would open the hand around a held ball.
	if drag_controller.is_holding():
		return holding_gesture

	if _is_over_usable_control():
		return pointing_gesture

	return gestures.get(Input.get_current_cursor_shape(), resting_gesture)


func _is_over_usable_control() -> bool:
	var hovered: Control = get_viewport().gui_get_hovered_control()
	var button := hovered as BaseButton

	if button != null:
		return not button.disabled

	return hovered is Slider


func _show_gesture(gesture: GloveGesture) -> void:
	hand.texture = gesture.art
	hand.offset = -gesture.hotspot
