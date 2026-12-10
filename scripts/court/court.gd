## Owns the court scene: spawns the paddles, tracks the volley and wires the ball tracker.

class_name Court
extends Node2D

signal volley_count_changed(count: int)
signal personal_volley_best_changed(best: int)
signal auto_play_changed(is_active: bool)
signal partner_changed

## Behind the paddles, which draw at zero, and in front of the shipment mat and the wall.
const CATALOGUE_ITEM_Z_INDEX: int = -1

## Apex ceiling in pixels above the soul bound, passed to every ball this court spawns.
@export var arc_height_max: float = 220.0

@export_group("Controllers")
@export var autoplay_controller: AutoplayController
@export var tier_reward_handler: TierRewardHandler
@export var soul_burst_handler: SoulBurstHandler

## Lifts balls out of the catalogue items placed in the court.
@export var drag_controller: ItemDragController

@export_group("Bounds")
@export var soul_bound: Marker2D

@export_group("Spawns")
@export var player_spawn: Marker2D
@export var partner_spawn: Marker2D
@export var court_ball_spawn: Marker2D

## Where the catalogue's first item stands, each later one in its own place to the right.
@export var catalogue_item_spawn: Marker2D

## The gap between catalogue items standing in the court.
@export var catalogue_item_spacing: float = 140.0

@export_group("Scenes")
@export var player_paddle_scene: PackedScene

var player_paddle: PlayerPaddle
var partner_paddle: PartnerPaddle

var _volley_streak_tracker: VolleyStreakTracker

# Unused: loads the drag scripts at startup, or GUT leaks at exit, godot#122022 godot#123883.
@warning_ignore("unused_private_class_variable")
var _load_order_anchor: ItemDragController


func _ready() -> void:
	assert(drag_controller != null, "%s needs a drag controller for the items it places" % name)

	_start_volley_tracking()
	_spawn_player_paddle()
	_wire_paddle()
	_set_up_ball_tracker()
	_restore_partner()
	_restore_catalogue_items()
	_connect_progression_signals()

	personal_volley_best_changed.emit(SaveManager.records.personal_volley_best)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_autoplay"):
		autoplay_controller.toggle()


func _start_volley_tracking() -> void:
	_volley_streak_tracker = VolleyStreakTracker.new()
	_volley_streak_tracker.volley_count_changed.connect(volley_count_changed.emit)


func _spawn_player_paddle() -> void:
	if player_paddle != null:
		return

	player_paddle = player_paddle_scene.instantiate()
	player_paddle.position = player_spawn.position

	add_child(player_paddle)


func _wire_paddle() -> void:
	autoplay_controller.paddle = player_paddle
	soul_burst_handler.player_catcher = player_paddle.soul_catcher
	player_paddle.paddle_hit.connect(_on_paddle_hit)


func _set_up_ball_tracker() -> void:
	BallTracker.set_court(self)
	BallTracker.ball_missed.connect(_on_ball_missed)
	BallTracker.ball_tier_advanced.connect(tier_reward_handler.on_tier_advanced)


func _restore_partner() -> void:
	if ProgressionManager.is_partner_unlocked(SaveManager.partners.active_partner):
		_activate_partner()


func _restore_catalogue_items() -> void:
	for definition: CatalogueItemDefinition in CatalogueManager.bought_definitions():
		_place_catalogue_item(definition)


func _place_catalogue_item(definition: CatalogueItemDefinition) -> void:
	var catalogue_index: int = CatalogueManager.definitions.find(definition)
	var item: Node2D = definition.scene.instantiate()
	item.position = (
		catalogue_item_spawn.position + Vector2(catalogue_index * catalogue_item_spacing, 0.0)
	)
	item.z_index = CATALOGUE_ITEM_Z_INDEX

	add_child(item)

	var feeder := item as Feeder

	if feeder != null:
		feeder.setup(drag_controller, global_position)


func _connect_progression_signals() -> void:
	ProgressionManager.partner_recruited.connect(_on_partner_recruited)
	CatalogueManager.item_bought.connect(_place_catalogue_item)
	autoplay_controller.autoplay_toggled.connect(_on_auto_play_changed)


func _on_paddle_hit(_hitting_ball: Ball) -> void:
	_volley_streak_tracker.record_hit()

	if _volley_streak_tracker.count > SaveManager.records.personal_volley_best:
		SaveManager.records.personal_volley_best = _volley_streak_tracker.count

		personal_volley_best_changed.emit(SaveManager.records.personal_volley_best)


func _on_ball_missed(_missed_ball: Ball) -> void:
	_volley_streak_tracker.record_miss(BallTracker.has_ball_in_play())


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
