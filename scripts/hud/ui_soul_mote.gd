class_name UiSoulMote
extends Control

## A soul mote that hovers in place beside a soul amount, flying a small figure of eight.

## Size the parts are drawn for; they scale with the control's height.
const DESIGN_HEIGHT := 20.0

## How many positions the trail keeps.
const TRAIL_LENGTH := 10

@export var mote: Node2D
@export var glow: Sprite2D
@export var trail: Line2D

## Half the width and height of the figure of eight, at DESIGN_HEIGHT.
@export var path_extent := Vector2(4.0, 2.0)
## Full loops of the figure of eight per second.
@export var loops_per_second := 0.6
## How much the glow swells at the top of its pulse, as a share of its size.
@export var glow_pulse := 0.15

var _time := 0.0
var _glow_rest_scale: Vector2


func _ready() -> void:
	_glow_rest_scale = glow.scale


func _process(delta: float) -> void:
	_time += delta

	var phase := _time * loops_per_second * TAU
	var factor := size.y / DESIGN_HEIGHT
	var offset := Vector2(sin(phase) * path_extent.x, sin(phase * 2.0) * path_extent.y)

	mote.scale = Vector2.ONE * factor
	mote.position = size / 2.0 + offset * factor
	glow.scale = _glow_rest_scale * (1.0 + glow_pulse * sin(phase * 2.0))

	trail.width = 3.0 * factor
	trail.add_point(mote.position)

	while trail.get_point_count() > TRAIL_LENGTH:
		trail.remove_point(0)
