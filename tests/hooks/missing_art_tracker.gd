extends GutErrorTracker

## CI checks out without the LFS art, so loading a scene with a texture logs engine errors.
## GUT fails any test that raises one, though the art never affects what a test checks.

const _ART_EXTENSIONS := "png|webp|exr|hdr|gif|apng|wav|ogg|mp3|flac|mp4|webm|mov|ogv|psd|aseprite|ase|kra|svg"
const _MISSING_ART := (
	"^(Failed loading resource: |.*\\[ext_resource\\] referenced non-existent resource at: )"
	+ "res://assets/\\S*\\.("
	+ _ART_EXTENSIONS
	+ ")\\b"
)

var _missing_art_regex := RegEx.create_from_string(_MISSING_ART)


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
	return _missing_art_regex.search(code) != null or _missing_art_regex.search(rationale) != null
