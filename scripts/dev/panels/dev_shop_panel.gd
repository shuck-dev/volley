## The debug menu's tab for changing the soul balance and reading the shop's prices.

class_name DevShopPanel
extends VBoxContainer

## The soul the player holds.
@export var balance_label: Label

## How much soul a press adds or removes.
@export var soul_amount: SpinBox

## Adds the amount to the balance.
@export var add_button: Button

## Takes the amount from the balance.
@export var remove_button: Button

## The table of balls the shop knows.
@export var table: DevTable


func _ready() -> void:
	add_button.pressed.connect(_on_add_pressed)
	remove_button.pressed.connect(_on_remove_pressed)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_refresh()


func _refresh() -> void:
	var balance: int = EconomyManager.get_soul_balance()
	var rows: Array[PackedStringArray] = []

	for ball: BallDefinition in BallManager.items:
		rows.append(_describe(ball, balance))

	balance_label.text = "Balance %d" % balance
	table.show_rows(rows)


func _describe(ball: BallDefinition, balance: int) -> PackedStringArray:
	var price: int = ShopPricing.price_for(ball)

	return [
		ball.key,
		str(BallManager.get_owned_count(ball.key)),
		str(price),
		"Yes" if balance >= price else "No",
	]


func _on_add_pressed() -> void:
	EconomyManager.add_soul(int(soul_amount.value))


func _on_remove_pressed() -> void:
	EconomyManager.subtract_soul(int(soul_amount.value))
