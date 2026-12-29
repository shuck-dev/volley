## The glove the player's cursor wears, posed by what the cursor is over and closed around a ball.

class_name PluckGlove
extends CanvasLayer

## Tells the glove when the player holds a ball.
@export var drag_controller: ItemDragController

## The sprite that shows the glove.
@export var hand: Sprite2D

## The sprite for the part of the glove behind a held ball.
@export var palm: Sprite2D

@export_group("Gestures")
## The pose for each cursor shape a control or the venue can ask for.
@export var gestures: Dictionary[Input.CursorShape, GloveGesture] = {}

## The pose for a cursor shape with no gesture of its own.
@export var resting_gesture: GloveGesture

## The pose around a held ball.
@export var holding_gesture: GloveGesture

var _is_pointer_inside: bool = true


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _process(_delta: float) -> void:
	hand.visible = _is_pointer_inside and not PointerTracker.is_touch()
	palm.visible = hand.visible

	if not hand.visible:
		return

	_show_gesture(_current_gesture())
	_follow_pointer()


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


func _current_gesture() -> GloveGesture:
	# A hovered button asks for its own shape, which would open the hand around a held ball.
	if drag_controller.is_holding():
		return holding_gesture

	return gestures.get(Input.get_current_cursor_shape(), resting_gesture)


func _show_gesture(gesture: GloveGesture) -> void:
	hand.texture = gesture.art
	hand.offset = -gesture.hotspot

	palm.texture = gesture.back_art
	palm.offset = hand.offset


# Landing on whole screen pixels keeps the art crisp as the hand moves.
func _follow_pointer() -> void:
	var to_screen: Transform2D = get_viewport().get_final_transform()
	var screen_position: Vector2 = to_screen * get_viewport().get_mouse_position()

	hand.position = to_screen.affine_inverse() * screen_position.round()
	palm.position = hand.position
