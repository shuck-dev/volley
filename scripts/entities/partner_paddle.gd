## A paddle played by a partner.

class_name PartnerPaddle
extends Paddle

## Drives a partner's paddle.
@export var controller: PartnerAIController


func _ready() -> void:
	controller.paddle = self

	super()


# Partners use unmodified base values. BallManager modifiers belong to the player paddle.
func _bind_stat_updates() -> void:
	pass
