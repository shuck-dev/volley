## Catches the engine's errors and warnings for a playtest recording, holding them until it writes.

class_name PlaytestErrorLogger
extends Logger

const _ERROR_TYPE_NAMES: Array[String] = ["error", "warning", "script_error", "shader_error"]

# The engine calls a logger from any thread, so the pending entries sit behind a lock.
var _mutex := Mutex.new()
var _pending: Array[String] = []
var _is_catching := false


func _log_error(
	function: String,
	file: String,
	line: int,
	code: String,
	rationale: String,
	_editor_notify: bool,
	error_type: int,
	script_backtraces: Array[ScriptBacktrace]
) -> void:
	var message := rationale if rationale != "" else code

	var detail := (
		"type=%s message=%s at=%s:%d function=%s%s"
		% [
			_ERROR_TYPE_NAMES[error_type],
			message,
			file,
			line,
			function,
			_script_location(script_backtraces),
		]
	)

	_hold(detail)


func _log_message(message: String, error: bool) -> void:
	if not error:
		return

	_hold("type=stderr message=%s" % message.strip_edges())


## Starts or stops holding entries, dropping any still held when it stops.
func set_catching(is_catching: bool) -> void:
	_mutex.lock()

	_is_catching = is_catching

	if not is_catching:
		_pending.clear()

	_mutex.unlock()


## Hands over every entry caught since the last call, oldest first.
func take_pending() -> Array[String]:
	_mutex.lock()

	var taken := _pending
	_pending = []

	_mutex.unlock()

	return taken


func _hold(detail: String) -> void:
	_mutex.lock()

	if _is_catching:
		_pending.append(detail)

	_mutex.unlock()


# A push_error reports the engine's own C++ line, so the script frame is where it really came from.
func _script_location(script_backtraces: Array[ScriptBacktrace]) -> String:
	for backtrace: ScriptBacktrace in script_backtraces:
		if backtrace.is_empty():
			continue

		return " script=%s:%d" % [backtrace.get_frame_file(0), backtrace.get_frame_line(0)]

	return ""
