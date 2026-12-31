## The debug menu's tab for changing the soul balance and reading the shop's prices.

class_name DevShopPanel
extends VBoxContainer

const HEADINGS: Array[String] = ["Ball", "Owned", "Price", "Affordable"]

# The columns between the ball and whether it is affordable hold numbers, lined up on the right.
const NUMBER_COLUMNS: Array[int] = [1, 2]

## The soul the player holds.
@export var balance_label: Label

## How much soul a press adds or removes.
@export var soul_amount: SpinBox

## Adds the amount to the balance.
@export var add_button: Button

## Takes the amount from the balance.
@export var remove_button: Button

## The table of balls the shop knows.
@export var table: GridContainer

var _rows: Dictionary[String, Array] = {}


func _ready() -> void:
	table.columns = HEADINGS.size()

	for column_index: int in HEADINGS.size():
		var heading: Label = _add_cell(column_index)
		heading.text = HEADINGS[column_index]
		heading.theme_type_variation = &"DebugHeading"

	add_button.pressed.connect(_on_add_pressed)
	remove_button.pressed.connect(_on_remove_pressed)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_refresh()


func _refresh() -> void:
	var balance: int = EconomyManager.get_soul_balance()

	balance_label.text = "Balance %d" % balance

	for ball: BallDefinition in BallManager.items:
		if not _rows.has(ball.key):
			_rows[ball.key] = range(HEADINGS.size()).map(_add_cell)

		_refresh_row(ball, balance)


func _refresh_row(ball: BallDefinition, balance: int) -> void:
	var price: int = ShopPricing.price_for(ball)

	var values: Array[String] = [
		ball.key,
		str(BallManager.get_owned_count(ball.key)),
		str(price),
		"Yes" if balance >= price else "No",
	]

	for column_index: int in values.size():
		var cell: Label = _rows[ball.key][column_index]
		cell.text = values[column_index]


func _add_cell(column_index: int) -> Label:
	var cell := Label.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if column_index in NUMBER_COLUMNS:
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	table.add_child(cell)

	return cell


func _on_add_pressed() -> void:
	EconomyManager.add_soul(int(soul_amount.value))


func _on_remove_pressed() -> void:
	EconomyManager.subtract_soul(int(soul_amount.value))
