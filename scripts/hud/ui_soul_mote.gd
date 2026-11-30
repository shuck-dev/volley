class_name UiSoulMote
extends Control

## A soul mote that hovers in place beside a soul amount, rising and falling with a slight sway.
## It takes the court's colour for that amount, so the colour still says how much soul it is.
## The core and tail are drawn here, antialiased, so they stay smooth at any size.

## Size the parts are drawn for; they scale with the control's height.
const DESIGN_HEIGHT := 20.0

## Seconds between trail points, so the trail's length is the same at any frame rate.
const TRAIL_STEP := 1.0 / 40.0

## How many positions the trail keeps.
const TRAIL_LENGTH := 20

@export var glow: Sprite2D

## Half the sway and half the rise of the flight, at DESIGN_HEIGHT.
@export var path_extent := Vector2(1.5, 7.0)
## Full rise-and-fall loops per second.
@export var loops_per_second := 1.0
## How much the glow swells at the top of its pulse, as a share of its size.
@export var glow_pulse := 0.15
## Radius of the core, at DESIGN_HEIGHT.
@export var core_radius := 3.5
## Width of the tail where it meets the core, at DESIGN_HEIGHT; matching the core's width reads as a comet.
@export var trail_width := 7.0
## The tail's width at its far end, as a share of trail_width.
@export var trail_end_share := 0.35

var _time := 0.0
var _since_trail_point := 0.0
var _factor := 1.0
var _color := Color.WHITE
var _position := Vector2.ZERO
var _trail: Array[Vector2] = []
var _glow_rest_scale: Vector2


func _ready() -> void:
	_glow_rest_scale = glow.scale

	resized.connect(_fit)
	visibility_changed.connect(_on_visibility_changed)

	_fit()
	_on_visibility_changed()


func _process(delta: float) -> void:
	_time += delta

	var phase := _time * loops_per_second * TAU
	var double_wave := sin(phase * 2.0)
	var offset := Vector2(double_wave * path_extent.x, sin(phase) * path_extent.y)

	_position = size / 2.0 + offset * _factor
	glow.position = _position
	glow.scale = _glow_rest_scale * _factor * (1.0 + glow_pulse * double_wave)

	_since_trail_point += delta

	if _since_trail_point >= TRAIL_STEP:
		_since_trail_point = 0.0
		_trail.append(_position)

		if _trail.size() > TRAIL_LENGTH:
			_trail.remove_at(0)

	queue_redraw()


func _draw() -> void:
	var points := _trail.duplicate()
	points.append(_position)

	for index in range(1, points.size()):
		var share := float(index) / (points.size() - 1)
		var color := Color(_color, lerpf(0.15, 1.0, share))
		var width := trail_width * _factor * lerpf(trail_end_share, 1.0, share)

		draw_line(points[index - 1], points[index], color, width, true)

	draw_circle(_position, core_radius * _factor, _color, true, -1.0, true)


## Colours the mote for an amount of soul, the same way the court colours its motes.
func show_amount(soul: int) -> void:
	_color = SoulMote.color_for(soul)
	glow.modulate = _color
	queue_redraw()


func _fit() -> void:
	_factor = size.y / DESIGN_HEIGHT


func _on_visibility_changed() -> void:
	set_process(is_visible_in_tree())
