## Writes soul and rally events to a CSV file while recording, so pacing is measured from play.
## Listens to existing game signals only, and holds no connection while recording is off.

class_name PlaytestRecorder
extends Node

const DIRECTORY := "user://playtest"
const HEADER := "wall_seconds,game_seconds,event,soul_balance,total_soul_earned,detail"

## Absolute path of the current or most recent recording, empty before the first.
var file_path := ""

var _file: FileAccess
var _court: Court
var _wall_start_milliseconds := 0
var _game_seconds := 0.0
var _last_balance := 0
var _last_total_earned := 0
var _ball_callables: Dictionary = {}
var _paddle_callables: Dictionary = {}


func _ready() -> void:
	set_physics_process(false)


func _exit_tree() -> void:
	stop()


func _physics_process(delta: float) -> void:
	_game_seconds += delta


## Opens a new file and starts recording, returning its absolute path or an empty string on failure.
func start() -> String:
	if is_recording():
		return file_path

	DirAccess.make_dir_recursive_absolute(DIRECTORY)

	_file = FileAccess.open(_unique_path(), FileAccess.WRITE)

	if _file == null:
		return ""

	file_path = _file.get_path_absolute()
	_file.store_line(HEADER)

	_wall_start_milliseconds = Time.get_ticks_msec()
	_game_seconds = 0.0
	_last_balance = EconomyManager.get_soul_balance()
	_last_total_earned = EconomyManager.get_total_soul_earned()

	_connect_sources()
	set_physics_process(true)

	_record("recording_started")

	return file_path


func stop() -> void:
	if not is_recording():
		return

	_record("recording_stopped")

	set_physics_process(false)
	_disconnect_sources()

	_file.close()
	_file = null


func is_recording() -> bool:
	return _file != null


func set_court(court: Court) -> void:
	assert(court != null, "PlaytestRecorder.set_court needs a court, use clear_court to drop it")

	clear_court()

	_court = court

	if is_recording():
		_connect_court()


func clear_court() -> void:
	if is_recording():
		_disconnect_court()

	_court = null


func _unique_path() -> String:
	var stamp := Time.get_datetime_string_from_system(false).replace("T", "_").replace(":", "-")
	var path := "%s/%s.csv" % [DIRECTORY, stamp]
	var suffix := 2

	while FileAccess.file_exists(path):
		path = "%s/%s_%d.csv" % [DIRECTORY, stamp, suffix]
		suffix += 1

	return path


func _connect_sources() -> void:
	for connection: Array in _source_connections():
		var source: Signal = connection[0]
		var handler: Callable = connection[1]
		source.connect(handler)

	for ball in BallTracker.get_balls():
		_watch_ball(ball)

	_connect_court()


func _disconnect_sources() -> void:
	for connection: Array in _source_connections():
		var source: Signal = connection[0]
		var handler: Callable = connection[1]
		source.disconnect(handler)

	for ball: Variant in _ball_callables.keys():
		_unwatch_ball(ball)

	_disconnect_court()


func _source_connections() -> Array[Array]:
	return [
		[BallTracker.ball_added, _watch_ball],
		[BallTracker.ball_removed, _unwatch_ball],
		[BallTracker.ball_missed, _on_ball_missed],
		[EconomyManager.soul_balance_changed, _on_soul_balance_changed],
		[UpgradeManager.upgrade_level_changed, _on_upgrade_level_changed],
	]


func _connect_court() -> void:
	if not is_instance_valid(_court):
		return

	for connection: Array in _court_connections():
		var source: Signal = connection[0]
		var handler: Callable = connection[1]
		source.connect(handler)

	_watch_paddles()


func _disconnect_court() -> void:
	if not is_instance_valid(_court):
		return

	for connection: Array in _court_connections():
		var source: Signal = connection[0]
		var handler: Callable = connection[1]
		source.disconnect(handler)

	_unwatch_paddles()


