## Times each drawn frame's script, physics and draw work, reporting regular samples and spikes.

class_name PlaytestFrameTimer
extends Node

## Emitted every [constant SAMPLE_SECONDS] with the frames since the last sample summed up.
signal sampled(detail: String)

## Emitted when one frame runs long, with where its time went.
signal spiked(detail: String)

const SAMPLE_SECONDS := 2.0

## A frame shorter than this is never a spike, in milliseconds.
const SPIKE_MILLISECONDS := 25.0

## How many times the last sample's mean a spike must reach, so steady slowness is no spike.
const SPIKE_FACTOR := 2.0

## Spike rows written between two samples, so logging a slowdown does not add to it.
const SPIKE_ROWS_PER_SAMPLE := 5

const LAST_PRIORITY := 1 << 30

# Held from start to stop, as the recorder stops this node after it has left the tree.
var _tree: SceneTree

var _mote_nodes := 0
var _mote_fields: Array[SoulMoteField] = []

# Microsecond marks within the current frame.
var _frame_began := 0
var _physics_began := 0
var _tick_began := 0
var _process_began := 0
var _draw_began := 0

var _tick_script_microseconds := 0
var _ticks := 0

var _frames := 0
var _total := FrameTimes.new()
var _longest_frame := 0.0
var _longest_gpu := 0.0
var _spikes := 0
var _last_mean_frame := 0.0


## Milliseconds of one frame, or summed over several.
class FrameTimes:
	var frame := 0.0
	var script_work := 0.0
	var physics := 0.0
	var draw_and_wait := 0.0

	func add(other: FrameTimes) -> void:
		frame += other.frame
		script_work += other.script_work
		physics += other.physics
		draw_and_wait += other.draw_and_wait

	func describe(frame_count: int) -> String:
		return (
			"frame_ms=%.2f script_ms=%.2f physics_ms=%.2f draw_and_wait_ms=%.2f other_ms=%.2f"
			% [
				frame / frame_count,
				script_work / frame_count,
				physics / frame_count,
				draw_and_wait / frame_count,
				_other() / frame_count,
			]
		)

	# Input, audio and the frame rate cap's sleep fall outside the timed work.
	func _other() -> float:
		return frame - script_work - physics - draw_and_wait


# Running last in each physics tick marks where the scripts end and the physics server starts.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = LAST_PRIORITY
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	_tick_script_microseconds += Time.get_ticks_usec() - _tick_began


## Starts timing from the next drawn frame, doing nothing when already started.
func start() -> void:
	if _tree != null:
		return

	_tree = get_tree()
	_mote_nodes = _tree.root.find_children("*", "SoulMote", true, false).size()
	_mote_fields.assign(_tree.root.find_children("*", "SoulMoteField", true, false))
	_frame_began = 0
	_last_mean_frame = 0.0

	_clear_frame()
	_clear_sample()

	_tree.node_added.connect(_on_node_added)
	_tree.node_removed.connect(_on_node_removed)
	_tree.physics_frame.connect(_on_physics_frame)
	_tree.process_frame.connect(_on_process_frame)
	RenderingServer.frame_pre_draw.connect(_on_frame_pre_draw)
	RenderingServer.frame_post_draw.connect(_on_frame_post_draw)

	_measure_render_time(true)
	set_physics_process(true)


## Stops timing and drops the unfinished sample, doing nothing when not started.
func stop() -> void:
	if _tree == null:
		return

	_tree.node_added.disconnect(_on_node_added)
	_tree.node_removed.disconnect(_on_node_removed)
	_tree.physics_frame.disconnect(_on_physics_frame)
	_tree.process_frame.disconnect(_on_process_frame)
	RenderingServer.frame_pre_draw.disconnect(_on_frame_pre_draw)
	RenderingServer.frame_post_draw.disconnect(_on_frame_post_draw)

	_measure_render_time(false)
	set_physics_process(false)

	_tree = null


func _on_node_added(node: Node) -> void:
	if node is SoulMote:
		_mote_nodes += 1
	elif node is SoulMoteField:
		_mote_fields.append(node)


