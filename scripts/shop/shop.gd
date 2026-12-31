## The shop table, a drawer the shop button raises from the bottom of the screen beside the buttons.

class_name Shop
extends Control

const BESIDE_GAP: float = 16.0

## The button that raises the table and lowers it again.
@export var shop_button: Button

## The sign that shows the soul balance and sends out purchase motes.
@export var soul_sign: SoulSign

## The table rises just to the left of these controls.
@export var beside: Control

@export_group("Pricing")
## Fraction of the shelf's total base cost charged for each restock after the free first one.
@export var restock_cost_multiplier: float = 0.2

@export_group("Table")
## The table the shelf, poster and restock button sit on.
@export var table: Control

## The restock button on the table front.
@export var restock_button: Button

## How long the table takes to rise or sink.
@export var slide_seconds: float = 0.25

@export_group("Poster")
## The sale poster on the table front.
@export var poster: Control

## The ball close-up on the poster.
@export var poster_image: TextureRect

## The description on the poster.
@export var banner: Label

@export_group("Shelf")
## The row of balls for sale.
@export var shelf: ShopShelf

## The drag controller that carries bought balls.
@export var drag_controller: ItemDragController

## Moves soul between the soul sign and the balls as motes.
@export var purchase_handler: SoulPurchaseHandler

var _refresh_count: int = 0
var _purchasing_item: ShopItem = null
var _is_open: bool = false
var _slide: float = 0.0
var _slide_tween: Tween


func _ready() -> void:
	assert(soul_sign.mote_spawn != null, "The soul sign needs a mote_spawn for bought balls")

	EconomyManager.soul_balance_changed.connect(_update_purchase_controls.unbind(1))
	beside.item_rect_changed.connect(_stand_beside)
	_stand_beside()
	purchase_handler.spawn_point = soul_sign.mote_spawn
	purchase_handler.purchase_completed.connect(_on_purchase_completed)

	shelf.item_added.connect(_on_item_added)
	drag_controller.drop_completed.connect(_on_drop_completed)

	_slide_to(_hidden_slide())
	_show_table_contents(false)

	shop_button.focus_mode = Control.FOCUS_NONE
	shop_button.pressed.connect(toggle_table)

	shelf.drag_controller = drag_controller
	shelf.restock()

	restock_button.focus_mode = Control.FOCUS_NONE
	restock_button.pressed.connect(_on_restock_pressed)

	_show_restock()
	_update_purchase_controls()


## Slides the table open or shut and hides its contents once it is away.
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


## True while [param ball_key] is the bought ball being carried.
func is_carrying(ball_key: String) -> bool:
	return _purchasing_item != null and _purchasing_item.carried_key == ball_key


## The item whose price is still streaming in, or null when the player is not paying for one.
func item_being_paid_for() -> ShopItem:
	if _purchasing_item == null or not _purchasing_item.carried_key.is_empty():
		return null

	return _purchasing_item


## Restocks the shelf and charges for every restock after the first.
func restock() -> void:
	if _purchasing_item != null:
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


## Shows or hides the shop, its button included.
func set_available(is_available: bool) -> void:
	visible = is_available
	shop_button.visible = is_available


# Only what sits on the table hides, so nothing off screen takes a press.
func _show_table_contents(is_shown: bool) -> void:
	for child: Node in table.get_children():
		(child as CanvasItem).visible = is_shown


func _hidden_slide() -> float:
	return offset_bottom - offset_top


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


func _calculate_restock_cost() -> int:
	if _refresh_count == 0:
		return 0

	return maxi(1, ceili(shelf.total_base_cost() * restock_cost_multiplier))


func _on_item_added(item: ShopItem) -> void:
	item.grabbed.connect(_on_item_grabbed)
	item.dropped.connect(_on_item_dropped)
	item.refund_owed.connect(_on_item_refund_owed)
	item.hovered.connect(_on_item_hovered)
	item.unhovered.connect(_on_item_unhovered)


func _on_item_grabbed(item: ShopItem) -> void:
	if _purchasing_item != null:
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
	if _purchasing_item == null:
		return

	# The ball and its soul change hands together, so no save can hold one without the other.
	if _purchasing_item.accept_payment():
		purchase_handler.commit_purchase()
	else:
		_purchasing_item = null


func _on_drop_completed(ball_key: String, _release_position: Vector2) -> void:
	if not is_carrying(ball_key):
		return

	var item: ShopItem = _purchasing_item

	_purchasing_item = null

	item.mark_sold()
	_show_restock()

	_update_purchase_controls()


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
	if not shelf.has_stock():
		restock_button.text = "Sold out"
		restock_button.disabled = true

		return

	var cost: int = _calculate_restock_cost()

	if cost == 0:
		restock_button.text = "Restock (Free)"
	else:
		restock_button.text = "Restock (%d Soul)" % cost

	restock_button.disabled = EconomyManager.get_soul_balance() < cost or _purchasing_item != null
