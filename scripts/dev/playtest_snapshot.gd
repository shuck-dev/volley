## The opening rows of a playtest recording.

class_name PlaytestSnapshot
extends RefCounted

const BYTES_PER_MEGABYTE := 1048576


## The engine, system and window size.
static func session(window_size: Vector2i) -> String:
	return (
		"godot=%s os=%s locale=%s window=%dx%d"
		% [
			Engine.get_version_info().string,
			OS.get_name(),
			OS.get_locale(),
			window_size.x,
			window_size.y,
		]
	)


## The project's git commit and where the game runs from, with the commit known only in the editor.
static func build() -> String:
	var runs_from := "editor" if OS.has_feature("editor") else "export"

	return (
		"commit=%s runs_from=%s debug=%s debugger=%s"
		% [_git_commit(), runs_from, OS.is_debug_build(), EngineDebugger.is_active()]
	)


## The processor, its thread count, the physical memory and the operating system's distribution.
static func hardware() -> String:
	return (
		"processor=%s; threads=%d; memory_mb=%d; distribution=%s %s"
		% [
			OS.get_processor_name(),
			OS.get_processor_count(),
			OS.get_memory_info().physical / BYTES_PER_MEGABYTE,
			OS.get_distribution_name(),
			OS.get_version(),
		]
	)


## The graphics card and how Godot draws with it, the api naming the driver version on OpenGL.
static func graphics() -> String:
	return (
		"adapter=%s; api=%s; driver=%s; renderer=%s"
		% [
			RenderingServer.get_video_adapter_name(),
			RenderingServer.get_video_adapter_api_version(),
			RenderingServer.get_current_rendering_driver_name(),
			RenderingServer.get_current_rendering_method(),
		]
	)


## The screen the window is on and the settings that bound the frame rate.
static func display() -> String:
	var screen: int = DisplayServer.window_get_current_screen()
	var screen_size: Vector2i = DisplayServer.screen_get_size(screen)

	return (
		"screen=%dx%d refresh_rate=%.1f window_mode=%d vsync_mode=%d frame_cap=%d"
		% [
			screen_size.x,
			screen_size.y,
			DisplayServer.screen_get_refresh_rate(screen),
			DisplayServer.window_get_mode(),
			DisplayServer.window_get_vsync_mode(),
			Engine.max_fps,
		]
	)


## Each owned upgrade as a key and level pair, separated by spaces.
static func upgrades() -> String:
	var levels: PackedStringArray = []

	for upgrade_key: StringName in SaveManager.upgrades.levels:
		levels.append("%s=%d" % [upgrade_key, SaveManager.upgrades.levels[upgrade_key]])

	return " ".join(levels)


## Each placement holding balls as its name and the ball keys joined with bars.
static func ball_placements() -> String:
	var placements: PackedStringArray = []

	for placement: Placement.Location in Placement.Location.values():
		var keys := BallManager.get_balls_in(placement)

		if keys.is_empty():
			continue

		placements.append("%s=%s" % [Placement.Location.find_key(placement), "|".join(keys)])

	return " ".join(placements)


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
