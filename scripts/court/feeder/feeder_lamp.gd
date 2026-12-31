## The lit state of the light painted on the feeder's front, shown while the feeder holds its serve.

class_name FeederLamp
extends Node2D

## The feeder whose held serve the light shows.
@export var feeder: Feeder

@export_group("Light")
## The painted light's radius, in pixels.
@export var radius: float = 3.5

## The radius of the glow around the lit light, in pixels.
@export var glow_radius: float = 6.5

## The colour of the lit glass.
@export var lit_colour: Color = Color(1.0, 0.72, 0.12)

## The colour in the bright middle of the lit glass.
@export var core_colour: Color = Color(1.0, 0.97, 0.75)

## The colour of the glow around the lit light.
@export var glow_colour: Color = Color(1.0, 0.7, 0.15, 0.4)


func _ready() -> void:
	hide()

	feeder.holding_serve_changed.connect(set_visible)


func _draw() -> void:
	draw_circle(Vector2.ZERO, glow_radius, glow_colour)
	draw_circle(Vector2.ZERO, radius, lit_colour)
	draw_circle(Vector2.ZERO, radius * 0.5, core_colour)
