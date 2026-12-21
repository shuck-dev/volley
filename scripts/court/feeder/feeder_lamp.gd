## An indicator lamp painted on a machine, lit while the machine holds back its output.

class_name FeederLamp
extends Node2D

## The machine whose held serve the lamp shows.
@export var feeder: Feeder

@export_group("Lamp")
## The lamp's radius, in pixels.
@export var radius: float = 2.2

## The glass colour while the feeder holds its serve.
@export var lit_colour: Color = Color(1.0, 0.74, 0.2)

## The glass colour while the feeder serves freely.
@export var dark_colour: Color = Color(0.24, 0.17, 0.1)

## The colour of the ring around the glass.
@export var rim_colour: Color = Color(0.1, 0.12, 0.16)

## Whether the glass shows lit as of the last frame.
var is_lit: bool = false


func _process(_delta: float) -> void:
	var is_holding: bool = feeder.is_holding_serve()

	if is_holding == is_lit:
		return

	is_lit = is_holding

	queue_redraw()


func _draw() -> void:
	var glass: Color = lit_colour if is_lit else dark_colour

	draw_circle(Vector2.ZERO, radius + 0.8, rim_colour)
	draw_circle(Vector2.ZERO, radius, glass)

	if is_lit:
		draw_circle(Vector2(-radius * 0.3, -radius * 0.3), radius * 0.35, lit_colour.lightened(0.6))
