## An area where an entering ball can count as missed.

class_name MissZone
extends Area2D


func _ready() -> void:
	BallTracker.register_miss_zone(self)


func _exit_tree() -> void:
	BallTracker.unregister_miss_zone(self)
