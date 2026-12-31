## The size Sam is drawn at, in pixels on court.

class_name SamSizeReadout
extends Label

var _sam: Paddle
var _drawn_bounds := DrawnBounds.new()


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_refresh()


## Sets the Sam on court, or [code]null[/code] while there is no court.
func set_sam(sam: Paddle) -> void:
	_sam = sam

	_refresh()


func _refresh() -> void:
	if _sam == null:
		text = "Sam is not on court"

		return

	var drawn_size: Vector2 = _drawn_bounds.measure_shown(_sam.sprite).size

	text = "Size %.0f x %.0f px" % [drawn_size.x, drawn_size.y]
