## Entry point for the capture tool: hands the command line to a CaptureRunner in the tree.
## Run by capture.sh, where the full godot command line lives.

extends SceneTree


func _initialize() -> void:
	var runner_script: GDScript = load("res://scripts/dev/capture/capture_runner.gd")

	var runner: Node = runner_script.new()

	root.add_child(runner)
