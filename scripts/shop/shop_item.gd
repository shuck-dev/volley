## One ball for sale on the shop table, with its price tag.

class_name ShopItem
extends Control

## Raised when the player presses an affordable ball to start buying it.
signal grabbed(item: ShopItem)

## Raised when the player lets go before the price has streamed in.
signal dropped(item: ShopItem)

## Raised when this item's soul is owed back, part-streamed or fully paid.
signal refund_owed(item: ShopItem)

## Raised when the cursor comes to rest on the ball.
signal hovered(item: ShopItem)

## Raised when the cursor leaves the ball.
signal unhovered(item: ShopItem)

## Holds the ball on the table and takes the press that starts a purchase.
@export var ball_stand: Control

## The price tag under the ball.
@export var price_label: Label

## Glass over the ball while the player cannot afford it.
@export var case_overlay: CanvasItem

## How much larger the ball shows on the table than in play, so it reads at a glance.
@export var ball_scale := 1.6

## Height of the ball's centre above the counter, so it rests on the table top.
@export var rest_height := 17.0

## The ball this item sells.
var ball_definition: BallDefinition

## Set by ShopShelf, so a paid-for ball is carried by the same controller as any other.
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
	ball_stand.gui_input.connect(_on_stand_gui_input)
	ball_stand.mouse_entered.connect(hovered.emit.bind(self))
	ball_stand.mouse_exited.connect(unhovered.emit.bind(self))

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


## Puts `definition`'s ball on the stand and prices it.
func configure(definition: BallDefinition) -> void:
	ball_definition = definition
	_build_ball()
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
	return ball_stand.get_global_rect().get_center()


## Hands the paid-for ball to the drag controller, returning false after sending the soul back when that fails.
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
	_ball_instance.visible = false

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
	if ball_definition.scene == null:
		return

	if _ball_instance != null and is_instance_valid(_ball_instance):
		_ball_instance.queue_free()

	_ball_instance = ball_definition.scene.instantiate()
	_ball_instance.scale = Vector2.ONE * ball_scale
	_ball_instance.position = Vector2(
		ball_stand.custom_minimum_size.x / 2.0, ball_stand.custom_minimum_size.y - rest_height
	)

	ball_stand.add_child(_ball_instance)

	_ball_instance.enter_stored()


func _on_stand_gui_input(event: InputEvent) -> void:
	var mouse_button: InputEventMouseButton = event as InputEventMouseButton

	if mouse_button == null or mouse_button.button_index != MOUSE_BUTTON_LEFT:
		return

	if not mouse_button.pressed or _is_settling():
		return

	if can_be_owned():
		_held = true

		grabbed.emit(self)


func _on_balance_changed(_balance: int) -> void:
	_refresh_case_overlay()


func _refresh_case_overlay() -> void:
	if _is_settling():
		return

	case_overlay.visible = not can_be_owned()
