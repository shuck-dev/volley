# gdlint: disable=max-file-lines
## A paddle that moves up and down and strikes balls.

class_name Paddle
extends CharacterBody2D

## Emitted with the ball when the paddle lands a rally hit.
signal paddle_hit(ball: Ball)

## Played on a successful hit.
@export var hit_sound: ImpactSound

## Plays the paddle's animations.
@export var sprite: AnimatedSprite2D

## Refuses a repeat hit during a short cooldown.
@export var tracker: HitTracker

## The hitbox a ball must overlap to be struck.
@export var racket_hitbox: RacketHitbox

## Detects the court floor, falling back to [method CharacterBody2D.is_on_floor] when null.
@export var ground_ray: RayCast2D

@export_group("Travel")
## Top of the paddle's vertical travel.
@export var top_y: float = -540.0

## Wiring a scene may leave empty.
@export_group("Optional")

## Semicircular trigger around the racket hitbox that starts the swing early.
@export var swing_zone: Area2D

## True while the paddle ignores player input.
var input_blocked: bool = false

## Whether Sam playing alone wants the paddle to use the low stance.
var wants_low_stance: bool = false

var _last_hit_ball_id := 0
var _lane_x: float = 0.0
var _paddle_speed: float = 0.0

var _animation_controller: PaddleAnimationController
var _balls_in_swing_zone: Array[Ball] = []
var _early_swing_ball_id := 0
var _swung_at_ball_ids: Array[int] = []


func _ready() -> void:
	_lane_x = position.x
	_paddle_speed = _resolved_paddle_speed()
	_bind_stat_updates()

	racket_hitbox.body_entered.connect(_on_racket_body_entered)
	racket_hitbox.body_exited.connect(_on_racket_body_exited)

	if swing_zone != null:
		swing_zone.body_entered.connect(_on_swing_zone_entered)
		swing_zone.body_exited.connect(_on_swing_zone_exited)

	_animation_controller = PaddleAnimationController.new(global_position.y, sprite.sprite_frames)
	_animation_controller.state_changed.connect(_on_animation_state_changed)
	sprite.animation_finished.connect(_on_swing_finished)

	# The sprite shows the real state from load, not the authored animation.
	_resolve_animation_state()

	paddle_hit.connect(_on_paddle_hit_for_swing)


func _physics_process(delta: float) -> void:
	_physics_move(delta)
	_resolve_animation_state()
	_try_anticipated_swing()


## Height offset from the paddle at or below which a ball needs the low stance.
func low_stance_offset_y() -> float:
	return racket_hitbox.mid_anchor.position.y


## Moves the paddle at [param velocity_y] pixels per second, never down through the ground.
func drive(velocity_y: float) -> void:
	if velocity_y > 0.0 and is_grounded():
		velocity = Vector2.ZERO

		return

	velocity = Vector2(0.0, velocity_y)
	move_and_slide()
	position.x = _lane_x
	clamp_to_arena()


## Keeps the paddle's top edge from rising above the arena.
func clamp_to_arena() -> void:
	position.y = maxf(position.y, get_top_bound_y())


## The smallest y the paddle's centre may take.
func get_top_bound_y() -> float:
	return top_y + get_half_height()


## True while the ground ray touches something.
func is_grounded() -> bool:
	return ground_ray.is_colliding()


## True while the crouched swing is playing.
func is_swinging_low() -> bool:
	return sprite.animation == &"swing_grounded_low" and sprite.is_playing()


## Returns how fast the paddle moves in pixels per second, as last read from the stats.
func get_speed() -> float:
	return _paddle_speed


## The lowest y the paddle's centre can reach before the court floor stops it.
func get_bottom_bound_y() -> float:
	return BallTracker.get_floor_top() - ground_ray.position.y - ground_ray.target_position.y


## Lowest and highest y offsets from the paddle centre its racket can strike at while airborne.
func get_racket_offset_bounds_y() -> Vector2:
	return racket_hitbox.get_airborne_offset_bounds_y()


## Lowest and highest y offsets from the paddle centre its racket can strike at while grounded.
func get_grounded_racket_offset_bounds_y() -> Vector2:
	return racket_hitbox.get_grounded_offset_bounds_y()


## Launches a ball out of play, or bounces one in the rally.
func hit(ball: Ball) -> void:
	if ball.freeze:
		return

	if not ball.is_in_play():
		_hit_free_ball(ball)

		return

	if tracker.try_hit():
		hit_sound.play_impact(ball.linear_velocity.length())

		paddle_hit.emit(ball)

		ball.hit()

	_hit_ball(ball)


## The normalised denominator for contact-offset return angle.
func get_half_height() -> float:
	return racket_hitbox.get_half_height()


## The steepest angle off horizontal a return can take, in degrees.
func get_return_angle_max_degrees() -> float:
	return GameRules.PADDLE.paddle_return_angle_max_degrees


## The smallest angle off horizontal a return can take, which centre hits come back at.
func get_return_angle_floor_degrees() -> float:
	return GameRules.PADDLE.paddle_bounce_min_angle_degrees


## The point a bounce is angled from, by how far above or below it the ball lands.
func get_bounce_centre() -> Vector2:
	return global_position


## Returns the animation state the paddle last resolved.
func get_movement_state() -> StringName:
	return _animation_controller.get_state()


func _physics_move(_delta: float) -> void:
	pass


func _resolved_paddle_speed() -> float:
	return GameRules.PADDLE.paddle_speed


