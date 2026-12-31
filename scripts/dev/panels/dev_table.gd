## A debug menu table, a row of headings over rows of text.

class_name DevTable
extends GridContainer

## The text at the top of each column.
@export var headings: Array[String] = []

## Which columns hold numbers, counted from 0, so that they line up on the right.
@export var number_columns: Array[int] = []

var _rows: Array[Array] = []


func _ready() -> void:
	columns = headings.size()

	for column_index: int in headings.size():
		var heading: Label = _add_cell(column_index)
		heading.text = headings[column_index]
		heading.theme_type_variation = &"DebugHeading"


## Shows these rows alone, each holding one text per column.
func show_rows(rows: Array[PackedStringArray]) -> void:
	while _rows.size() < rows.size():
		_rows.append(range(headings.size()).map(_add_cell))

	for row_index: int in _rows.size():
		var is_filled: bool = row_index < rows.size()

		for column_index: int in headings.size():
			var cell: Label = _rows[row_index][column_index]
			cell.visible = is_filled

			if is_filled:
				cell.text = rows[row_index][column_index]


func _add_cell(column_index: int) -> Label:
	var cell := Label.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if column_index in number_columns:
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	add_child(cell)

	return cell
