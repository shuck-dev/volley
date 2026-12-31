## A paddle played by a partner.

class_name PartnerPaddle
extends Paddle

## Drives a partner's paddle.
@export var controller: PartnerAIController


func _ready() -> void:
	controller.paddle = self

	super()


## Halfway between the standing and crouched racket, so each stance takes the balls nearest it.
func low_stance_offset_y() -> float:
	return (racket_hitbox.mid_anchor.position.y + racket_hitbox.low_anchor.position.y) * 0.5


## The racket's centre, as the paddle's centre is too high to angle a grounded bounce from.
func get_bounce_centre() -> Vector2:
	return racket_hitbox.global_position


# Partners use unmodified base values. BallManager modifiers belong to the player paddle.
func _bind_stat_updates() -> void:
	pass
