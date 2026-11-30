class_name UiSoulMote
extends Control

## A soul mote that hovers in place beside a soul amount, flying a small figure of eight.

## Size the parts are drawn for; they scale with the control's height.
const DESIGN_HEIGHT := 20.0

## Seconds between trail points, so the trail's length is the same at any frame rate.
const TRAIL_STEP := 1.0 / 30.0

## How many positions the trail keeps.
const TRAIL_LENGTH := 12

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
var _since_trail_point := 0.0
var _factor := 1.0
var _glow_rest_scale: Vector2
var _trail_rest_width: float


func _ready() -> void:
	_glow_rest_scale = glow.scale
	_trail_rest_width = trail.width

	resized.connect(_fit)
	visibility_changed.connect(_on_visibility_changed)

	_fit()
	_on_visibility_changed()


func _process(delta: float) -> void:
	_time += delta

	var phase := _time * loops_per_second * TAU
	var double_wave := sin(phase * 2.0)
	var offset := Vector2(sin(phase) * path_extent.x, double_wave * path_extent.y)

	mote.position = size / 2.0 + offset * _factor
	glow.scale = _glow_rest_scale * (1.0 + glow_pulse * double_wave)

	_since_trail_point += delta

	if _since_trail_point >= TRAIL_STEP:
		_since_trail_point = 0.0
		trail.add_point(mote.position)

		while trail.get_point_count() > TRAIL_LENGTH:
			trail.remove_point(0)


func _fit() -> void:
	_factor = size.y / DESIGN_HEIGHT
	mote.scale = Vector2.ONE * _factor
	trail.width = _trail_rest_width * _factor


func _on_visibility_changed() -> void:
	set_process(is_visible_in_tree())
