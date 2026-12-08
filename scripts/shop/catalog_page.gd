## The catalog laid open on the table front, one row per item with its price and a buy button.

class_name CatalogPage
extends VBoxContainer

## Raised when the player presses buy on an item they can afford.
signal buy_pressed(definition: CatalogItemDefinition)

var _buy_buttons: Dictionary[StringName, Button] = {}

## Set while an item's soul is streaming out, so no second purchase starts.
var _is_purchasing: bool = false


func _ready() -> void:
	for definition: CatalogItemDefinition in CatalogManager.definitions:
		_add_row(definition)

	EconomyManager.soul_balance_changed.connect(_on_soul_balance_changed.unbind(1))
	CatalogManager.item_bought.connect(_on_item_bought.unbind(1))

	refresh()


## Where purchase motes land for `definition`, the middle of its buy button.
func soul_target(definition: CatalogItemDefinition) -> Vector2:
	return _buy_buttons[definition.key].get_global_rect().get_center()


## Blocks every buy button while another purchase is under way.
func set_purchasing(is_purchasing: bool) -> void:
	_is_purchasing = is_purchasing

	refresh()


## Shows each item as sold, affordable or out of reach.
func refresh() -> void:
	for definition: CatalogItemDefinition in CatalogManager.definitions:
		var button: Button = _buy_buttons[definition.key]

		if CatalogManager.is_bought(definition.key):
			button.text = "Sold"
			button.disabled = true

			continue

		button.text = "Buy"
		button.disabled = (_is_purchasing or EconomyManager.get_soul_balance() < definition.price)


func _add_row(definition: CatalogItemDefinition) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)

	var name_label := Label.new()
	name_label.text = definition.display_name
	name_label.theme_type_variation = &"DarkHeadingLabel"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var price_label := Label.new()
	price_label.text = "%d Soul" % definition.price
	price_label.theme_type_variation = &"DarkHeadingLabel"

	var buy_button := Button.new()
	buy_button.focus_mode = Control.FOCUS_NONE
	buy_button.custom_minimum_size = Vector2(72, 0)
	buy_button.pressed.connect(buy_pressed.emit.bind(definition))

	row.add_child(name_label)
	row.add_child(price_label)
	row.add_child(buy_button)

	add_child(row)

	_buy_buttons[definition.key] = buy_button


func _on_soul_balance_changed() -> void:
	refresh()


func _on_item_bought() -> void:
	refresh()
