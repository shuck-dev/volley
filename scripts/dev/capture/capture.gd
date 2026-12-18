## Entry point for the capture tool, which hands the command line to a CaptureRunner in the tree.
## Run by [code]capture.sh[/code], or [code]godot --path . -s <this script> -- --out <dir>[/code].

extends SceneTree


func _initialize() -> void:
	var runner_script: GDScript = load("res://scripts/dev/capture/capture_runner.gd")

	var runner: Node = runner_script.new()

	root.add_child(runner)
