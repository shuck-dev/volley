## Draws every visible Control's rect, its stylebox content rect and its text box as outlines.
## Absent unless a caller attaches it, and it never ships.

class_name LayoutOverlay
extends Control

## The canvas layer the overlay draws on, above the game's own layers.
const LAYER := 100

## Outline of each Control's rect.
@export var rect_colour := Color(1.0, 0.1, 0.1, 0.9)

## Outline of the area inside a stylebox's content margins.
@export var content_colour := Color(0.1, 0.9, 0.2, 0.9)

## Outline of the box the drawn text occupies.
@export var text_colour := Color(0.2, 0.5, 1.0, 0.9)


## Puts a fresh overlay on its own canvas layer under host and returns it.
static func attach(host: Node) -> LayoutOverlay:
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	layer.set_meta(LayoutProbe.SKIP_META, true)

	var overlay := LayoutOverlay.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	layer.add_child(overlay)
	host.add_child(layer)

	return overlay


## Takes the overlay and its layer out of the tree.
func detach() -> void:
	var layer := get_parent()

	layer.get_parent().remove_child(layer)

	layer.free()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for entry in LayoutProbe.snapshot(get_tree().root, false):
		var rect: Rect2 = entry["rect"]

		_outline(rect, rect_colour)

		if entry.has("stylebox"):
			var content_rect: Rect2 = entry["stylebox"]["content_rect"]

			_outline(content_rect, content_colour)

		if entry.has("text"):
			var text_box: Rect2 = entry["text"]["box"]

			_outline(text_box, text_colour)


func _outline(rect: Rect2, colour: Color) -> void:
	draw_rect(rect, colour, false, -1.0)
