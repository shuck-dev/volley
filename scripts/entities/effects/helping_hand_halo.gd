## A ring of light worn while Helping Hand is on.

class_name HelpingHandHalo
extends Node2D

enum Style { STITCHED, CLASSIC }

const GROUP := &"helping_hand_halos"
const RING_POINTS := 64

## The design drawn.
@export var style := Style.STITCHED

@export_group("Stitched")
## Radius of the ring, in pixels.
@export var ring_radius := 50.0

## Width of the ring's bright line, in pixels.
@export var ring_width := 3.0

## Stitches sewn around the ring.
@export var stitch_count := 20

## How far each stitch reaches either side of the ring, in pixels.
@export var stitch_reach := 5.0

## Turns of the ring per second.
@export var turns_per_second := 0.05

@export_group("Classic")
## Half the width and height of the oval, in pixels.
@export var oval_radii := Vector2(32.0, 9.0)

## Width of the oval's band, in pixels.
@export var band_width := 6.0

## Where the oval floats from this node, in pixels.
@export var oval_offset := Vector2(0.0, -44.0)

@export_group("Colours")
## The ring's bright line and the oval's band.
@export var light_colour := Color(1.0, 0.92, 0.6)

## The soft light around the ring.
@export var glow_colour := Color(1.0, 0.76, 0.3)

## The stitches.
@export var stitch_colour := Color(0.9, 0.3, 0.24)

## The line around the oval.
@export var outline_colour := Color(0.3, 0.2, 0.12)

@export_group("Switching")
## Seconds the flicker takes as the light comes on.
@export var flicker_seconds := 0.3

## Seconds the light takes to fade out.
@export var fade_seconds := 0.4

var _switch_tween: Tween


func _ready() -> void:
	add_to_group(GROUP)

	modulate.a = 0.0


func _physics_process(delta: float) -> void:
	rotation = 0.0 if style == Style.CLASSIC else rotation + TAU * turns_per_second * delta


func _draw() -> void:
	if style == Style.CLASSIC:
		_draw_oval()
	else:
		_draw_ring()
		_draw_stitches()


## Lights the halo from now on while the player controls Sam.
func setup(solo_controller: SoloController) -> void:
	assert(solo_controller != null)

	modulate.a = 0.0 if solo_controller.is_enabled() else 1.0

	solo_controller.solo_toggled.connect(_on_solo_toggled)


## Changes the design drawn.
func set_style(new_style: Style) -> void:
	style = new_style

	queue_redraw()


func _on_solo_toggled(is_alone: bool) -> void:
	if _switch_tween != null:
		_switch_tween.kill()

	_switch_tween = create_tween()

	if is_alone:
		_switch_tween.tween_property(self, "modulate:a", 0.0, fade_seconds)

		return

	var flicker_step := flicker_seconds / 3.0

	_switch_tween.tween_property(self, "modulate:a", 0.8, flicker_step)
	_switch_tween.tween_property(self, "modulate:a", 0.25, flicker_step)
	_switch_tween.tween_property(self, "modulate:a", 1.0, flicker_step)


func _draw_ring() -> void:
	for glow_step in range(4, 0, -1):
		var glow := Color(glow_colour, 0.16)

		_draw_circle_line(glow, ring_width + 4.0 * glow_step)

	_draw_circle_line(light_colour, ring_width)


func _draw_circle_line(colour: Color, width: float) -> void:
	draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, RING_POINTS, colour, width, true)


# Each stitch slants across the ring, where a chevron would read as an arrow.
func _draw_stitches() -> void:
	var lean := stitch_reach * 0.6 / ring_radius

	for stitch_index in stitch_count:
		var angle := TAU * stitch_index / stitch_count
		var inner_end := Vector2.from_angle(angle - lean) * (ring_radius - stitch_reach)
		var outer_end := Vector2.from_angle(angle + lean) * (ring_radius + stitch_reach)

		draw_line(inner_end, outer_end, stitch_colour, ring_width * 0.8, true)


func _draw_oval() -> void:
	var oval := PackedVector2Array()

	for point_index in RING_POINTS + 1:
		var direction := Vector2.from_angle(TAU * point_index / RING_POINTS)

		oval.append(oval_offset + direction * oval_radii)

	draw_polyline(oval, outline_colour, band_width + 3.0, true)
	draw_polyline(oval, light_colour, band_width, true)

	_draw_shine_lines()


func _draw_shine_lines() -> void:
	for side: float in [-1.0, 1.0]:
		for tilt: float in [-0.5, 0.0]:
			var direction := Vector2(side, tilt).normalized()
			var start := oval_offset + direction * (oval_radii + Vector2.ONE * band_width)

			draw_line(start, start + direction * band_width, outline_colour, 1.5, true)
