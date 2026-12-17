## Records a playtest to a CSV: what the player did, what the game did back, and every engine error.

class_name PlaytestRecorder
extends Node

var _log := PlaytestLog.new()
var _events := PlaytestEvents.new(_log)
var _error_logger := PlaytestErrorLogger.new()
var _watched_nodes: Dictionary[Node, Array] = {}
var _is_logger_added := false


func _ready() -> void:
	set_process(false)
	set_physics_process(false)


func _exit_tree() -> void:
	stop()


func _process(_delta: float) -> void:
	_write_caught_errors()


func _physics_process(delta: float) -> void:
	_log.advance(delta)


## Opens a new file and starts recording, returning its absolute path or an empty string on failure.
func start() -> String:
	if is_recording():
		return _log.path

	if not _log.open(PlaytestEvents.STATE_COLUMNS):
		return ""

	_events.record_start(get_window().size)

	_connect_all(_events.autoload_connections())
	get_tree().node_added.connect(_watch_node)

	for node: Node in get_tree().root.find_children("*", "", true, false):
		_watch_node(node)

	# The engine reads its loggers from other threads with no lock, so this one is added once.
	if not _is_logger_added:
		OS.add_logger(_error_logger)
		_is_logger_added = true

	_error_logger.set_catching(true)
	set_process(true)
	set_physics_process(true)

	return _log.path


## Stops watching the game and closes the log, doing nothing when not recording.
func stop() -> void:
	if not is_recording():
		return

	_write_caught_errors()
	_error_logger.set_catching(false)

	_events.record("recording_stopped")

	set_process(false)
	set_physics_process(false)

	get_tree().node_added.disconnect(_watch_node)
	_disconnect_all(_events.autoload_connections())

	for node: Node in _watched_nodes.keys():
		_unwatch_node(node)

	_log.close()


## True while a log file is open.
func is_recording() -> bool:
	return _log.is_open()


# The scenes come and go under the dev HUD, so each piece is watched by its type as it enters.
func _watch_node(node: Node) -> void:
	if _watched_nodes.has(node):
		return

	var connections := _events.node_connections(node)

	if connections.is_empty():
		return

	connections.append([node.tree_exiting, _unwatch_node.bind(node)])
	_connect_all(connections)

	_watched_nodes[node] = connections


func _unwatch_node(node: Node) -> void:
	if not _watched_nodes.has(node):
		return

	var connections: Array[Array] = []
	connections.assign(_watched_nodes[node])

	_watched_nodes.erase(node)
	_disconnect_all(connections)


func _connect_all(connections: Array[Array]) -> void:
	for connection: Array in connections:
		var source: Signal = connection[0]
		var handler: Callable = connection[1]

		source.connect(handler)


func _disconnect_all(connections: Array[Array]) -> void:
	for connection: Array in connections:
		var source: Signal = connection[0]
		var handler: Callable = connection[1]

		if source.is_connected(handler):
			source.disconnect(handler)


func _write_caught_errors() -> void:
	for detail: String in _error_logger.take_pending():
		_events.record("engine_error", detail)
