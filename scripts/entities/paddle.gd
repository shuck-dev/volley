class_name Paddle
extends CharacterBody2D

## Emits the ball that triggered the hit.
signal paddle_hit(ball: Ball)

## Top of the paddle's vertical travel.
@export var top_y: float = -540.0

## Played on a successful hit.
@export var hit_sound: AudioStreamPlayer

@export var sprite: AnimatedSprite2D
@export var tracker: HitTracker

## Hitbox to trigger ball bounce.
@export var racket_hitbox: RacketHitbox

## Detects the court floor, falling back to CharacterBody2D.is_on_floor() when null.
@export var ground_ray: RayCast2D

## Absent on partner paddles, which have no early-swing zone.
@export_group("Optional")

## Semicircular trigger around the racket hitbox that starts the swing early.
@export var swing_zone: Area2D

## Suppresses input for auto-play.
var input_blocked: bool = false

## Whether autoplay wants the paddle to use the low stance
var wants_low_stance: bool = false

var _last_hit_ball_id := 0
var _lane_x: float = 0.0
var _paddle_speed: float = 0.0

var _animation_controller: PaddleAnimationController
var _balls_in_swing_zone: Array[Ball] = []


func _ready() -> void:
	_lane_x = position.x
	_paddle_speed = _resolved_paddle_speed()
	_bind_stat_updates()

	racket_hitbox.body_entered.connect(_on_racket_body_entered)
	racket_hitbox.body_exited.connect(_on_racket_body_exited)

	if swing_zone != null:
		swing_zone.body_entered.connect(_on_swing_zone_entered)
		swing_zone.body_exited.connect(_on_swing_zone_exited)

	_animation_controller = (load("res://scripts/core/paddle_animation_controller.gd").new(
		global_position.y, sprite.sprite_frames
	))
	_animation_controller.state_changed.connect(_on_animation_state_changed)
	sprite.animation_finished.connect(_on_swing_finished)

	# Resolve and play the real state on the first frame.
	# The sprite then matches grounded/flying from load rather than sitting on a default or the scene's authored animation.
	_update_animation_state()

	paddle_hit.connect(_on_paddle_hit_for_swing)


func _physics_process(delta: float) -> void:
	_physics_move(delta)
	tick_animation_state()
	_try_anticipated_swing()


func _physics_move(_delta: float) -> void:
	pass


# --- movement and bounds ---


## Height offset from the paddle at or below which a ball needs the low stance, INF for never.
func low_stance_offset_y() -> float:
	return INF


func drive(velocity_y: float) -> void:
	if velocity_y > 0.0 and is_grounded():
		velocity = Vector2.ZERO

		return

	velocity = Vector2(0.0, velocity_y)
	move_and_slide()
	position.x = _lane_x
	clamp_to_arena()


func clamp_to_arena() -> void:
	position.y = maxf(position.y, get_top_bound_y())


func get_top_bound_y() -> float:
	return top_y + get_half_height()


func is_grounded() -> bool:
	return ground_ray.is_colliding()


func get_speed() -> float:
	return _paddle_speed


func _resolved_paddle_speed() -> float:
	return GameRules.paddle.paddle_speed


func _bind_stat_updates() -> void:
	BallManager.item_level_changed.connect(_refresh_from_stats.unbind(1))
	BallManager.item_placement_changed.connect(_refresh_from_stats.unbind(2))


func _refresh_from_stats() -> void:
	_paddle_speed = _resolved_paddle_speed()


# --- shape and hitbox ---


## Hits the ball.
func hit(ball: Ball) -> void:
	if ball.freeze:
		return

	if tracker.try_hit():
		hit_sound.play()

		paddle_hit.emit(ball)

		ball.hit()

	_hit_ball(ball)


func _on_racket_body_entered(body: Node) -> void:
	if body is Ball:
		var ball := body as Ball

		if _lane_x * ball.linear_velocity.x <= 0:
			return

		# A ball still inside the racket from its last hit is not a new contact.
		if ball.get_instance_id() == _last_hit_ball_id:
			return

		_last_hit_ball_id = ball.get_instance_id()
		hit(ball)


