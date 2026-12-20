class_name Ball  # gdlint: disable=max-file-lines
extends RigidBody2D

signal missed(ball: Ball)

## Emitted when the speed or its tier band moves, carrying the band's floor and ceiling.
signal speed_changed(speed: float, tier_floor: float, tier_ceiling: float)

## Emitted when the rally crosses a tier ceiling and steps up to the next tier.
signal tier_advanced(ball: Ball, new_tier: int)

signal grabbed(ball: Ball)
signal play_state_changed(state: PlayState)

enum PlayState {
	STORED,
	PLAY_NORMAL,
	PLAY_ARC,
	OUT_REST,
	OUT_HELD,
}

const STORED_CONFIG: BallStateConfig = preload("res://resources/ball/states/stored.tres")
const PLAY_ACTIVE_CONFIG: BallStateConfig = preload("res://resources/ball/states/play_active.tres")
const OUT_REST_CONFIG: BallStateConfig = preload("res://resources/ball/states/out_rest.tres")
const OUT_FREE_HIT_CONFIG: BallStateConfig = preload("res://resources/ball/states/free_hit.tres")

## Heading a ball serves itself along, down and to the right.
const SERVE_HEADING := Vector2(1.0, 0.5)

## Item key this ball represents, read on adoption to find its BallDefinition.
@export var ball_key: String = ""

## The sprite that draws this ball's item art.
@export var sprite: Sprite2D

## Routes pointer presses on the ball to its grab hit-box.
@export var grab_area: GrabArea

## The circle the ball collides with.
@export var body_shape: CollisionShape2D

## The court bounds the ball flies by, shared from BallTracker at attach time.
var court_bounds := CourtBounds.new()

## Speed and its climb up the tier ladder, built on ready from the ball's stats and tiers.
var pace: BallPace

## A temporary ball is untracked by BallManager and the save file.
var is_temporary := false

## The ball's throw from the hand and its ease into the rally.
var throw: BallThrow = BallThrow.new(self)

## Accumulated soul multiplier for this ball, raised by each consolidation and reset on miss.
var soul_multiplier: float = 1.0

## Soul counter for this ball, released on consolidation, reset on miss.
var accumulated_soul: float = 0.0

var play_state: PlayState = PlayState.PLAY_NORMAL

## Stats snapshot from the BallDefinition the tracker spawned this ball from, unset if keyless.
var stats: BaseBallStats

## Speed-tier ladder defining the ball's speed progression.
var speed_tiers: SpeedTierTable

var _suppress_miss_detection: bool = false

var _miss_ease: Tween

# Velocity going into each step, since a ball that does not bounce has stopped by the contact.
var _velocity_before_step := Vector2.ZERO


func _ready() -> void:
	pace = BallPace.new(get_stats(), get_speed_tiers())
	refresh_scaled_speed()

	_configure_physics_body()
	_connect_ball_signals()
	_wire_grab_area()

	# A caller that stored the ball before it entered the tree keeps that state.
	# Only a ball that is still at its default serves itself on ready.
	if play_state != PlayState.STORED:
		_serve()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PHYSICS_PROCESS:
		_velocity_before_step = linear_velocity


func _physics_process(delta: float) -> void:
	if linear_velocity == Vector2.ZERO:
		return

	_update_play_state()

	if pace.has_unreported_change():
		_emit_speed_changed()

	if play_state == PlayState.PLAY_ARC:
		# Solved every frame, so entry overshoot, speed changes and self-steering balls stay capped.
		linear_velocity = (
			ArcMath
			. arc_step(
				linear_velocity,
				pace.scaled_speed,
				court_bounds.arc_height_max,
				court_bounds.soul_bound_y - global_position.y,
				delta,
			)
		)
	elif play_state == PlayState.PLAY_NORMAL:
		linear_velocity = linear_velocity.normalized() * pace.scaled_speed


## Whether the ball is in a rally, flying flat or arcing.
func is_in_play() -> bool:
	return play_state == PlayState.PLAY_NORMAL or play_state == PlayState.PLAY_ARC


