## Entry point for the capture tool: hands the command line to a CaptureRunner in the tree.
## Run through capture.sh, or `godot --path . -s res://scripts/dev/capture/capture.gd -- --out <dir>`.

extends SceneTree


func _initialize() -> void:
	var runner_script: GDScript = load("res://scripts/dev/capture/capture_runner.gd")

	var runner: Node = runner_script.new()

	root.add_child(runner)
