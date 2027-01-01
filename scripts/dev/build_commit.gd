## The git commit this build was made from.

class_name BuildCommit
extends RefCounted

## Written by the publish workflow, for builds that run without git.
const VERSION_PATH := "res://version.txt"


## The commit in version.txt, else git's in the editor, else "unknown".
static func read() -> String:
	if FileAccess.file_exists(VERSION_PATH):
		return FileAccess.get_file_as_string(VERSION_PATH).strip_edges()

	return _git_commit()


static func _git_commit() -> String:
	if not OS.has_feature("editor"):
		return "unknown"

	var output: Array = []
	var project_path := ProjectSettings.globalize_path("res://")

	var exit_code: int = OS.execute(
		"git", ["-C", project_path, "describe", "--always", "--dirty"], output
	)

	if exit_code != 0:
		return "unknown"

	var commit: String = output[0]

	return commit.strip_edges()
