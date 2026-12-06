## A ball for sale on the shop table, with its price tag.

class_name ShopItem
extends Control

## Raised when the player presses an affordable ball to start buying it.
signal grabbed(item: ShopItem)

## Raised when the player lets go before the price has streamed in.
signal dropped(item: ShopItem)

## Raised when this item's soul is owed back, part-streamed or fully paid.
signal refund_owed(item: ShopItem)

signal hovered(item: ShopItem)

signal unhovered(item: ShopItem)

## The ball's icon on the table.
@export var ball_slot: BallSlot

## The price tag under the ball.
@export var price_label: Label

## The glass case over the ball.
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
	ball_slot.mouse_entered.connect(_on_slot_hovered)
	ball_slot.mouse_exited.connect(_on_slot_unhovered)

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


## Shows `definition`'s ball and prices it.
func configure(definition: BallDefinition) -> void:
	ball_definition = definition
	ball_slot.set_displayed_key(definition.key)
	price_label.text = str(purchase_price())
	_refresh_case_overlay()


## Whether the player can afford the ball right now.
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


## Hands the paid-for ball to the drag controller, or returns false after refunding when that fails.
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
	price_label.visible = false

	return true


## The bought ball came to rest, so the purchase stands.
func complete_purchase() -> void:
	carried_key = ""
	_is_paid = false


## Empties this item's slot, keeping its place in the row.
func mark_sold() -> void:
	ball_definition = null
	ball_slot.set_displayed_key("")
	price_label.text = ""
	price_label.visible = false
	case_overlay.visible = false


## The Shop calls this once the refunded soul has finished streaming home.
func settle_refund() -> void:
	_is_refunding = false

	_refresh_case_overlay()


## Sends this item's soul back, whether it was fully paid or still streaming in.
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


func _on_slot_hovered() -> void:
	if ball_definition == null:
		return

	hovered.emit(self)


func _on_slot_unhovered() -> void:
	if ball_definition == null:
		return

	unhovered.emit(self)


func _on_slot_pressed(_ball_key: String) -> void:
	if _is_settling():
		return

	if can_be_owned():
		_held = true

		grabbed.emit(self)


func _on_balance_changed(_balance: int) -> void:
	_refresh_case_overlay()


func _refresh_case_overlay() -> void:
	if _is_settling():
		return

	case_overlay.visible = ball_definition != null and not can_be_owned()
