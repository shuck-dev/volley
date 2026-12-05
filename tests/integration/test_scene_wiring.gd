extends GutTest

## Every root scene is instantiated and checked, so a null exported node or resource fails the suite.
## A scene counts as a root when no other scene instances it.
## Parent-scene wiring is judged in place.
## Optional exports opt out by sitting under `@export_group("Optional")`.
## Art and audio load cold in the headless suite, so a null texture or sound is not a wiring fault.

const SCENES_DIR := "res://scenes"

## Media resources the headless suite cannot load, so a null one says nothing about the wire.
const COLD_MEDIA_CLASSES: Array[String] = [
	"Texture2D", "AudioStream", "Font", "Image", "VideoStream"
]

## Media file extensions that load cold in the headless suite.
const COLD_MEDIA_EXTENSIONS: Array[String] = [
	"png",
	"webp",
	"exr",
	"hdr",
	"gif",
	"apng",
	"wav",
	"ogg",
	"mp3",
	"flac",
	"mp4",
	"webm",
	"mov",
	"psd",
	"aseprite",
	"ase",
	"kra",
	"svg"
]


func test_every_root_scene_has_its_exports_wired() -> void:
	var missing: Array[String] = []

	for path in _root_scene_paths():
		_missing_exports_in(path, missing)

	_mark_cold_errors_handled()

	assert_eq(missing, [], "Unwired exported refs:\n" + "\n".join(missing))


## Cold art and audio log engine errors while their scenes instantiate.
## Mark those handled so only a real script error fails the test.
## A stale UID is only forgiven in a cold run, where media UIDs cannot resolve.
func _mark_cold_errors_handled() -> void:
	var errors: Array = gut.error_tracker.get_errors_for_test()
	var assets_cold: bool = false

	for error: GutTrackedError in errors:
		if _is_cold_load_failure(error):
			assets_cold = true
			break

	for error: GutTrackedError in errors:
		if not error.is_engine_error():
			continue

		if _is_cold_load_failure(error):
			error.handled = true
		elif (
			assets_cold
			and error.contains_text("invalid UID")
			and _mentions_media(_error_text(error))
		):
			error.handled = true


func _is_cold_load_failure(error: GutTrackedError) -> bool:
	var text := _error_text(error)
	var failed_load := (
		text.contains("failed loading resource")
		or text.contains("referenced non-existent resource")
	)

	return failed_load and _mentions_media(text)


func _error_text(error: GutTrackedError) -> String:
	return (String(error.code) + " " + String(error.rationale)).to_lower()


func _mentions_media(text: String) -> bool:
	for extension: String in COLD_MEDIA_EXTENSIONS:
		if text.contains("." + extension):
			return true

	return false


func _missing_exports_in(path: String, missing: Array[String]) -> void:
	var scene: PackedScene = load(path)

	if scene == null:
		missing.append("%s :: failed to load" % path)

		return

	var root: Node = scene.instantiate()
	_collect(root, path, missing)
	root.free()


func _collect(node: Node, path: String, missing: Array[String]) -> void:
	var group := ""

	for property: Dictionary in node.get_property_list():
		var usage: int = property["usage"]

		if usage & PROPERTY_USAGE_GROUP:
			group = String(property["name"])
			continue

		if usage & PROPERTY_USAGE_CATEGORY:
			group = ""
			continue

		if not (usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue

		if not (usage & PROPERTY_USAGE_EDITOR):
			continue

		if int(property["type"]) != TYPE_OBJECT:
			continue

		if group == "Optional":
			continue

		if node.get(property["name"]) != null:
			continue

		if _is_cold_media(String(property["hint_string"])):
			continue

		missing.append("%s :: %s.%s" % [path, node.name, property["name"]])

	for child in node.get_children():
		_collect(child, path, missing)


func _is_cold_media(resource_class: String) -> bool:
	if not ClassDB.class_exists(resource_class):
		return false

	for base: String in COLD_MEDIA_CLASSES:
		if resource_class == base or ClassDB.is_parent_class(resource_class, base):
			return true

	return false


## Scenes no other scene instances.
## A scene pulled in by a parent is judged through that parent.
func _root_scene_paths() -> Array[String]:
	var all: Array[String] = _all_scene_paths(SCENES_DIR)
	var roots: Array[String] = []

	for path in all:
		var needle := 'path="%s"' % path
		var referenced := false

		for other in all:
			if other == path:
				continue

			if FileAccess.get_file_as_string(other).contains(needle):
				referenced = true
				break

		if not referenced:
			roots.append(path)

	return roots


func _all_scene_paths(dir_path: String) -> Array[String]:
	var paths: Array[String] = []
	var dir := DirAccess.open(dir_path)

	if dir == null:
		return paths

	dir.list_dir_begin()
	var entry := dir.get_next()

	while entry != "":
		if not entry.begins_with("."):
			var full := dir_path.path_join(entry)

			if dir.current_is_dir():
				paths.append_array(_all_scene_paths(full))
			elif entry.ends_with(".tscn"):
				paths.append(full)

		entry = dir.get_next()

	dir.list_dir_end()

	return paths
