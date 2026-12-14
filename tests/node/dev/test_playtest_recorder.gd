extends GutTest

const SOUL_ROW_PATTERN := '^(\\d+\\.\\d{3}),(\\d+\\.\\d{3}),([a-z_]+),(\\d+),(\\d+),"(.*)"$'
const FILE_NAME_PATTERN := "^.+/playtest/\\d{4}-\\d{2}-\\d{2}_\\d{2}-\\d{2}-\\d{2}\\.csv$"

var soul_event_cases: Array = (
	ParameterFactory
	. named_parameters(
		["starting_balance", "action", "points", "event", "recorded_points"],
		[
			[100, "add_soul", 7, "soul_gain", 7],  # earning raises total earned
			[100, "subtract_soul", 4, "soul_spend", 4],  # balance falls, total earned stays
			[100, "refund_soul", 3, "soul_refund", 3],  # balance rises, total earned stays
			[5, "subtract_soul", 20, "soul_spend", 5],  # spending clamps at zero, so only 5 is lost
		]
	)
)

var _recorder: PlaytestRecorder
var _files_before: PackedStringArray


func before_each() -> void:
	BallTestHelpers.use_autoloads(self, [])

	_files_before = _files()
	_recorder = PlaytestRecorder.new()

	add_child_autofree(_recorder)


func after_each() -> void:
	get_tree().paused = false

	_recorder.stop()

	for file_name in _files():
		if not _files_before.has(file_name):
			DirAccess.remove_absolute("%s/%s" % [PlaytestRecorder.DIRECTORY, file_name])


func test_recording_writes_header_then_started_row() -> void:
	var path := _recorder.start()

	var lines := FileAccess.get_file_as_string(path).split("\n", false)

	assert_eq(lines[0], PlaytestRecorder.HEADER)
	assert_eq(lines.size(), 2)
	assert_eq(_columns(lines[1])[2], "recording_started")


func test_stopping_writes_stopped_row_last() -> void:
	var path := _recorder.start()

	EconomyManager.add_soul(5)
	_recorder.stop()

	var rows := _rows(path)

	assert_eq(rows[-1].event, "recording_stopped")
	assert_eq(rows[-2].event, "soul_gain")


func test_soul_change_is_classed_by_what_happened_to_balance(
	row = use_parameters(soul_event_cases)
) -> void:
	SaveManager.economy.soul_balance = row.starting_balance
	SaveManager.economy.total_soul_earned = row.starting_balance

	var path := _recorder.start()

	EconomyManager.call(row.action, row.points)

	var recorded := _rows(path)[-1]

	assert_eq(recorded.event, row.event)
	assert_eq(recorded.detail, "points=%d" % row.recorded_points)


func test_row_holds_seconds_event_balances_and_detail_in_header_order() -> void:
	var path := _recorder.start()

	EconomyManager.add_soul(7)

	var line := FileAccess.get_file_as_string(path).split("\n", false)[-1]
	var parts := RegEx.create_from_string(SOUL_ROW_PATTERN).search(line)

	assert_not_null(parts, "row does not match the header columns: %s" % line)
	assert_eq(parts.get_string(3), "soul_gain")
	assert_eq(int(parts.get_string(4)), EconomyManager.get_soul_balance())
	assert_eq(int(parts.get_string(5)), EconomyManager.get_total_soul_earned())
	assert_eq(parts.get_string(6), "points=7")


func test_detail_doubles_quote_marks_so_row_stays_one_field() -> void:
	var path := _recorder.start()

	UpgradeManager.upgrade_level_changed.emit(&'odd"key', 2)

	var line := FileAccess.get_file_as_string(path).split("\n", false)[-1]

	assert_true(line.ends_with('"upgrade=odd""key level=2"'), line)


func test_file_name_is_session_start_time() -> void:
	var path := _recorder.start()

	assert_not_null(RegEx.create_from_string(FILE_NAME_PATTERN).search(path), path)
	assert_true(FileAccess.file_exists(path))


func test_file_name_takes_suffix_two_when_same_second_file_exists() -> void:
	var blocked := _block_current_and_next_second()

	var path := _recorder.start()

	assert_true(path.ends_with("_2.csv"), path)
	assert_false(blocked.has(path))


func test_file_name_takes_suffix_three_when_suffix_two_file_exists() -> void:
	var blocked := _block_current_and_next_second()

	for blocked_path in blocked.duplicate():
		_create_file(blocked_path.trim_suffix(".csv") + "_2.csv")

	var path := _recorder.start()

	assert_true(path.ends_with("_3.csv"), path)


func test_starting_while_recording_returns_same_file() -> void:
	var first_path := _recorder.start()

	var second_path := _recorder.start()

	assert_eq(second_path, first_path)


