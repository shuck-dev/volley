@tool
class_name ReferenceSketch
extends Node2D

## Draws reference art loaded by path, so shipped scenes never depend on the export-excluded file.

## The reference art's [code].png[/code] path, drawing nothing if no file is there.
@export_file("*.png") var texture_path: String:
	set(value):
		texture_path = value
		_texture = load(value) if ResourceLoader.exists(value) else null
		queue_redraw()

var _texture: Texture2D


func _ready() -> void:
	if Engine.is_editor_hint():
		return

	if not OS.is_debug_build():
		queue_free()

		return

	visible = false


func _draw() -> void:
	if _texture != null:
		draw_texture(_texture, Vector2.ZERO)


## Shows or hides the sketch.
func set_dev_visible(value: bool) -> void:
	visible = value
