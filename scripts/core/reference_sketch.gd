@tool
class_name ReferenceSketch
extends Node2D

## Draws reference art loaded by path, so shipped scenes never depend on the export-excluded file.

@export_file("*.png") var texture_path: String:
	set(value):
		texture_path = value
		_texture = load(value) if ResourceLoader.exists(value) else null
		queue_redraw()

var _texture: Texture2D


func _ready() -> void:
	if not Engine.is_editor_hint() and not OS.is_debug_build():
		queue_free()

		return

	if not Engine.is_editor_hint():
		add_to_group(&"dev_overlays")


func set_dev_visible(value: bool) -> void:
	visible = value


func _draw() -> void:
	if _texture != null:
		draw_texture(_texture, Vector2.ZERO)
