## The debug menu's live table of the balls in the venue, one row each.

class_name DevBallStatePanel
extends GridContainer

const HEADINGS: Array[String] = ["Ball", "State", "Tier", "Speed", "Position"]

# The columns from here on hold numbers, which line up on the right.
const FIRST_NUMBER_COLUMN := 2

var _rows: Array[Array] = []


func _ready() -> void:
	columns = HEADINGS.size()

	for column_index: int in HEADINGS.size():
		var heading: Label = _add_cell(column_index)
		heading.text = HEADINGS[column_index]
		heading.theme_type_variation = &"DebugHeading"


func _physics_process(_delta: float) -> void:
	if is_visible_in_tree():
		_refresh()


func _refresh() -> void:
	var balls: Array[Ball] = BallTracker.get_balls()

	while _rows.size() < balls.size():
		_rows.append(range(HEADINGS.size()).map(_add_cell))

	for row_index: int in _rows.size():
		var has_ball: bool = row_index < balls.size()

		for cell: Label in _rows[row_index]:
			cell.visible = has_ball

		if has_ball:
			_fill_row(_rows[row_index], balls[row_index])


func _fill_row(cells: Array, ball: Ball) -> void:
	var state_name: String = Ball.PlayState.find_key(ball.play_state)

	var values: Array[String] = [
		ball.ball_key,
		state_name.capitalize(),
		(
			"%d (%.0f to %.0f)"
			% [ball.pace.current_tier, ball.pace.tier_floor, ball.pace.tier_ceiling]
		),
		"%.0f" % ball.pace.speed,
		"%.0f, %.0f" % [ball.position.x, ball.position.y],
	]

	for column_index: int in values.size():
		var cell: Label = cells[column_index]
		cell.text = values[column_index]


func _add_cell(column_index: int) -> Label:
	var cell := Label.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if column_index >= FIRST_NUMBER_COLUMN:
		cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	add_child(cell)

	return cell
