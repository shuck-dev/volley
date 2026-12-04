extends Node

# Loaded by path string so release exports, which drop scenes/dev, still resolve this script.
const DEV_HUD_PATH := "res://scenes/dev/dev_hud.tscn"


func _ready() -> void:
	if OS.is_debug_build():
		get_tree().root.add_child.call_deferred(load(DEV_HUD_PATH).instantiate())
