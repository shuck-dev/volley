## One item in the catalog, with its picture, its price and a buy button.

class_name CatalogEntry
extends HBoxContainer

## Raised when the player presses buy on this item.
signal buy_pressed(definition: CatalogItemDefinition)

## The item's picture.
@export var picture: TextureRect

## The item's name.
@export var name_label: Label

## The item's price.
@export var price_label: Label

## The button that buys the item.
@export var buy_button: Button

var definition: CatalogItemDefinition


func _ready() -> void:
	buy_button.pressed.connect(_on_buy_button_pressed)


## Shows `item_definition`'s picture, name and price.
func configure(item_definition: CatalogItemDefinition) -> void:
	definition = item_definition
	picture.texture = CatalogArt.texture_for(definition.key)
	name_label.text = definition.display_name
	price_label.text = "%d Soul" % definition.price


## Shows the item as sold, affordable or out of reach.
func refresh(is_purchasing: bool) -> void:
	if CatalogManager.is_bought(definition.key):
		buy_button.text = "Sold"
		buy_button.disabled = true

		return

	buy_button.text = "Buy"
	buy_button.disabled = is_purchasing or EconomyManager.get_soul_balance() < definition.price


## Where purchase motes land, the middle of the buy button.
func soul_target() -> Vector2:
	return buy_button.get_global_rect().get_center()


func _on_buy_button_pressed() -> void:
	buy_pressed.emit(definition)