## Adds this hit's capped soul, then raises the ball's speed.
func hit() -> void:
	var cap_bonus := UpgradeManager.get_bonus(UpgradeManager.MULTIPLIER_CAP_KEY)
	accumulated_soul += minf(soul_multiplier, get_stats().soul_per_hit_cap + cap_bonus)
	increase_speed()


## Sends a ball out of play at [param launch_velocity], under gravity with the free-hit material.
func take_free_hit(launch_velocity: Vector2) -> void:
	OUT_FREE_HIT_CONFIG.apply(self)
	sleeping = false
	linear_velocity = launch_velocity


## Counts this ball entering the zone as a miss, connecting once per zone.
func register_miss_zone(zone: MissZone) -> void:
	if not zone.body_entered.is_connected(_on_miss_zone_body_entered):
		zone.body_entered.connect(_on_miss_zone_body_entered)


## Resets this ball's soul multiplier to the base value.
func reset_soul_multiplier() -> void:
	soul_multiplier = 1.0


## Adds amount to this ball's soul multiplier.
func increment_soul_multiplier(amount: float) -> void:
	soul_multiplier += amount


## Resets accumulated soul count to zero.
func reset_accumulated_soul() -> void:
	accumulated_soul = 0.0


## Switches the play state and announces it, doing nothing when it is already that state.
func set_play_state(new_state: PlayState) -> void:
	if play_state == new_state:
		return

	play_state = new_state
	_apply_grab_area_pickable()

	play_state_changed.emit(new_state)


## Freezes the ball in storage, leaving its position to the caller.
func enter_stored() -> void:
	_suppress_miss_detection = false
	STORED_CONFIG.apply(self)
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	set_play_state(PlayState.STORED)


## Releases the ball into play, arcing when it starts above the soul bound.
func enter_play() -> void:
	_suppress_miss_detection = false
	PLAY_ACTIVE_CONFIG.apply(self)

	if global_position.y < court_bounds.soul_bound_y:
		_enter_arc()
	else:
		_enter_normal()


## Rests the ball out of play with its speed climb reset.
func enter_out_rest() -> void:
	_suppress_miss_detection = false
	OUT_REST_CONFIG.apply(self)

	pace.reset()
	refresh_scaled_speed()
	_emit_speed_changed()
	set_play_state(PlayState.OUT_REST)


## Freezes the ball as held, ignoring misses and leaving its position to whoever carries it.
func enter_out_held() -> void:
	_suppress_miss_detection = true
	STORED_CONFIG.apply(self)
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	set_play_state(PlayState.OUT_HELD)


## Takes the ball's art out of sight and stops the pointer reaching it.
func hide_art() -> void:
	if sprite == null:
		return

	sprite.hide()
	_apply_grab_area_pickable()


## Steps the pace up and rescales the velocity to it, announcing a tier when one is reached.
func increase_speed() -> void:
	var stepped_up: bool = pace.climb()

	refresh_scaled_speed()
	linear_velocity = linear_velocity.normalized() * pace.scaled_speed

	_emit_speed_changed()

	if stepped_up:
		tier_advanced.emit(self, pace.current_tier)


## Sets the scaled speed from the base speed, overridden by a ball with its own speed rule.
func refresh_scaled_speed() -> void:
	pace.scaled_speed = pace.speed


## Returns the ball's own stats, falling back to the game rules' defaults.
func get_stats() -> BaseBallStats:
	return stats if stats != null else GameRules.base


## Returns the ball's own speed tiers, falling back to the game rules' defaults.
func get_speed_tiers() -> SpeedTierTable:
	return speed_tiers if speed_tiers != null else GameRules.speed_tiers


## Returns the radius, in pixels, of the circle the ball collides with.
func get_radius() -> float:
	return (body_shape.shape as CircleShape2D).radius


