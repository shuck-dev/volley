extends GutErrorTracker

## CI checks out without the LFS art, so loading a scene with a texture logs engine errors.
## GUT fails any test that raises one, though the art never affects what a test checks.

const _IMAGE_EXTENSIONS := "png|webp|exr|hdr|gif|apng|psd|aseprite|ase|kra|svg"

const _AUDIO_EXTENSIONS := "wav|ogg|mp3|flac"

const _VIDEO_EXTENSIONS := "mp4|webm|mov|ogv"

const _ART_EXTENSIONS := _IMAGE_EXTENSIONS + "|" + _AUDIO_EXTENSIONS + "|" + _VIDEO_EXTENSIONS

const _MISSING_ART := (
	"^(Failed loading resource: |.*\\[ext_resource\\] referenced non-existent resource at: )"
	+ "res://assets/\\S*\\.("
	+ _ART_EXTENSIONS
	+ ")\\b"
)

# A resource that fails to load is reported under its own .tres or .tscn path.
const _FAILED_RESOURCE := (
	"(?:Failed loading resource: |\\[ext_resource\\] referenced non-existent resource at: )"
	+ "(res://\\S+?\\.(?:tres|tscn))"
)

const _REFERENCED_ART := 'path="(res://assets/[^"]*\\.(?:' + _ART_EXTENSIONS + '))"'

# A direct audio load fails in the binary loader, whose only path is the .godot sample file.
const _IMPORTED_SAMPLE := (
	"res://\\.godot/imported/([^'/]+\\.(?:" + _ART_EXTENSIONS + "))-[0-9a-f]+\\.sample"
)

const _LFS_POINTER_HEADER := "version https://git-lfs"

var _missing_art_regex := RegEx.create_from_string(_MISSING_ART)
var _failed_resource_regex := RegEx.create_from_string(_FAILED_RESOURCE)
var _referenced_art_regex := RegEx.create_from_string(_REFERENCED_ART)
var _imported_sample_regex := RegEx.create_from_string(_IMPORTED_SAMPLE)
var _asset_paths := {}


## Tracks the error as usual, marking missing art as handled.
func add_error(
	function: String,
	file: String,
	line: int,
	code: String,
	rationale: String,
	editor_notify: bool,
	error_type: int,
	script_backtraces: Array
) -> GutTrackedError:
	var err := super(
		function, file, line, code, rationale, editor_notify, error_type, script_backtraces
	)

	if err != null and err.is_engine_error() and _is_missing_art(code, rationale):
		err.handled = true

	return err


func _is_missing_art(code: String, rationale: String) -> bool:
	if _missing_art_regex.search(code) != null or _missing_art_regex.search(rationale) != null:
		return true

	if _needs_missing_art(code) or _needs_missing_art(rationale):
		return true

	return _is_pointer_art_sample(code) or _is_pointer_art_sample(rationale)


func _is_pointer_art_sample(text: String) -> bool:
	var sample := _imported_sample_regex.search(text)

	if sample == null:
		return false

	var asset_path := _asset_path_named(sample.get_string(1))

	return not asset_path.is_empty() and _is_lfs_pointer(asset_path)


func _asset_path_named(file_name: String) -> String:
	if _asset_paths.has(file_name):
		return String(_asset_paths[file_name])

	var found := _search_for_asset("res://assets", file_name)
	_asset_paths[file_name] = found

	return found


func _search_for_asset(folder_path: String, file_name: String) -> String:
	var folder := DirAccess.open(folder_path)

	if folder == null:
		return ""

	folder.list_dir_begin()

	var entry := folder.get_next()

	while entry != "":
		if not entry.begins_with("."):
			var full_path := folder_path.path_join(entry)

			if folder.current_is_dir():
				var found := _search_for_asset(full_path, file_name)

				if not found.is_empty():
					folder.list_dir_end()

					return found
			elif entry == file_name:
				folder.list_dir_end()

				return full_path

		entry = folder.get_next()

	folder.list_dir_end()

	return ""


# A theme or scene fails whole when its art is an LFS pointer.
# The failure is forgiven only when the art it references really is a pointer in this checkout.
func _needs_missing_art(text: String) -> bool:
	var failed := _failed_resource_regex.search(text)

	if failed == null:
		return false

	var source := FileAccess.get_file_as_string(failed.get_string(1))

	for reference: RegExMatch in _referenced_art_regex.search_all(source):
		if _is_lfs_pointer(reference.get_string(1)):
			return true

	return false


func _is_lfs_pointer(art_path: String) -> bool:
	var file := FileAccess.open(art_path, FileAccess.READ)

	if file == null:
		return true

	return (
		file.get_buffer(_LFS_POINTER_HEADER.length()).get_string_from_ascii() == _LFS_POINTER_HEADER
	)
