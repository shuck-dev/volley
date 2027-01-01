extends Node

## Tracks the balls in play or at rest and reports what happens to them.

## Emitted when a ball is moved into play.
signal ball_added(ball: Ball)

## Emitted when a ball is removed from play.
signal ball_removed(ball: Ball)

## Emitted when a ball is removed from play by a miss.
signal ball_missed(ball: Ball)

## Emitted when a ball enters a new speed range.
signal ball_tier_advanced(ball: Ball, new_tier: int)

## Emitted when the balls in play go from some to none, except on a save clear.
signal last_ball_left_play

## Gap between stacked balls, and how far off the stack a ball still counts as on it.
const COURT_BALL_SPAWN_STACK_OFFSET: float = 24.0

var _court_bounds := CourtBounds.new()

var _balls: Array[Ball] = []

var _had_ball_in_play := false

# Temporary keys for this session, held outside BallManager's state so they stay out of the save.
var _temporary_keys: Dictionary = {}

var _miss_zones: Array[MissZone] = []
var _player_paddle: Node2D
var _ball_drop_point: Vector2
var _starting_ball_point: Vector2


func _ready() -> void:
	SaveManager.save_cleared.connect(_on_save_cleared)


## Pulls the scene-derived facts a Court owns, its ball points, bounds and player paddle.
func set_court(court: Court) -> void:
	_court_bounds = court.bounds
	_ball_drop_point = court.ball_drop_point()
	_starting_ball_point = court.starting_ball_point()
	_player_paddle = court.player_paddle


## Brings back the saved resting balls once the frame ends, with the rest of the scene loaded.
func restore_resting_balls() -> void:
	_load_resting_balls.call_deferred()


## Live position of the player paddle.
func get_player_paddle_position() -> Variant:
	if _player_paddle == null:
		return null

	return _player_paddle.global_position


## The y of the court floor's top edge.
func get_floor_top() -> float:
	return _court_bounds.floor_y


## Where balls left on the floor gather next to Sam.
func get_ball_drop_point() -> Vector2:
	return _ball_drop_point


## Rests a ball on top of the stack next to Sam.
func rest_next_to_sam(ball_key: String) -> void:
	var stack_index: int = _balls.filter(is_on_stack).size()
	var position: Vector2 = _stack_position(get_ball_drop_point(), stack_index)

	release_into_rest(ball_key, position, Vector2.ZERO)
	BallManager.mark_loose_in_venue(ball_key, position)


## Whether [param ball] is in [constant Ball.OUT_REST] in the column where balls stack next to Sam.
func is_on_stack(ball: Ball) -> bool:
	var offset: float = absf(ball.global_position.x - get_ball_drop_point().x)

	return ball.play_state == Ball.PlayState.OUT_REST and offset < COURT_BALL_SPAWN_STACK_OFFSET


## True when any tracked ball is in play, driving the rally-in-progress gate.
func has_ball_in_play() -> bool:
	return count_balls_in_play() > 0


## How many tracked balls are in play, leaving out balls at rest.
func count_balls_in_play() -> int:
	var count := 0

	for ball in _balls:
		if ball.is_in_play():
			count += 1

	return count


## How many of the player's own balls are in play, leaving out temporary ones.
func count_owned_balls_in_play() -> int:
	return (
		_balls
		. filter(func(ball: Ball) -> bool: return ball.is_in_play() and not ball.is_temporary)
		. size()
	)


## Returns the tracked Ball for the exact [param ball_key].
func get_ball_for_key(ball_key: String) -> Ball:
	for ball in _balls:
		if ball.ball_key == ball_key:
			return ball

	return null


## Ensures a tracked Ball at [param position] in [constant Ball.OUT_REST] with [param velocity].
func release_into_rest(ball_key: String, position: Vector2, velocity: Vector2) -> Ball:
	var ball: Ball = get_ball_for_key(ball_key)

	if ball == null:
		ball = _create_ball(ball_key, position, velocity)
	else:
		ball.global_position = position
		ball.reset_physics_interpolation()

	ball.enter_out_rest()
	ball.linear_velocity = velocity

	return ball