func _on_racket_body_exited(body: Node) -> void:
	if body.get_instance_id() == _last_hit_ball_id:
		_last_hit_ball_id = 0


func _hit_ball(ball: Ball) -> void:
	ball.refresh_scaled_speed()

	var direction: Variant = (
		PaddleBounceMath
		. bounce_direction(
			ball.linear_velocity,
			ball.global_position,
			global_position,
			get_half_height(),
			get_return_angle_max_degrees(),
			get_return_angle_floor_degrees(),
		)
	)

	if direction == null:
		return

	ball.linear_velocity = (direction as Vector2) * ball.scaled_speed


## The normalised denominator for contact-offset return angle.
func get_half_height() -> float:
	return racket_hitbox.get_half_height()


func get_return_angle_max_degrees() -> float:
	return GameRules.paddle.paddle_return_angle_max_degrees


## The smallest angle off horizontal a return can take, so centre hits never come back dead flat.
func get_return_angle_floor_degrees() -> float:
	return GameRules.paddle.paddle_bounce_min_angle_degrees


# --- animation ---


func tick_animation_state() -> void:
	_update_animation_state()


func get_movement_state() -> StringName:
	return _animation_controller.get_state()


func _update_animation_state() -> void:
	_animation_controller.tick(global_position.y, is_grounded(), _is_crouching())


func _is_crouching() -> bool:
	return false


## Plays the new animation state.
func _on_animation_state_changed(state: StringName) -> void:
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(state):
		return

	var stance_change: bool = (
		PaddleAnimationController.is_grounded_swing(sprite.animation)
		and PaddleAnimationController.is_grounded_swing(state)
	)
	var carried_frame: int = sprite.frame
	var carried_progress: float = sprite.frame_progress

	sprite.play(state)

	# A crouch or stand mid-swing carries the swing on. A plain play() would restart the wind-up.
	if stance_change:
		sprite.set_frame_and_progress(carried_frame, carried_progress)


func _on_swing_zone_entered(body: Node) -> void:
	if body is Ball and not _balls_in_swing_zone.has(body):
		_balls_in_swing_zone.append(body as Ball)


func _on_swing_zone_exited(body: Node) -> void:
	if body is Ball:
		_balls_in_swing_zone.erase(body as Ball)


## Starts the swing once an incoming ball is one wind-up away, so its contact frame lands on the ball.
func _try_anticipated_swing() -> void:
	for ball in _balls_in_swing_zone:
		if not is_instance_valid(ball) or _lane_x * ball.linear_velocity.x <= 0:
			continue

		var offset: float = (
			_animation_controller
			. swing_start_offset(
				ball.global_position,
				ball.linear_velocity,
				racket_hitbox.global_position,
				is_grounded(),
				_is_crouching(),
			)
		)

		if offset < 0.0:
			continue

		_animation_controller.start_swing(is_grounded(), _is_crouching())
		_open_swing_at(offset * sprite.sprite_frames.get_animation_speed(sprite.animation))

		return


## Starts a fast-react swing on contact, opening on the contact frame, unless anticipation already swung.
func _on_paddle_hit_for_swing(_ball: Ball) -> void:
	if _animation_controller.is_swing_pending():
		return

	_animation_controller.start_swing(is_grounded(), _is_crouching())
	_open_swing_at(_animation_controller.contact_frame_for(_animation_controller.get_state()))


## Moves the just-started swing `frames_in` frames along, so it plays on from there at normal speed.
func _open_swing_at(frames_in: float) -> void:
	# Without art for this swing, play() never ran and the sprite is on another animation.
	if sprite.animation != _animation_controller.get_state():
		return

	var frame: int = floori(frames_in)

	sprite.set_frame_and_progress(frame, frames_in - frame)


## Clears the swing pending state when the animation finishes.
func _on_swing_finished() -> void:
	_animation_controller.finish_swing(is_grounded(), _is_crouching())
