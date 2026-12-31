## Sounds the court surface a ball bounces on.

class_name BallBounceSound
extends Node

## The ball whose bounces sound.
@export var ball: RigidBody2D

# Velocity going into each step, since the contact has changed it by the time it is reported.
var _velocity_before_step := Vector2.ZERO


func _physics_process(_delta: float) -> void:
	_velocity_before_step = ball.linear_velocity


func _on_ball_body_entered(body: Node) -> void:
	var surface := body as CourtSurface

	if surface == null:
		return

	surface.play_bounce(_velocity_before_step)
