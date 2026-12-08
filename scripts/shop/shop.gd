## The shop table on the interface layer, pulled out and pushed back by its soul tab.

class_name Shop
extends Control

const DEFAULT_CONFIG: ShopConfig = preload("res://resources/shop_config.tres")

## Restock pricing and how many balls the shelf offers.
@export var config: ShopConfig = DEFAULT_CONFIG

## The handle on the table's left.
@export var tab: Button

## The soul count on the tab.
@export var soul_count: Label

## The table the shelf, poster and restock button sit on.
@export var table: Control

## The sale poster on the table front.
@export var poster: Control

## The ball close-up on the poster.
@export var poster_image: TextureRect

## The description on the poster.
@export var banner: Label

## The restock button on the table front.
@export var restock_button: Button

## The drag controller that carries bought balls.
@export var drag_controller: ItemDragController

## The row of balls for sale.
@export var shelf: ShopShelf

## Moves soul between the tab and the balls as motes.
@export var purchase_handler: SoulPurchaseHandler

## The catalog at the end of the shelf.
@export var catalog_button: Button

## The catalog's page on the table front.
@export var catalog_page: CatalogPage

## How long the table takes to pull out or push back.
@export var slide_seconds: float = 0.25

var _refresh_count: int = 0
var _purchasing_item: ShopItem = null
var _purchasing_catalog_item: CatalogItemDefinition = null
var _is_catalog_open: bool = false
var _is_open: bool = false
var _slide: float = 0.0
var _slide_tween: Tween


func _ready() -> void:
	EconomyManager.soul_balance_changed.connect(_on_soul_balance_changed)
	purchase_handler.purchase_completed.connect(_on_purchase_completed)

	shelf.item_added.connect(_on_item_added)
	drag_controller.drop_completed.connect(_on_drop_completed)

	_slide_to(_hidden_slide())
	_show_table_contents(false)

	tab.focus_mode = Control.FOCUS_NONE
	tab.pressed.connect(toggle_table)

	_update_soul_count(EconomyManager.get_soul_balance())
	shelf.drag_controller = drag_controller
	shelf.restock()

	restock_button.focus_mode = Control.FOCUS_NONE
	restock_button.pressed.connect(_on_restock_pressed)

	catalog_button.focus_mode = Control.FOCUS_NONE
	catalog_button.pressed.connect(toggle_catalog)
	catalog_page.buy_pressed.connect(_on_catalog_buy_pressed)

	_show_restock()
	_update_restock_button()


func toggle_table() -> void:
	_is_open = not _is_open
	_is_catalog_open = false

	_show_restock()

	if _slide_tween != null:
		_slide_tween.kill()

	_slide_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if _is_open:
		_show_table_contents(true)

	_slide_tween.tween_method(_slide_to, _slide, _slide_target(), slide_seconds)

	if not _is_open:
		_slide_tween.tween_callback(_show_table_contents.bind(false))


# Only what sits on the table hides, so the row keeps its layout and nothing off screen takes a press.
func _show_table_contents(is_shown: bool) -> void:
	for child: Node in table.get_children():
		(child as CanvasItem).visible = is_shown


func _hidden_slide() -> float:
	return table.custom_minimum_size.x + get_theme_constant(&"separation", &"HBoxContainer")


func _slide_target() -> float:
	return 0.0 if _is_open else _hidden_slide()


# Moves the whole row, so the tab and the table's click areas travel with what is drawn.
func _slide_to(amount: float) -> void:
	offset_left += amount - _slide
	offset_right += amount - _slide
	_slide = amount


## Lays the catalog open on the table front, or closes it back to the restock button.
func toggle_catalog() -> void:
	_is_catalog_open = not _is_catalog_open

	_show_restock()


## True while `ball_key` is the ball being bought, carried by the drag controller.
func is_carrying(ball_key: String) -> bool:
	return _purchasing_item != null and _purchasing_item.carried_key == ball_key


## Rolls a fresh offering onto the shelf, charging for every restock after the first.
func restock() -> void:
	if _is_purchasing():
		return

	var cost: int = _calculate_restock_cost()

	if cost > 0:
		if EconomyManager.get_soul_balance() < cost:
			return

		EconomyManager.subtract_soul(cost)

	shelf.restock()
	_show_restock()

	_refresh_count += 1

	_update_restock_button()


func _calculate_restock_cost() -> int:
	if _refresh_count == 0:
		return 0

	return maxi(1, ceili(shelf.total_base_cost() * config.restock_cost_multiplier))


func _on_item_added(item: ShopItem) -> void:
	item.grabbed.connect(_on_item_grabbed)
	item.dropped.connect(_on_item_dropped)
	item.refund_owed.connect(_on_item_refund_owed)
	item.hovered.connect(_on_item_hovered)
	item.unhovered.connect(_on_item_unhovered)


func _on_item_grabbed(item: ShopItem) -> void:
	if _is_purchasing():
		return

	_purchasing_item = item

	purchase_handler.drain_soul_purchase(item.soul_target(), item.purchase_price())

	_update_restock_button()


func _on_item_dropped(item: ShopItem) -> void:
	if _purchasing_item != item:
		return

	_purchasing_item = null

	item.refund()

	_update_restock_button()


func _on_purchase_completed() -> void:
	if _purchasing_catalog_item != null:
		_complete_catalog_purchase()

		return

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

	item.mark_sold()
	purchase_handler.settle_purchase()
	_show_restock()

	_update_restock_button()


func _on_catalog_buy_pressed(definition: CatalogItemDefinition) -> void:
	if _is_purchasing():
		return

	_purchasing_catalog_item = definition

	catalog_page.set_purchasing(true)
	_update_restock_button()

	purchase_handler.drain_soul_purchase(catalog_page.soul_target(definition), definition.price)


func _complete_catalog_purchase() -> void:
	var definition: CatalogItemDefinition = _purchasing_catalog_item

	_purchasing_catalog_item = null

	purchase_handler.settle_purchase()
	CatalogManager.record_bought(definition)
	catalog_page.set_purchasing(false)

	_update_restock_button()


func _is_purchasing() -> bool:
	return _purchasing_item != null or _purchasing_catalog_item != null


func _on_item_refund_owed(item: ShopItem) -> void:
	await purchase_handler.refund(item.soul_target())

	if is_instance_valid(item):
		item.settle_refund()

	_update_restock_button()


func _on_item_hovered(item: ShopItem) -> void:
	if _is_catalog_open:
		return

	_show_poster(item)


func _on_item_unhovered(_item: ShopItem) -> void:
	_show_restock()


func _show_poster(item: ShopItem) -> void:
	banner.text = item.ball_definition.description
	poster_image.texture = BallSlot.icon_for(item.ball_definition.key)
	poster.visible = true
	restock_button.visible = false


func _show_restock() -> void:
	banner.text = ""
	poster.visible = false
	restock_button.visible = not _is_catalog_open
	catalog_page.visible = _is_catalog_open


func _on_restock_pressed() -> void:
	restock()


func _update_restock_button() -> void:
	var cost: int = _calculate_restock_cost()

	if cost == 0:
		restock_button.text = "Restock (Free)"
	else:
		restock_button.text = "Restock (%d Soul)" % cost

	restock_button.disabled = EconomyManager.get_soul_balance() < cost or _is_purchasing()


func _update_soul_count(balance: int) -> void:
	soul_count.text = str(balance)


func _on_soul_balance_changed(balance: int) -> void:
	_update_soul_count(balance)
	_update_restock_button()
