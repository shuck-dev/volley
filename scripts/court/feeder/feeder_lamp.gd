## An indicator lamp painted on the feeder, lit while the feeder holds its serve.

class_name FeederLamp
extends Node2D

const _HIGHLIGHT_OFFSET_SHARE: float = 0.3
const _HIGHLIGHT_RADIUS_SHARE: float = 0.35
const _HIGHLIGHT_LIGHTENING: float = 0.6

## The feeder whose held serve the lamp shows.
@export var feeder: Feeder

@export_group("Lamp")
## The lamp's radius, in pixels.
@export var radius: float = 2.2

## The width of the ring around the glass, in pixels.
@export var rim_width: float = 0.8

## The glass colour while the feeder holds its serve.
@export var lit_colour: Color = Color(1.0, 0.74, 0.2)

## The glass colour while the feeder serves freely.
@export var dark_colour: Color = Color(0.24, 0.17, 0.1)

## The colour of the ring around the glass.
@export var rim_colour: Color = Color(0.1, 0.12, 0.16)

## Whether the glass shows lit.
var is_lit: bool = false


func _ready() -> void:
	feeder.holding_serve_changed.connect(_on_holding_serve_changed)


func _draw() -> void:
	var glass: Color = lit_colour if is_lit else dark_colour

	draw_circle(Vector2.ZERO, radius + rim_width, rim_colour)
	draw_circle(Vector2.ZERO, radius, glass)

	if is_lit:
		draw_circle(
			-Vector2.ONE * radius * _HIGHLIGHT_OFFSET_SHARE,
			radius * _HIGHLIGHT_RADIUS_SHARE,
			lit_colour.lightened(_HIGHLIGHT_LIGHTENING)
		)


func _on_holding_serve_changed(is_holding: bool) -> void:
	is_lit = is_holding

	queue_redraw()
