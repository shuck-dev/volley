## Sets the bounds of play and spawns the paddles.

class_name Court
extends Node2D

signal partner_changed

## The highest an arc climbs above the soul bound, in pixels.
@export var arc_height_max: float = 220.0

## Counts the hits of the paddles on the court.
@export var volley: Volley

@export_group("Controllers")
## Plays Sam's paddle while he plays alone.
@export var solo_controller: SoloController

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

## The near end of the floor behind Sam where balls missed between sessions lie.
@export var missed_ball_spawn: Marker2D

## Where the first ball still in play starts when the game opens.
@export var returning_ball_spawn: Marker2D

@export_group("Ball Heights")
## How far above the floor top a dropped ball's centre starts.
@export var ball_drop_height: float = 5.0

## How far above the floor top a resting ball's centre is placed.
@export var resting_ball_height: float = 11.0

@export_group("Scenes")
## The scene spawned as the player's paddle.
@export var player_paddle_scene: PackedScene

## The court's flight limits, built on ready.
var bounds: CourtBounds

var player_paddle: PlayerPaddle
var partner_paddle: PartnerPaddle

# Unread, but it loads the drag scripts at startup or GUT leaks at exit, godot#122022 godot#123883.
@warning_ignore("unused_private_class_variable")
var _load_order_anchor: ItemDragController


func _ready() -> void:
	bounds = CourtBounds.new(
		soul_bound.global_position.y, arc_height_max, floor_top(), wall.face_x()
	)

	_spawn_player_paddle()
	_wire_paddle()
	_set_up_ball_tracker()
	_restore_partner()

	ProgressionManager.partner_recruited.connect(_activate_partner.unbind(1))


## Returns the world y of the court floor's top edge.
func floor_top() -> float:
	var floor_rectangle := floor_shape.shape as RectangleShape2D

	return floor_shape.global_position.y - floor_rectangle.size.y / 2.0


## Returns where balls left out are dropped, in the spawn column just above the floor top.
func ball_drop_point() -> Vector2:
	return Vector2(court_ball_spawn.global_position.x, floor_top() - ball_drop_height)


## Returns where a new game's ball rests on the floor.
func starting_ball_point() -> Vector2:
	return Vector2(starting_ball_spawn.global_position.x, floor_top() - resting_ball_height)


## Returns the near end of where balls missed between sessions lie, just above the floor top.
func missed_ball_point() -> Vector2:
	return Vector2(missed_ball_spawn.global_position.x, floor_top() - resting_ball_height)


func _spawn_player_paddle() -> void:
	if player_paddle != null:
		return

	player_paddle = player_paddle_scene.instantiate()
	player_paddle.position = player_spawn.position

	add_child(player_paddle)


func _wire_paddle() -> void:
	soul_mote_field.catcher = player_paddle.soul_catcher
	player_paddle.paddle_hit.connect(volley.record_hit.unbind(1))
	solo_controller.setup(player_paddle)
	player_paddle.halo.setup(solo_controller)


func _set_up_ball_tracker() -> void:
	BallTracker.set_court(self)

	# The rest of the scene loads first, so the balls land among it.
	SavedBallLoader.load_balls.call_deferred(self)


func _restore_partner() -> void:
	if ProgressionManager.has_active_partner():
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

	partner_paddle.paddle_hit.connect(volley.record_hit.unbind(1))

	partner_changed.emit()


func _deactivate_partner() -> void:
	if partner_paddle == null:
		return

	partner_paddle.queue_free()
	partner_paddle = null

	partner_changed.emit()
