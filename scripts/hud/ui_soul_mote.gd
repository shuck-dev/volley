class_name UiSoulMote
extends Control

## A soul mote that hovers in place beside a soul amount, rising and falling with a slight sway.
## It takes the court's colour for that amount, so the colour still says how much soul it is.

## Size the parts are drawn for; they scale with the control's height.
const DESIGN_HEIGHT := 20.0

## Seconds between trail points, so the trail's length is the same at any frame rate.
const TRAIL_STEP := 1.0 / 40.0

## How many positions the trail keeps.
const TRAIL_LENGTH := 20

@export var mote: Node2D
@export var core: Sprite2D
@export var glow: Sprite2D
@export var trail: Line2D
## A darker, wider copy of the trail drawn beneath it, so a pale tail reads on a pale background.
@export var trail_shadow: Line2D

## Half the sway and half the rise of the flight, at DESIGN_HEIGHT.
@export var path_extent := Vector2(1.5, 8.0)
## Full rise-and-fall loops per second.
@export var loops_per_second := 1.0
## How much the glow swells at the top of its pulse, as a share of its size.
@export var glow_pulse := 0.15

var _time := 0.0
var _since_trail_point := 0.0
var _factor := 1.0
var _glow_rest_scale: Vector2
var _trail_rest_width: float
var _trail_shadow_rest_width: float


func _ready() -> void:
	_glow_rest_scale = glow.scale
	_trail_rest_width = trail.width
	_trail_shadow_rest_width = trail_shadow.width

	resized.connect(_fit)
	visibility_changed.connect(_on_visibility_changed)

	_fit()
	_on_visibility_changed()


func _process(delta: float) -> void:
	_time += delta

	var phase := _time * loops_per_second * TAU
	var double_wave := sin(phase * 2.0)
	var offset := Vector2(double_wave * path_extent.x, sin(phase) * path_extent.y)

	mote.position = size / 2.0 + offset * _factor
	glow.scale = _glow_rest_scale * (1.0 + glow_pulse * double_wave)

	_since_trail_point += delta

	if _since_trail_point >= TRAIL_STEP:
		_since_trail_point = 0.0

		for line: Line2D in [trail, trail_shadow]:
			line.add_point(mote.position)

			while line.get_point_count() > TRAIL_LENGTH:
				line.remove_point(0)


## Colours the mote for an amount of soul, the same way the court colours its motes.
func show_amount(soul: int) -> void:
	var color := SoulMote.color_for(soul)

	core.modulate = color
	glow.modulate = color
	trail.modulate = color


func _fit() -> void:
	_factor = size.y / DESIGN_HEIGHT
	mote.scale = Vector2.ONE * _factor
	trail.width = _trail_rest_width * _factor
	trail_shadow.width = _trail_shadow_rest_width * _factor


func _on_visibility_changed() -> void:
	set_process(is_visible_in_tree())
