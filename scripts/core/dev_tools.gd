extends Node

# Loaded by path string so release exports, which drop scenes/dev, still resolve this script.
const DEV_HUD_PATH := "res://scenes/dev/dev_hud.tscn"


func _ready() -> void:
	if OS.is_debug_build():
		_add_dev_hud.call_deferred()


func _add_dev_hud() -> void:
	# Test runners and tools run a script with no main scene.
	if get_tree().current_scene == null:
		return

	if not ResourceLoader.exists(DEV_HUD_PATH):
		push_warning("DevTools: %s is missing, skipping the dev HUD." % DEV_HUD_PATH)

		return

	get_tree().root.add_child(load(DEV_HUD_PATH).instantiate())
