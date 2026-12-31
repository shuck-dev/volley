## The court where the paddles, balls and volley play out.

class_name Court
extends Node2D

signal volley_count_changed(count: int)
signal personal_volley_best_changed(best: int)
signal auto_play_changed(is_active: bool)
signal partner_changed

## Apex ceiling in pixels above the soul bound, passed to every ball this court spawns.
@export var arc_height_max: float = 220.0

@export_group("Controllers")
## Drives the player's paddle while autoplay is on.
@export var autoplay_controller: AutoplayController

## Pays out a ball's consolidation when it climbs a tier.
@export var tier_reward_handler: TierRewardHandler

## Releases a consolidation's payout as a burst of soul.
@export var soul_burst_handler: SoulBurstHandler

## The field whose burst motes fly to the player's paddle.
@export var soul_mote_field: SoulMoteField

@export_group("Bounds")
## Marks the soul bound's height.
@export var soul_bound: Marker2D

## The court floor's collider, whose top edge balls bounce off.
@export var floor_shape: CollisionShape2D

## The wall opposite the player.
@export var wall: CourtSurface

@export_group("Spawns")
## Where the player's paddle spawns.
@export var player_spawn: Marker2D

## Where a partner's paddle spawns.
@export var partner_spawn: Marker2D

@export_group("Ball Spawns")
## The column where balls left out gather.
@export var court_ball_spawn: Marker2D

## Where the ball given with a new game waits for the player.
@export var starting_ball_spawn: Marker2D

## How far above the floor top a dropped ball's centre starts.
@export var ball_drop_height: float = 5.0

## How far above the floor top the starting ball's centre rests.
@export var starting_ball_height: float = 11.0

@export_group("Sounds")
## Plays as a ball passes Sam into the miss zone, louder the faster it was going.
@export var miss_sound: ImpactSound

@export_group("Scenes")
## The scene spawned as the player's paddle.
@export var player_paddle_scene: PackedScene

## Built on ready, before BallTracker reads it to hand to each ball.
var bounds: CourtBounds

var player_paddle: PlayerPaddle
var partner_paddle: PartnerPaddle

var _volley_streak_tracker: VolleyStreakTracker

# Unread, but it loads the drag scripts at startup or GUT leaks at exit, godot#122022 godot#123883.
@warning_ignore("unused_private_class_variable")
var _load_order_anchor: ItemDragController


func _ready() -> void:
	bounds = CourtBounds.new(
		soul_bound.global_position.y, arc_height_max, floor_top(), wall.face_x()
	)

	_start_volley_tracking()
	_spawn_player_paddle()
	_wire_paddle()
	_start_autoplay()
	_set_up_ball_tracker()
	_restore_partner()
	_connect_progression_signals()

	personal_volley_best_changed.emit(SaveManager.records.personal_volley_best)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_autoplay"):
		toggle_autoplay()


## Turns autoplay on or off, once the Autoplay upgrade is owned.
func toggle_autoplay() -> void:
	if UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY):
		autoplay_controller.toggle()


## Whether autoplay is enabled, valid once the court is ready.
func is_autoplay_enabled() -> bool:
	return autoplay_controller.is_enabled()


## True once the rally is longer than the personal best it started with.
func has_beaten_personal_best() -> bool:
	return _volley_streak_tracker.has_beaten_best()


## Returns the y of the court floor's top edge, where balls bounce.
func floor_top() -> float:
	var floor_rectangle := floor_shape.shape as RectangleShape2D

	return floor_shape.global_position.y - floor_rectangle.size.y / 2.0


## Returns where balls left out are dropped, in the spawn column just above the floor top.
func ball_drop_point() -> Vector2:
	return Vector2(court_ball_spawn.global_position.x, floor_top() - ball_drop_height)


## Returns where a new game's ball rests on the floor.
func starting_ball_point() -> Vector2:
	return Vector2(starting_ball_spawn.global_position.x, floor_top() - starting_ball_height)


func _start_volley_tracking() -> void:
	_volley_streak_tracker = VolleyStreakTracker.new(SaveManager.records.personal_volley_best)
	_volley_streak_tracker.volley_count_changed.connect(volley_count_changed.emit)


func _spawn_player_paddle() -> void:
	if player_paddle != null:
		return

	player_paddle = player_paddle_scene.instantiate()
	player_paddle.position = player_spawn.position

	add_child(player_paddle)


func _wire_paddle() -> void:
	autoplay_controller.paddle = player_paddle
	soul_mote_field.catcher = player_paddle.soul_catcher
	player_paddle.paddle_hit.connect(_on_paddle_hit)
	player_paddle.takeover_requested.connect(autoplay_controller.toggle)


func _start_autoplay() -> void:
	if UpgradeManager.is_owned(UpgradeManager.AUTOPLAY_KEY):
		autoplay_controller.set_enabled(true)


func _set_up_ball_tracker() -> void:
	BallTracker.set_court(self)
	BallTracker.restore_resting_balls()
	BallTracker.ball_missed.connect(_on_ball_missed)
	BallTracker.last_ball_left_play.connect(_volley_streak_tracker.end_rally)
	BallTracker.ball_tier_advanced.connect(tier_reward_handler.on_tier_advanced)


func _restore_partner() -> void:
	if ProgressionManager.has_active_partner():
		_activate_partner()


func _connect_progression_signals() -> void:
	ProgressionManager.partner_recruited.connect(_on_partner_recruited)
	autoplay_controller.autoplay_toggled.connect(_on_auto_play_changed)


func _on_paddle_hit(_hitting_ball: Ball) -> void:
	_volley_streak_tracker.record_hit()

	if _volley_streak_tracker.count > SaveManager.records.personal_volley_best:
		SaveManager.records.personal_volley_best = _volley_streak_tracker.count

		personal_volley_best_changed.emit(SaveManager.records.personal_volley_best)


func _on_ball_missed(missed_ball: Ball) -> void:
	miss_sound.play_impact(missed_ball.linear_velocity.length())


func _on_auto_play_changed(is_active: bool) -> void:
	auto_play_changed.emit(is_active)


func _on_partner_recruited(_partner_key: StringName) -> void:
	_activate_partner()


func _activate_partner() -> void:
	if partner_paddle != null:
		_deactivate_partner()

	var partner_definition: PartnerDefinition = ProgressionManager.get_partner(
		SaveManager.partners.active_partner
	)

	if partner_definition == null or partner_definition.paddle_scene == null:
		return

	partner_paddle = partner_definition.paddle_scene.instantiate()
	partner_paddle.position = partner_spawn.position

	add_child(partner_paddle)

	partner_paddle.paddle_hit.connect(_on_paddle_hit)

	partner_changed.emit()


func _deactivate_partner() -> void:
	if partner_paddle == null:
		return

	partner_paddle.paddle_hit.disconnect(_on_paddle_hit)

	partner_paddle.queue_free()
	partner_paddle = null

	partner_changed.emit()