func _on_node_removed(node: Node) -> void:
	if node is SoulMote:
		_mote_nodes -= 1
	elif node is SoulMoteField:
		_mote_fields.erase(node)


func _on_physics_frame() -> void:
	_tick_began = Time.get_ticks_usec()
	_ticks += 1

	if _physics_began == 0:
		_physics_began = _tick_began


func _on_process_frame() -> void:
	_process_began = Time.get_ticks_usec()


func _on_frame_pre_draw() -> void:
	_draw_began = Time.get_ticks_usec()


# The draw span holds the buffer swap, so it includes any wait for the graphics card or vsync.
func _on_frame_post_draw() -> void:
	var now: int = Time.get_ticks_usec()

	if _frame_began > 0 and _process_began > _frame_began:
		_finish_frame(now)

	_clear_frame()

	# Read again, so the time spent writing rows stays out of the next frame.
	_frame_began = Time.get_ticks_usec()


func _finish_frame(now: int) -> void:
	var times := FrameTimes.new()
	var physics_microseconds: int = _process_began - _physics_began if _physics_began > 0 else 0

	times.frame = _to_milliseconds(now - _frame_began)
	times.script_work = _to_milliseconds(_draw_began - _process_began + _tick_script_microseconds)
	times.physics = _to_milliseconds(physics_microseconds - _tick_script_microseconds)
	times.draw_and_wait = _to_milliseconds(now - _draw_began)

	_frames += 1
	_total.add(times)
	_longest_frame = maxf(_longest_frame, times.frame)
	_longest_gpu = maxf(
		_longest_gpu,
		RenderingServer.viewport_get_measured_render_time_gpu(_tree.root.get_viewport_rid())
	)

	if _is_spike(times.frame):
		_spikes += 1

		if _spikes <= SPIKE_ROWS_PER_SAMPLE:
			spiked.emit("%s ticks=%d motes=%d" % [times.describe(1), _ticks, _count_motes()])

	if _total.frame >= SAMPLE_SECONDS * 1000.0:
		_finish_sample()


# The first sample has no mean to compare with yet, so its slow frames show in its longest frame.
func _is_spike(frame_milliseconds: float) -> bool:
	if _last_mean_frame == 0.0:
		return false

	return frame_milliseconds >= maxf(SPIKE_MILLISECONDS, _last_mean_frame * SPIKE_FACTOR)


func _finish_sample() -> void:
	_last_mean_frame = _total.frame / _frames

	var timing := (
		"fps=%.1f %s frame_ms_max=%.2f gpu_ms_max=%.2f spikes=%d"
		% [
			1000.0 / _last_mean_frame,
			_total.describe(_frames),
			_longest_frame,
			_longest_gpu,
			_spikes
		]
	)
	var load_counts := (
		"motes=%d nodes=%d draw_calls=%d memory_mb=%.1f video_memory_mb=%.1f"
		% [
			_count_motes(),
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			(
				Performance.get_monitor(Performance.MEMORY_STATIC)
				/ PlaytestSnapshot.BYTES_PER_MEGABYTE
			),
			(
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
				/ PlaytestSnapshot.BYTES_PER_MEGABYTE
			),
		]
	)

	sampled.emit("%s %s" % [timing, load_counts])

	_clear_sample()


# Burst motes are data in a field rather than nodes, so the node counter misses them.
func _count_motes() -> int:
	var total := _mote_nodes

	for field in _mote_fields:
		total += field.mote_count()

	return total


func _clear_frame() -> void:
	_physics_began = 0
	_tick_script_microseconds = 0
	_ticks = 0


func _clear_sample() -> void:
	_frames = 0
	_total = FrameTimes.new()
	_longest_frame = 0.0
	_longest_gpu = 0.0
	_spikes = 0


func _measure_render_time(is_measured: bool) -> void:
	RenderingServer.viewport_set_measure_render_time(_tree.root.get_viewport_rid(), is_measured)


func _to_milliseconds(microseconds: int) -> float:
	return microseconds / 1000.0
