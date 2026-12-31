## Sounds the court surface a ball bounces on.

class_name BallBounce
extends Node

## The ball whose bounces sound.
@export var ball: RigidBody2D

# Velocity going into each step, since a ball that does not bounce has stopped by the contact.
var _velocity_before_step := Vector2.ZERO


func _physics_process(_delta: float) -> void:
	_velocity_before_step = ball.linear_velocity


func _on_ball_body_entered(body: Node) -> void:
	var surface := body as CourtSurface

	if surface == null:
		return

	surface.play_bounce(_velocity_before_step)
