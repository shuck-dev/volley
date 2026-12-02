extends Node

## Removes this node from release builds; for scaffolding that has no script of its own.


func _ready() -> void:
	if not OS.is_debug_build():
		queue_free()