func _bind_stat_updates() -> void:
	BallManager.item_level_changed.connect(_refresh_from_stats.unbind(1))
	BallManager.item_placement_changed.connect(_refresh_from_stats.unbind(2))


func _refresh_from_stats() -> void:
	_paddle_speed = _resolved_paddle_speed()


func _on_racket_body_entered(body: Node) -> void:
	var ball := body as Ball

	if ball == null:
		return

	# A free ball can be struck lying still or rolling away, so only a rally ball must be incoming.
	if ball.is_in_play() and _lane_x * ball.linear_velocity.x <= 0:
		return

	# A ball still inside the racket from its last hit is not a new contact.
	if ball.get_instance_id() == _last_hit_ball_id:
		return

	_last_hit_ball_id = ball.get_instance_id()
	hit(ball)


func _on_racket_body_exited(body: Node) -> void:
	if body.get_instance_id() == _last_hit_ball_id:
		_last_hit_ball_id = 0


# A free ball takes a full hit but stays out of play, so the hit counts toward no volley.
func _hit_free_ball(ball: Ball) -> void:
	var direction := _free_hit_direction(ball)

	var launch_velocity: Vector2 = (
		PaddleBounceMath
		. free_launch_velocity(
			ball.linear_velocity,
			direction,
			GameRules.PADDLE.free_hit_swing_speed,
			ball.get_stats().free_ball_speed_max,
		)
	)

	if tracker.try_hit():
		# The swing sets how hard a free hit sounds, since the ball may be lying still.
		hit_sound.play_impact(launch_velocity.length())
		_start_hit_swing()

	ball.take_free_hit(launch_velocity)


func _free_hit_direction(ball: Ball) -> Vector2:
	return (
		PaddleBounceMath
		. return_direction(
			PaddleBounceMath.court_facing_sign(_lane_x),
			signf(ball.linear_velocity.y),
			ball.global_position,
			get_bounce_centre(),
			get_half_height(),
			get_return_angle_max_degrees(),
			get_return_angle_floor_degrees(),
		)
	)


func _hit_ball(ball: Ball) -> void:
	ball.refresh_scaled_speed()

	var bounce: Variant = (
		PaddleBounceMath
		. bounce_direction(
			ball.linear_velocity,
			ball.global_position,
			get_bounce_centre(),
			get_half_height(),
			get_return_angle_max_degrees(),
			get_return_angle_floor_degrees(),
		)
	)

	if bounce == null:
		return

	var direction: Vector2 = bounce

	ball.linear_velocity = direction * ball.pace.scaled_speed


func _resolve_animation_state() -> void:
	_animation_controller.tick(global_position.y, is_grounded(), _is_crouching())


func _is_crouching() -> bool:
	return is_grounded() and wants_low_stance


func _on_animation_state_changed(state: StringName) -> void:
	racket_hitbox.hold_for(state)

	if not _animation_controller.is_swing_pending():
		sprite.speed_scale = 1.0
		_early_swing_ball_id = 0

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
	var ball := body as Ball

	if ball == null:
		return

	if not _balls_in_swing_zone.has(ball):
		_balls_in_swing_zone.append(ball)


func _on_swing_zone_exited(body: Node) -> void:
	var ball := body as Ball

	if ball == null:
		return

	var ball_id := ball.get_instance_id()

	_balls_in_swing_zone.erase(ball)
	_swung_at_ball_ids.erase(ball_id)

	if ball_id == _early_swing_ball_id:
		_early_swing_ball_id = 0


func _try_anticipated_swing() -> void:
	for ball in _balls_in_swing_zone:
		# Only a rally ball draws an early swing. A free ball is struck on contact.
		if not is_instance_valid(ball) or not ball.is_in_play():
			continue

		if _lane_x * ball.linear_velocity.x <= 0:
			continue

		# A slow ball lingers in the zone after its swing, so it would draw another each frame.
		if _swung_at_ball_ids.has(ball.get_instance_id()):
			continue

		var speed_scale: float = (
			_animation_controller
			. anticipated_swing_speed_scale(
				ball.global_position,
				ball.linear_velocity,
				racket_hitbox.global_position,
				is_grounded(),
				_is_crouching(),
			)
		)

		if speed_scale < 0.0:
			continue

		sprite.speed_scale = speed_scale
		_early_swing_ball_id = ball.get_instance_id()
		_animation_controller.start_swing(is_grounded(), _is_crouching())

		return


func _on_paddle_hit_for_swing(ball: Ball) -> void:
	var ball_id := ball.get_instance_id()

	if ball_id == _early_swing_ball_id:
		_early_swing_ball_id = 0

	# An early swing that finished before a slow ball arrived already played this hit.
	if _swung_at_ball_ids.has(ball_id):
		_swung_at_ball_ids.erase(ball_id)

		return

	_start_hit_swing()


func _start_hit_swing() -> void:
	if _animation_controller.is_swing_pending():
		return

	_animation_controller.start_swing(is_grounded(), _is_crouching())

	var swing_state: StringName = _animation_controller.get_state()

	# Without art for this swing, play() never ran and the sprite is on another animation.
	if sprite.animation != swing_state:
		return

	sprite.set_frame_and_progress(_animation_controller.contact_frame_for(swing_state), 0.0)


func _on_swing_finished() -> void:
	# Only a swing played out counts, so one cut short by a landing leaves the contact its swing.
	if _early_swing_ball_id != 0:
		_swung_at_ball_ids.append(_early_swing_ball_id)

	_animation_controller.finish_swing(is_grounded(), _is_crouching())
