class_name ShopItem
extends Control

## Raised when the player goes to purchase an item.
signal grabbed(item: ShopItem)
signal dropped(item: ShopItem)

## Raised when this item's soul is owed back, part-streamed or fully paid.
signal refund_owed(item: ShopItem)

## Raised while the cursor rests on the item, so the shop can describe it.
signal hovered(item: ShopItem)

## Raised when the cursor leaves the item.
signal unhovered(item: ShopItem)

## Shows the ball and takes the press that starts a purchase.
@export var ball_slot: BallSlot

## The price tag under the ball.
@export var price_label: Label

## Glass over the ball while the player cannot afford it.
@export var case_overlay: CanvasItem

var ball_definition: BallDefinition

## Set by ShopShelf, so a paid-for ball is carried by the same controller as any other.
var drag_controller: ItemDragController

## The bought ball's key while the drag controller carries it, empty otherwise.
var carried_key: String = ""

var _held: bool = false

## Set once the price has streamed in, until the ball lands or comes back.
var _is_paid: bool = false

## Set while this item's soul is streaming back to the counter.
var _is_refunding: bool = false


func _ready() -> void:
	ball_slot.pressed.connect(_on_slot_pressed)
	ball_slot.mouse_entered.connect(hovered.emit.bind(self))
	ball_slot.mouse_exited.connect(unhovered.emit.bind(self))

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
	ball_slot.set_displayed_key(definition.key)
	price_label.text = str(purchase_price())
	_refresh_case_overlay()


func can_be_owned() -> bool:
	if ball_definition == null:
		return false

	return EconomyManager.get_soul_balance() >= purchase_price()


## What this ball costs the player right now.
func purchase_price() -> int:
	return ShopPricing.price_for(ball_definition)


## Where purchase motes land, the middle of the ball.
func soul_target() -> Vector2:
	return ball_slot.get_global_rect().get_center()


## The Shop calls this once the price has streamed in, handing the ball to the drag controller.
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
	ball_slot.set_icon_hidden(true)

	return true


## The bought ball came to rest, so the purchase stands.
func complete_purchase() -> void:
	carried_key = ""
	_is_paid = false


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


func _on_slot_pressed(_ball_key: String) -> void:
	if _is_settling():
		return

	if can_be_owned():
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
