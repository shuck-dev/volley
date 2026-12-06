class_name Shop
extends Control

const DEFAULT_CONFIG: ShopConfig = preload("res://resources/shop_config.tres")

## Restock pricing and how many balls the shelf offers.
@export var config: ShopConfig = DEFAULT_CONFIG

## Shows the soul count and pulls the drawer out or pushes it back.
@export var tab: Button

## The drawer holding the shelf, banner and restock button.
@export var drawer: Control

## Describes the ball under the cursor.
@export var banner: Label

## Rolls a fresh offering onto the shelf.
@export var restock_button: Button

## Carries a bought ball once its price streams in.
@export var drag_controller: ItemDragController

## Ball row layout.
@export var shelf: ShopShelf

## Handles prices tick down and soul mote spawning.
@export var purchase_handler: SoulPurchaseHandler

var _refresh_count: int = 0
var _purchasing_item: ShopItem = null


func _ready() -> void:
	EconomyManager.soul_balance_changed.connect(_on_soul_balance_changed)
	purchase_handler.purchase_completed.connect(_on_purchase_completed)

	shelf.item_grabbed.connect(_on_item_grabbed)
	shelf.item_dropped.connect(_on_item_dropped)
	shelf.item_refund_owed.connect(_on_item_refund_owed)
	shelf.item_hovered.connect(_on_item_hovered)
	shelf.item_unhovered.connect(_on_item_unhovered)
	drag_controller.drop_completed.connect(_on_drop_completed)

	tab.focus_mode = Control.FOCUS_NONE
	tab.pressed.connect(toggle_drawer)

	_update_soul_count(EconomyManager.get_soul_balance())
	shelf.drag_controller = drag_controller
	shelf.restock()

	restock_button.focus_mode = Control.FOCUS_NONE
	restock_button.pressed.connect(_on_restock_pressed)

	banner.text = ""
	_update_restock_button()


## Pulls the drawer out when it is pushed back, and pushes it back when it is out.
func toggle_drawer() -> void:
	drawer.visible = not drawer.visible


func is_drawer_open() -> bool:
	return drawer.visible


## True while `ball_key` is the ball being bought, carried by the drag controller.
func is_carrying(ball_key: String) -> bool:
	return _purchasing_item != null and _purchasing_item.carried_key == ball_key


func restock() -> void:
	if _purchasing_item != null:
		return

	var cost: int = _calculate_restock_cost()

	if cost > 0:
		if EconomyManager.get_soul_balance() < cost:
			return

		EconomyManager.subtract_soul(cost)

	shelf.restock()
	banner.text = ""

	_refresh_count += 1

	_update_restock_button()


func _calculate_restock_cost() -> int:
	if _refresh_count == 0:
		return 0

	return maxi(1, ceili(shelf.total_base_cost() * config.restock_cost_multiplier))


func _on_item_grabbed(item: ShopItem) -> void:
	if _purchasing_item != null:
		return

	_purchasing_item = item

	purchase_handler.drain_soul_purchase(item.soul_target(), item.purchase_price())

	_update_restock_button()


func _on_item_dropped(item: ShopItem) -> void:
	if _purchasing_item != item:
		return

	_purchasing_item = null

	item.refund()


func _on_purchase_completed() -> void:
	if _purchasing_item == null:
		return

	if not _purchasing_item.accept_payment():
		_purchasing_item = null


# A bought ball landing anywhere completes the purchase, with no way back.
func _on_drop_completed(ball_key: String, _release_position: Vector2) -> void:
	if not is_carrying(ball_key):
		return

	var item: ShopItem = _purchasing_item

	_purchasing_item = null

	item.complete_purchase()
	purchase_handler.settle_purchase()
	shelf.remove_item(item)
	banner.text = ""

	_update_restock_button()


func _on_item_refund_owed(item: ShopItem) -> void:
	await purchase_handler.refund(item.soul_target())

	if is_instance_valid(item):
		item.settle_refund()

	_update_restock_button()


func _on_item_hovered(item: ShopItem) -> void:
	banner.text = item.ball_definition.description


func _on_item_unhovered(_item: ShopItem) -> void:
	banner.text = ""


func _on_restock_pressed() -> void:
	restock()


func _update_restock_button() -> void:
	var cost: int = _calculate_restock_cost()

	if cost == 0:
		restock_button.text = "Restock (Free)"
	else:
		restock_button.text = "Restock (%d Soul)" % cost

	restock_button.disabled = EconomyManager.get_soul_balance() < cost or _purchasing_item != null


func _update_soul_count(balance: int) -> void:
	tab.text = "Soul: %d" % balance


func _on_soul_balance_changed(balance: int) -> void:
	_update_soul_count(balance)
	_update_restock_button()