## Puts a ball into active play on the court.
func bring_into_play(ball_key: String, spawn_position: Vector2, initial_velocity: Vector2) -> Ball:
	if not BallManager.is_on_court(ball_key):
		BallManager.activate(ball_key)

	var ball: Ball = get_ball_for_key(ball_key)

	if ball != null:
		ball.enter_play()
		ball.global_position = spawn_position
		ball.reset_physics_interpolation()
		ball.linear_velocity = initial_velocity
	else:
		ball = _create_ball(ball_key, spawn_position, initial_velocity)

	_check_last_ball_left_play()

	return ball


## Detaches and frees the ball for [param ball_key], e.g. when it becomes a Kit's static icon.
func release_ball(ball_key: String) -> void:
	var ball: Ball = get_ball_for_key(ball_key)

	if ball == null:
		return

	_detach(ball)

	# Bodies resting on a freed body stay asleep in mid-air, so wake them once it is gone, godot#64890.
	ball.tree_exited.connect(_wake_resting_balls, CONNECT_ONE_SHOT)
	ball.queue_free()


## Returns the live list of tracked balls rather than a copy.
func get_balls() -> Array[Ball]:
	return _balls


## True while [param ball] is a tracked, non-temporary ball asleep on the venue floor.
func is_loose(ball: Ball) -> bool:
	return (
		is_instance_valid(ball)
		and not ball.is_temporary
		and _balls.has(ball)
		and ball.play_state == Ball.PlayState.OUT_REST
		and ball.sleeping
	)


## Has every tracked ball watch the zone for misses, ignoring a null or repeated zone.
func register_miss_zone(zone: MissZone) -> void:
	if zone == null or _miss_zones.has(zone):
		return

	_miss_zones.append(zone)

	for tracked in _balls:
		tracked.register_miss_zone(zone)


## Forgets the zone, so balls added from now on do not watch it.
func unregister_miss_zone(zone: MissZone) -> void:
	_miss_zones.erase(zone)


## Spawns a temporary ball, kept out of the registry and the save.
func spawn_temporary(scene: PackedScene, spawn_position: Vector2, velocity: Vector2) -> Ball:
	var ball: Ball = scene.instantiate()
	ball.court_bounds = _court_bounds
	ball.is_temporary = true

	# Addressable like any other ball, but never registered, so never saved.
	ball.ball_key = BallManager.generate_instance_key(
		scene.resource_path.get_file().get_basename(), _temporary_keys
	)

	_temporary_keys[ball.ball_key] = true

	add_child(ball)

	ball.global_position = spawn_position
	ball.reset_physics_interpolation()
	ball.linear_velocity = velocity

	_register_ball(ball)
	_check_last_ball_left_play()

	return ball


## Frees a temporary ball.
func free_temporary(ball: Ball) -> void:
	if ball == null or not is_instance_valid(ball) or not ball.is_temporary:
		return

	_temporary_keys.erase(ball.ball_key)
	_detach(ball)
	ball.queue_free()


func _create_ball(ball_key: String, spawn_position: Vector2, initial_velocity: Vector2) -> Ball:
	var definition: BallDefinition = BallManager.get_item(ball_key)
	var ball: Ball = definition.scene.instantiate()

	ball.court_bounds = _court_bounds
	ball.ball_key = ball_key
	ball.stats = definition.stats
	ball.speed_tiers = definition.speed_tiers

	add_child(ball)

	ball.global_position = spawn_position
	ball.reset_physics_interpolation()
	ball.linear_velocity = initial_velocity

	_register_ball(ball)

	return ball


func _load_resting_balls() -> void:
	var stacked_keys: Array[String] = BallManager.get_balls_in(Placement.Location.ON_COURT)
	var loose_keys: Array[String] = BallManager.get_balls_in(Placement.Location.LOOSE_IN_VENUE)

	# Grabbing a loose ball stores it and drops its spot, so a save made mid-grab keeps it stored.
	stacked_keys.append_array(BallManager.get_balls_in(Placement.Location.STORED))

	if UpgradeManager.is_owned(UpgradeManager.FETCHER_DOG_KEY):
		_load_fetched_balls(stacked_keys + loose_keys)

		return

	_load_court_balls(stacked_keys)
	_load_loose_balls(loose_keys)


