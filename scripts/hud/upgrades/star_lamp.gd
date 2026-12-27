@tool

## A pixel-art star lamp on the scoreboard, as tall as the digits it sits beside.

class_name StarLamp
extends Control

## The star's shape, one row of glyph pixels per line, lit where the line holds a hash.
const STAR_ROWS: Array[String] = [
	"......#......",
	".....###.....",
	".....###.....",
	"....#####....",
	"#############",
	".###########.",
	"..#########..",
	"...#######...",
	"...#######...",
	"..#########..",
	"..####.####..",
	".###.....###.",
	".#.........#.",
]

## Whether the lamp is on.
@export var is_lit := false:
	set(new_is_lit):
		is_lit = new_is_lit
		queue_redraw()

@export_group("Star")
## The colour of the lit star.
@export var lit_colour := Color(1.0, 0.16, 0.1):
	set(new_colour):
		lit_colour = new_colour
		queue_redraw()

## The colour of the unlit star.
@export var unlit_colour := Color(1.0, 0.16, 0.1, 0.1):
	set(new_colour):
		unlit_colour = new_colour
		queue_redraw()

@export_group("Backing")
## The colour of the panel behind the star.
@export var backing_colour := Color(0.04, 0.03, 0.03):
	set(new_colour):
		backing_colour = new_colour
		queue_redraw()


func _get_minimum_size() -> Vector2:
	return Vector2(SegmentDisplay.GLYPH_SIZE)


func _draw() -> void:
	var glyph_size := Vector2(SegmentDisplay.GLYPH_SIZE)
	var star_size := Vector2(STAR_ROWS[0].length(), STAR_ROWS.size())
	var glyph_origin := ((size - glyph_size) * 0.5).round()
	var star_origin := glyph_origin + ((glyph_size - star_size) * 0.5).round()
	var colour := lit_colour if is_lit else unlit_colour

	draw_rect(Rect2(glyph_origin, glyph_size).grow(SegmentDisplay.BACKING_MARGIN), backing_colour)

	for row in STAR_ROWS.size():
		for column in STAR_ROWS[row].length():
			if STAR_ROWS[row][column] == "#":
				draw_rect(Rect2(star_origin + Vector2(column, row), Vector2.ONE), colour)
