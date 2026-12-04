class_name ShopItem
extends Node2D

## Raised when the player goes to purchase an item.
signal grabbed(item: ShopItem)
signal dropped(item: ShopItem)

## Raised when this item's soul is owed back, part-streamed or fully paid.
signal refund_owed(item: ShopItem)

@export var pickup_area: Area2D
@export var case_overlay: Node2D

## Catcher the purchase motes land on while the player holds the ball.
@export var soul_catcher: SoulCatcher

var ball_definition: BallDefinition

## Set by ShopShelf; a paid-for ball is carried by the same controller as any other.
var drag_controller: ItemDragController

## The bought ball's key while the drag controller carries it, empty otherwise.
var carried_key: String = ""

var _ball_instance: Ball
var _held: bool = false

## Set once the price has streamed in, until the ball lands or comes back.
var _is_paid: bool = false

## Set while this item's soul is streaming back to the counter.
var _is_refunding: bool = false


func _ready() -> void:
	if pickup_area != null and not pickup_area.input_event.is_connected(_on_input_event):
		pickup_area.input_event.connect(_on_input_event)

	EconomyManager.soul_balance_changed.connect(_on_balance_changed)

	_refresh_case_overlay()


## Freed mid-purchase, as the venue closes, the purchase is undone rather than half kept.
func _exit_tree() -> void:
	if not _is_paid:
		return

	if not carried_key.is_empty():
		BallManager.give_back(carried_key)
		carried_key = ""

	refund()


func _input(event: InputEvent) -> void:
	var mouse_button: InputEventMouseButton = event as InputEventMouseButton

	if mouse_button == null or mouse_button.button_index != MOUSE_BUTTON_LEFT:
		return

	# Letting go before the price has streamed in calls the purchase off.
	if not mouse_button.pressed and _held:
		_held = false

		dropped.emit(self)


func configure(definition: BallDefinition) -> void:
	ball_definition = definition
	_build_ball()
	_refresh_case_overlay()


func can_be_owned() -> bool:
	if ball_definition == null:
		return false

	return EconomyManager.get_soul_balance() >= purchase_price()


## What this ball costs the player right now.
func purchase_price() -> int:
	return ShopPricing.price_for(ball_definition)


## The Shop calls this once the price has streamed in: the ball is bought and handed to the drag controller.
## Returns false when the hand-over fails, after sending the soul back.
func accept_payment() -> bool:
	_held = false

	var instance_key: String = BallManager.take(ball_definition.key)

	if instance_key.is_empty():
		refund()

		return false

	if not drag_controller.grab(instance_key):
		BallManager.give_back(instance_key)
		refund()

		return false

	carried_key = instance_key
	_is_paid = true
	visible = false

	return true


## The bought ball came to rest somewhere outside the shop, so the purchase stands.
func complete_purchase() -> void:
	carried_key = ""
	_is_paid = false


## The bought ball was released back over the shop: ownership and soul both go back.
func take_back() -> void:
	var instance_key: String = carried_key

	carried_key = ""
	visible = true

	# Refund first: its save lock holds the give-back's write until the soul is home, so both persist together.
	refund()
	BallManager.give_back(instance_key)


## The Shop calls this once the refunded soul has finished streaming home.
func settle_refund() -> void:
	_is_refunding = false

	_refresh_case_overlay()


## Sends this item's soul back, whether it was fully paid or still streaming in.
## The amount is the handler's to know, since a part-streamed price took less.
func refund() -> void:
	if _is_refunding:
		return

	_held = false
	_is_paid = false
	_is_refunding = true

	refund_owed.emit(self)


## Whether soul is tied up in this item, either held, paid for, or streaming back.
func _is_settling() -> bool:
	return _held or _is_paid or _is_refunding


func _build_ball() -> void:
	if ball_definition == null or ball_definition.scene == null:
		return

	if _ball_instance != null and is_instance_valid(_ball_instance):
		_ball_instance.queue_free()

	_ball_instance = ball_definition.scene.instantiate()
	add_child(_ball_instance)
	_ball_instance.enter_stored()


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	var mouse_button: InputEventMouseButton = event as InputEventMouseButton

	if mouse_button == null or mouse_button.button_index != MOUSE_BUTTON_LEFT:
		return

	if _is_settling():
		return

	if mouse_button.pressed and can_be_owned():
		_held = true

		grabbed.emit(self)


func _on_balance_changed(_balance: int) -> void:
	_refresh_case_overlay()


func _refresh_case_overlay() -> void:
	if case_overlay == null:
		return

	if _is_settling():
		return

	case_overlay.visible = not can_be_owned()
