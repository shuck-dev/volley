extends "res://addons/gut/error_tracker.gd"

## Error tracker that flags missing res://assets/ resource errors as handled.

const _MISSING_ART := "^(Failed loading resource: |.*\\[ext_resource\\] referenced non-existent resource at: )res://assets/"

var _missing_art := RegEx.create_from_string(_MISSING_ART)


## Flags a missing res://assets/ resource error as handled so it never fails a test.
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
	return _missing_art.search(code) != null or _missing_art.search(rationale) != null
