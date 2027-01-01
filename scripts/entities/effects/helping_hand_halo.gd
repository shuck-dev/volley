## A ring of light that stands for Helping Hand.

class_name HelpingHandHalo
extends Node2D

const RING_POINTS := 64

@export_group("Ring")
## Half the width and height of the ring, in pixels.
@export var ring_radii := Vector2(32.0, 9.0)

## Width of the ring's band, in pixels.
@export var band_width := 6.0

## Width of the line on each side of the band, in pixels.
@export var outline_width := 1.5

## Where the ring floats from this node, in pixels.
@export var ring_offset := Vector2(0.0, -44.0)

## How far past the ring a press still counts as on it, in pixels.
@export var press_margin := 16.0

@export_group("Colours")
## The ring's band.
@export var light_colour := Color(1.0, 0.92, 0.6)

## The line around the band and the shine lines.
@export var outline_colour := Color(0.3, 0.2, 0.12)

@export_group("Switching")
## Seconds the flicker takes as the light comes on.
@export var flicker_seconds := 0.3

## The brightness the flicker passes through, ending fully lit at 1.
@export var flicker_levels: Array[float] = [0.8, 0.25, 1.0]

## Seconds the light takes to fade out.
@export var fade_seconds := 0.4

var _switch_tween: Tween


func _draw() -> void:
	var ring := PackedVector2Array()

	for point_index in RING_POINTS + 1:
		var direction := Vector2.from_angle(TAU * point_index / RING_POINTS)

		ring.append(ring_offset + direction * ring_radii)

	draw_polyline(ring, outline_colour, band_width + outline_width * 2.0, true)
	draw_polyline(ring, light_colour, band_width, true)

	_draw_shine_lines()


## Lights the halo while the player controls Sam.
func setup(solo_controller: SoloController) -> void:
	assert(solo_controller != null)

	modulate.a = 0.0 if solo_controller.is_enabled() else 1.0

	solo_controller.solo_toggled.connect(_on_solo_toggled)


## True when [param world_position] is on the ring, inside it or within its press margin.
func contains_point(world_position: Vector2) -> bool:
	var from_centre: Vector2 = to_local(world_position) - ring_offset
	var press_radii: Vector2 = ring_radii + Vector2.ONE * press_margin

	return (from_centre / press_radii).length() <= 1.0


func _on_solo_toggled(is_alone: bool) -> void:
	if _switch_tween != null:
		_switch_tween.kill()

	_switch_tween = create_tween()

	if is_alone:
		_switch_tween.tween_property(self, "modulate:a", 0.0, fade_seconds)

		return

	for brightness: float in flicker_levels:
		_switch_tween.tween_property(
			self, "modulate:a", brightness, flicker_seconds / flicker_levels.size()
		)


func _draw_shine_lines() -> void:
	for side: float in [-1.0, 1.0]:
		for tilt: float in [-0.5, 0.0]:
			var direction := Vector2(side, tilt).normalized()
			var start := ring_offset + direction * (ring_radii + Vector2.ONE * band_width)

			draw_line(start, start + direction * band_width, outline_colour, outline_width, true)
