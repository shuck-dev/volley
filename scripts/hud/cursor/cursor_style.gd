## The colours and sizes of the cursor ring.

class_name CursorStyle
extends Resource

## Never drawn, since the ring is hidden in the default state.
@export var colour_default: Color = Color(1.0, 1.0, 1.0, 0.0)

## Ring colour where a drop is allowed.
@export var colour_can_drop: Color = Color(0.35, 1.0, 0.45, 1.0)

## Ring colour where a drop is forbidden.
@export var colour_forbidden: Color = Color(1.0, 0.25, 0.25, 1.0)

## Ring radius in pixels.
@export_range(1.0, 64.0, 1.0) var cursor_radius_px: float = 24.0

## Ring line width in pixels, also the centre dot's radius.
@export_range(0.5, 16.0, 0.5) var ring_width_px: float = 5.0
