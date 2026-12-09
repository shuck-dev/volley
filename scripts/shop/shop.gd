## The shop table, a drawer the shop button raises from the bottom of the screen beside the buttons.

class_name Shop
extends Control

const DEFAULT_CONFIG: ShopConfig = preload("res://resources/shop_config.tres")
const BESIDE_GAP: float = 16.0

## Restock pricing and how many balls the shelf offers.
@export var config: ShopConfig = DEFAULT_CONFIG

## The button that raises the table and lowers it again.
@export var shop_button: ShopButton

## The controls the table rises beside, standing just to their left wherever they sit.
@export var beside: Control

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

## Moves soul between the shop button and the balls as motes.
@export var purchase_handler: SoulPurchaseHandler

## The catalogue menu opened over the venue.
@export var catalogue_menu: CatalogueMenu

## How long the table takes to rise or sink.
@export var slide_seconds: float = 0.25

var _refresh_count: int = 0
var _purchasing_item: ShopItem = null
var _purchasing_catalogue_item: CatalogueItemDefinition = null
var _is_open: bool = false
var _slide: float = 0.0
var _slide_tween: Tween


func _ready() -> void:
	assert(shop_button.mote_spawn != null, "The shop button needs a mote_spawn for bought balls")

	EconomyManager.soul_balance_changed.connect(_on_soul_balance_changed)
	beside.item_rect_changed.connect(_stand_beside)
	_stand_beside()
	purchase_handler.spawn_point = shop_button.mote_spawn
	purchase_handler.purchase_completed.connect(_on_purchase_completed)

	shelf.item_added.connect(_on_item_added)
	drag_controller.drop_completed.connect(_on_drop_completed)

	_slide_to(_hidden_slide())
	_show_table_contents(false)

	shop_button.focus_mode = Control.FOCUS_NONE
	shop_button.pressed.connect(toggle_table)

	_show_balance_on_button(EconomyManager.get_soul_balance())
	shelf.drag_controller = drag_controller
	shelf.restock()

	restock_button.focus_mode = Control.FOCUS_NONE
	restock_button.pressed.connect(_on_restock_pressed)

	shelf.catalogue_button.pressed.connect(catalogue_menu.open)
	catalogue_menu.buy_pressed.connect(_on_catalogue_buy_pressed)

	_show_restock()
	_update_purchase_controls()


func toggle_table() -> void:
	_is_open = not _is_open

	_show_restock()

	if _slide_tween != null:
		_slide_tween.kill()

	_slide_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	if _is_open:
		_show_table_contents(true)

	_slide_tween.tween_method(_slide_to, _slide, _slide_target(), slide_seconds)

	if not _is_open:
		_slide_tween.tween_callback(_show_table_contents.bind(false))


# Only what sits on the table hides, so nothing off screen takes a press.
func _show_table_contents(is_shown: bool) -> void:
	for child: Node in table.get_children():
		(child as CanvasItem).visible = is_shown


func _hidden_slide() -> float:
	return table.custom_minimum_size.y


func _slide_target() -> float:
	return 0.0 if _is_open else _hidden_slide()


# Moves the whole shop, so the table's click areas travel with what is drawn.
func _stand_beside() -> void:
	var table_width := offset_right - offset_left

	offset_right = beside.get_global_rect().position.x - BESIDE_GAP - get_parent_area_size().x
	offset_left = offset_right - table_width


func _slide_to(amount: float) -> void:
	offset_top += amount - _slide
	offset_bottom += amount - _slide
	_slide = amount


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

	_update_purchase_controls()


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

	_update_purchase_controls()


func _on_item_dropped(item: ShopItem) -> void:
	if _purchasing_item != item:
		return

	_purchasing_item = null

	item.refund()

	_update_purchase_controls()


func _on_purchase_completed() -> void:
	if _purchasing_catalogue_item != null:
		_complete_catalogue_purchase()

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

	_update_purchase_controls()


func _on_catalogue_buy_pressed(definition: CatalogueItemDefinition) -> void:
	if _is_purchasing():
		return

	_purchasing_catalogue_item = definition

	_update_purchase_controls()

	purchase_handler.drain_soul_purchase(catalogue_menu.soul_target(definition), definition.price)


func _complete_catalogue_purchase() -> void:
	var definition: CatalogueItemDefinition = _purchasing_catalogue_item

	_purchasing_catalogue_item = null

	purchase_handler.settle_purchase()
	CatalogueManager.record_bought(definition)

	_update_purchase_controls()


func _is_purchasing() -> bool:
	return _purchasing_item != null or _purchasing_catalogue_item != null


func _on_item_refund_owed(item: ShopItem) -> void:
	await purchase_handler.refund(item.soul_target())

	if is_instance_valid(item):
		item.settle_refund()

	_update_purchase_controls()


func _on_item_hovered(item: ShopItem) -> void:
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
	restock_button.visible = true


func _on_restock_pressed() -> void:
	restock()


func _update_purchase_controls() -> void:
	catalogue_menu.set_purchasing(_is_purchasing())

	var cost: int = _calculate_restock_cost()

	if cost == 0:
		restock_button.text = "Restock (Free)"
	else:
		restock_button.text = "Restock (%d Soul)" % cost

	restock_button.disabled = EconomyManager.get_soul_balance() < cost or _is_purchasing()


## Shows or hides the shop, its button on the interface bar included.
func set_available(is_available: bool) -> void:
	visible = is_available
	shop_button.visible = is_available


func _show_balance_on_button(balance: int) -> void:
	shop_button.text = str(balance)


func _on_soul_balance_changed(balance: int) -> void:
	_show_balance_on_button(balance)
	_update_purchase_controls()