func _update_play_state() -> void:
	if play_state != PlayState.PLAY_NORMAL and play_state != PlayState.PLAY_ARC:
		return

	var above_bound: bool = global_position.y < court_bounds.soul_bound_y

	if above_bound and play_state == PlayState.PLAY_NORMAL:
		_enter_arc()
	elif not above_bound and play_state == PlayState.PLAY_ARC:
		_enter_normal()


func _enter_arc() -> void:
	# The court's arc rule bends the ball, so engine gravity stays off above the bound.
	gravity_scale = 0.0
	set_play_state(PlayState.PLAY_ARC)


func _enter_normal() -> void:
	set_play_state(PlayState.PLAY_NORMAL)


func _emit_speed_changed() -> void:
	pace.mark_reported()

	speed_changed.emit(pace.speed, pace.tier_floor, pace.tier_ceiling)


func _on_miss_zone_body_entered(body: Node) -> void:
	if _suppress_miss_detection or throw.is_in_flight():
		return

	if body == self:
		missed.emit(self)


func _on_surface_reached(body: Node) -> void:
	var surface := body as CourtSurface

	if surface == null:
		return

	surface.play_bounce(_velocity_before_step)


func _on_missed(_ball: Ball) -> void:
	reset_soul_multiplier()
	reset_accumulated_soul()
	enter_out_rest()
	_ease_out_of_miss()


# Levitation lets go on a miss, so the ball sheds its rally speed over a moment, not in one frame.
func _ease_out_of_miss() -> void:
	var from_speed: float = linear_velocity.length()
	var to_speed: float = get_stats().missed_ball_speed_cap

	_end_miss_ease()

	if from_speed <= to_speed:
		return

	_miss_ease = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_miss_ease.tween_method(_limit_miss_speed, from_speed, to_speed, get_stats().miss_ease_seconds)
	_miss_ease.finished.connect(_end_miss_ease)


func _limit_miss_speed(speed_limit: float) -> void:
	# A grab or a return to play takes the ball out of the miss, which ends the ease.
	if play_state != PlayState.OUT_REST:
		_end_miss_ease()

		return

	linear_velocity = linear_velocity.limit_length(speed_limit)


func _end_miss_ease() -> void:
	if _miss_ease != null:
		_miss_ease.kill()
		_miss_ease = null


# The grab area takes clicks even while frozen, so a ball out of play or sight turns it off.
func _apply_grab_area_pickable() -> void:
	if grab_area == null:
		return

	var in_sight: bool = sprite == null or sprite.visible

	var grabbable: bool = (
		play_state == PlayState.PLAY_NORMAL
		or play_state == PlayState.PLAY_ARC
		or play_state == PlayState.OUT_REST
	)

	grab_area.input_pickable = in_sight and grabbable


func _wire_grab_area() -> void:
	if grab_area == null:
		return

	grab_area.inflate_to(_baseline_collision_radius())

	if not grab_area.grabbed.is_connected(_on_grab_area_grabbed):
		grab_area.grabbed.connect(_on_grab_area_grabbed)


# Reads the visible sprite so the grab area tracks what the player sees, not the physics shape.
func _baseline_collision_radius() -> float:
	if sprite == null or sprite.texture == null:
		return 0.0

	var texture_size: Vector2 = sprite.texture.get_size()
	var max_axis: float = maxf(texture_size.x, texture_size.y)
	var max_scale: float = maxf(absf(sprite.scale.x), absf(sprite.scale.y))

	return (max_axis * 0.5) * maxf(max_scale, 0.001)


func _configure_physics_body() -> void:
	lock_rotation = true
	contact_monitor = true

	# The court floor, the venue ground and other balls can all touch at once.
	max_contacts_reported = 4
	input_pickable = false


func _connect_ball_signals() -> void:
	if not missed.is_connected(_on_missed):
		missed.connect(_on_missed)

	if not body_entered.is_connected(_on_surface_reached):
		body_entered.connect(_on_surface_reached)


func _serve() -> void:
	enter_play()
	linear_velocity = SERVE_HEADING.normalized() * pace.speed


func _on_grab_area_grabbed(_area: GrabArea) -> void:
	if freeze:
		return

	grabbed.emit(self)