func _court_connections() -> Array[Array]:
	return [
		[_court.auto_play_changed, _on_autoplay_changed],
		[_court.partner_changed, _watch_paddles],
		[_court.tier_reward_handler.payout_computed, _on_payout_computed],
	]


func _watch_ball(ball: Ball) -> void:
	if ball == null or _ball_callables.has(ball):
		return

	var callable := _on_ball_state_changed.bind(ball)
	ball.play_state_changed.connect(callable)

	_ball_callables[ball] = callable


func _unwatch_ball(ball: Variant) -> void:
	var callable: Callable = _ball_callables.get(ball, Callable())

	_ball_callables.erase(ball)

	if is_instance_valid(ball) and callable.is_valid():
		var watched: Ball = ball

		if watched.play_state_changed.is_connected(callable):
			watched.play_state_changed.disconnect(callable)


func _watch_paddles() -> void:
	_unwatch_paddles()

	for paddle: Paddle in [_court.player_paddle, _court.partner_paddle]:
		if paddle == null:
			continue

		var callable := _on_paddle_hit.bind(paddle)
		paddle.paddle_hit.connect(callable)

		_paddle_callables[paddle] = callable


func _unwatch_paddles() -> void:
	for paddle: Variant in _paddle_callables.keys():
		var callable: Callable = _paddle_callables[paddle]

		if is_instance_valid(paddle):
			var watched: Paddle = paddle

			if watched.paddle_hit.is_connected(callable):
				watched.paddle_hit.disconnect(callable)

	_paddle_callables.clear()


func _on_paddle_hit(ball: Ball, paddle: Paddle) -> void:
	_record("paddle_hit", "paddle=%s %s" % [paddle.name, _describe_ball(ball)])


func _on_ball_missed(ball: Ball) -> void:
	_record("miss", _describe_ball(ball))


func _on_payout_computed(ball: Ball, banked_soul: float, payout: int) -> void:
	var detail := (
		"ball=%s banked_soul=%.1f payout=%d new_multiplier=%.1f"
		% [_ball_name(ball), banked_soul, payout, ball.soul_multiplier]
	)

	_record("payout", detail)


func _on_ball_state_changed(state: Ball.PlayState, ball: Ball) -> void:
	_record("ball_state", "ball=%s state=%s" % [_ball_name(ball), Ball.PlayState.find_key(state)])


func _on_autoplay_changed(is_active: bool) -> void:
	_record("autoplay", "enabled=%s" % is_active)


func _on_upgrade_level_changed(upgrade_key: StringName, level: int) -> void:
	_record("upgrade_level", "upgrade=%s level=%d" % [upgrade_key, level])


func _on_soul_balance_changed(balance: int) -> void:
	var total_earned := EconomyManager.get_total_soul_earned()

	if balance == _last_balance and total_earned == _last_total_earned:
		return

	var event := "soul_refund"
	var points := balance - _last_balance

	if total_earned > _last_total_earned:
		event = "soul_gain"
		points = total_earned - _last_total_earned
	elif balance < _last_balance:
		event = "soul_spend"
		points = _last_balance - balance

	_last_balance = balance
	_last_total_earned = total_earned

	_record(event, "points=%d" % points)


func _describe_ball(ball: Ball) -> String:
	return (
		"ball=%s speed=%.0f multiplier=%.1f banked_soul=%.1f"
		% [_ball_name(ball), ball.speed, ball.soul_multiplier, ball.accumulated_soul]
	)


func _ball_name(ball: Ball) -> String:
	return ball.ball_key if ball.ball_key != "" else "ball"


func _record(event: String, detail: String = "") -> void:
	var wall_seconds := (Time.get_ticks_msec() - _wall_start_milliseconds) / 1000.0
	var quoted_detail := detail.replace('"', '""')
	var balance := EconomyManager.get_soul_balance()
	var total_earned := EconomyManager.get_total_soul_earned()
	var row := (
		'%.3f,%.3f,%s,%d,%d,"%s"'
		% [wall_seconds, _game_seconds, event, balance, total_earned, quoted_detail]
	)

	_file.store_line(row)
	_file.flush()