func _load_fetched_balls(keys: Array[String]) -> void:
	if not UpgradeManager.does_dog_refill_feeder():
		_load_court_balls(keys)

		return

	for key in keys:
		BallManager.load_into_feeder(key)


func _stack_position(bottom: Vector2, stack_index: int) -> Vector2:
	return bottom + Vector2(0.0, -COURT_BALL_SPAWN_STACK_OFFSET * stack_index)


func _load_court_balls(keys: Array[String]) -> void:
	# A new save's court loads before any play, so only starting balls are on it.
	var bottom: Vector2 = _starting_ball_point if SaveManager.is_new_save else get_ball_drop_point()

	for stack_index in keys.size():
		var key: String = keys[stack_index]
		var position: Vector2 = _stack_position(bottom, stack_index)

		BallManager.mark_loose_in_venue(key, position)
		_spawn_resting_ball(key, position)


func _load_loose_balls(keys: Array[String]) -> void:
	for key in keys:
		_spawn_resting_ball(key, BallManager.get_venue_position(key, get_ball_drop_point()))


func _spawn_resting_ball(ball_key: String, position: Vector2) -> void:
	var ball := _create_ball(ball_key, position, Vector2.ZERO)
	ball.enter_out_rest()


func _detach(old_ball: Ball) -> void:
	if old_ball == null:
		return

	var was_tracked: bool = _balls.has(old_ball)
	_balls.erase(old_ball)

	if was_tracked:
		ball_removed.emit(old_ball)

		_check_last_ball_left_play()


func _check_last_ball_left_play() -> void:
	var had_ball_in_play := _had_ball_in_play
	_had_ball_in_play = has_ball_in_play()

	if had_ball_in_play and not _had_ball_in_play:
		last_ball_left_play.emit()


func _wake_resting_balls() -> void:
	for ball in _balls:
		if is_instance_valid(ball) and ball.play_state == Ball.PlayState.OUT_REST:
			ball.sleeping = false


func _register_ball(ball: Ball) -> void:
	if ball == null or _balls.has(ball):
		return

	_balls.append(ball)

	if not ball.missed.is_connected(_on_ball_missed):
		ball.missed.connect(_on_ball_missed)

	if not ball.tier_advanced.is_connected(_on_ball_tier_advanced):
		ball.tier_advanced.connect(_on_ball_tier_advanced)

	# Godot matches a bound callable by method and bind count only, which is safe on a per-ball signal.
	var on_settled: Callable = _on_ball_sleeping_state_changed.bind(ball)

	if not ball.sleeping_state_changed.is_connected(on_settled):
		ball.sleeping_state_changed.connect(on_settled)

	# No play check here, since a new ball reads as in play even when its caller is about to rest it.
	if not ball.play_state_changed.is_connected(_on_ball_play_state_changed):
		ball.play_state_changed.connect(_on_ball_play_state_changed)

	for zone in _miss_zones:
		ball.register_miss_zone(zone)

	ball_added.emit(ball)


func _on_ball_missed(ball: Ball) -> void:
	if not _balls.has(ball):
		return

	ball_missed.emit(ball)

	free_temporary.call_deferred(ball)


func _on_ball_play_state_changed(_state: Ball.PlayState) -> void:
	_check_last_ball_left_play()


func _on_ball_sleeping_state_changed(ball: Ball) -> void:
	if not is_loose(ball):
		return

	BallManager.mark_loose_in_venue(ball.ball_key, ball.global_position)


# Frees autoload children on save clear, as the scene reload leaves them standing.
func _on_save_cleared() -> void:
	for ball in _balls:
		ball.queue_free()

	_balls.clear()
	_had_ball_in_play = false


func _on_ball_tier_advanced(ball: Ball, new_tier: int) -> void:
	if not _balls.has(ball):
		return

	ball_tier_advanced.emit(ball, new_tier)