func test_game_seconds_count_physics_time_while_running() -> void:
	var path := _recorder.start()
	var frame_count := 10

	await wait_physics_frames(frame_count)

	EconomyManager.add_soul(1)

	var tick := 1.0 / Engine.physics_ticks_per_second

	assert_almost_eq(_rows(path)[-1].game_seconds, frame_count * tick, tick * 2.0)


func test_game_seconds_stop_counting_while_tree_is_paused() -> void:
	var path := _recorder.start()

	await wait_physics_frames(5)

	EconomyManager.add_soul(1)

	get_tree().paused = true

	await wait_physics_frames(10)

	EconomyManager.add_soul(1)

	var rows := _rows(path)

	assert_gt(rows[-2].game_seconds, 0.0)
	assert_eq(rows[-1].game_seconds, rows[-2].game_seconds)


func test_recorder_connects_nothing_while_recording_is_off() -> void:
	_recorder.set_court(_make_court())

	assert_eq(_connections_to_recorder(), 0)

	_recorder.start()

	assert_gt(_connections_to_recorder(), 0, "starting must connect, or this test proves nothing")

	_recorder.stop()

	assert_eq(_connections_to_recorder(), 0)


func test_recorder_writes_payout_row_only_while_court_is_set_and_recording() -> void:
	var court := _make_court()
	var ball: Ball = autofree(Ball.new())

	_recorder.set_court(court)

	court.tier_reward_handler.payout_computed.emit(ball, 12.5, 13)

	assert_eq(_recorder.file_path, "")

	var path := _recorder.start()

	court.tier_reward_handler.payout_computed.emit(ball, 12.5, 13)

	var rows_with_court := _rows(path)

	assert_eq(rows_with_court[-1].event, "payout")
	assert_eq(rows_with_court[-1].detail, "ball=ball banked_soul=12.5 payout=13")

	_recorder.clear_court()

	court.tier_reward_handler.payout_computed.emit(ball, 1.0, 1)

	assert_eq(_rows(path).size(), rows_with_court.size())


func test_stopping_before_any_recording_writes_no_file() -> void:
	_recorder.stop()

	assert_eq(_recorder.file_path, "")
	assert_eq(_files(), _files_before)


func _make_court() -> Court:
	var court: Court = autofree(Court.new())

	court.tier_reward_handler = autofree(TierRewardHandler.new())

	return court


func _connections_to_recorder() -> int:
	var watched: Array[Signal] = [
		BallTracker.ball_added,
		BallTracker.ball_removed,
		BallTracker.ball_missed,
		BallTracker.ball_tier_advanced,
		EconomyManager.soul_balance_changed,
		UpgradeManager.upgrade_level_changed,
	]
	var court: Court = _recorder._court

	if court != null:
		(
			watched
			. append_array(
				[
					court.auto_play_changed,
					court.partner_changed,
					court.tier_reward_handler.payout_computed,
				]
			)
		)

	var count := 0

	for watched_signal in watched:
		for connection in watched_signal.get_connections():
			if connection.callable.get_object() == _recorder:
				count += 1

	return count


## Rows after the header, keyed by column.
func _rows(path: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var lines := FileAccess.get_file_as_string(path).split("\n", false)

	for line in lines.slice(1):
		var columns := _columns(line)

		(
			rows
			. append(
				{
					"wall_seconds": float(columns[0]),
					"game_seconds": float(columns[1]),
					"event": columns[2],
					"detail": columns[5].trim_prefix('"').trim_suffix('"'),
				}
			)
		)

	return rows


func _columns(line: String) -> PackedStringArray:
	return line.split(",", true, 5)


## Creates a file for this second and the next, so a tick over the boundary still collides.
func _block_current_and_next_second() -> PackedStringArray:
	DirAccess.make_dir_recursive_absolute(PlaytestRecorder.DIRECTORY)

	var now := Time.get_unix_time_from_datetime_dict(Time.get_datetime_dict_from_system(false))
	var blocked := PackedStringArray()

	for offset in [0, 1]:
		var stamp := Time.get_datetime_string_from_unix_time(now + offset)
		stamp = stamp.replace("T", "_").replace(":", "-")

		blocked.append(_create_file("%s/%s.csv" % [PlaytestRecorder.DIRECTORY, stamp]))

	return blocked


func _create_file(path: String) -> String:
	FileAccess.open(path, FileAccess.WRITE).close()

	return path


func _files() -> PackedStringArray:
	if not DirAccess.dir_exists_absolute(PlaytestRecorder.DIRECTORY):
		return PackedStringArray()

	return DirAccess.get_files_at(PlaytestRecorder.DIRECTORY)
