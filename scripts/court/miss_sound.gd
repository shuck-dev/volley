## Plays as a ball passes Sam into the miss zone, louder the faster it was going.

extends ImpactSound


func _ready() -> void:
	BallTracker.ball_missed.connect(_on_ball_missed)


func _on_ball_missed(ball: Ball) -> void:
	play_impact(ball.linear_velocity.length())
