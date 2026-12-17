## Entry point for the capture tool: hands the command line to a CaptureRunner in the tree.
## The full godot command line that runs it lives in capture.sh.

extends SceneTree


func _initialize() -> void:
	var runner_script: GDScript = load("res://scripts/dev/capture/capture_runner.gd")

	var runner: Node = runner_script.new()

	root.add_child(runner)
