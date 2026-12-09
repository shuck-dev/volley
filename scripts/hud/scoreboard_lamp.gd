@tool

## A round lamp on the scoreboard that glows while lit.

class_name ScoreboardLamp
extends Control

## Whether the lamp is glowing.
@export var is_lit: bool = false:
	set(new_lit):
		is_lit = new_lit
		queue_redraw()

## The lamp's radius.
@export var radius: float = 6.0:
	set(new_radius):
		radius = new_radius
		update_minimum_size()
		queue_redraw()

## The colour of the lit lamp.
@export var lit_colour := Color(1.0, 0.16, 0.1):
	set(new_colour):
		lit_colour = new_colour
		queue_redraw()

## The colour of the dark lamp.
@export var unlit_colour := Color(1.0, 0.16, 0.1, 0.12):
	set(new_colour):
		unlit_colour = new_colour
		queue_redraw()


func _get_minimum_size() -> Vector2:
	return Vector2.ONE * radius * 2.0


func _draw() -> void:
	var centre := size * 0.5

	if is_lit:
		draw_circle(centre, radius * 1.6, Color(lit_colour, 0.2))

	draw_circle(centre, radius, lit_colour if is_lit else unlit_colour)
