## A needle drawn over a dial face painted in the art, pointing where a gauge's needle points.

class_name DialNeedle
extends Node2D

## The gauge whose needle this one follows.
@export var gauge: DialGauge

## Half the painted face's width and height, so the needle reaches across its oval.
@export var face_radii := Vector2(3.0, 3.6)

## The needle's length, as a fraction of the face's radii.
@export var length_ratio := 0.8

## The needle's colour.
@export var colour := Color(0.69, 0.23, 0.18)

## The needle's width in pixels.
@export var width := 0.8


func _ready() -> void:
	gauge.needle_moved.connect(queue_redraw)


func _draw() -> void:
	var tip: Vector2 = gauge.needle_direction() * face_radii * length_ratio

	draw_line(Vector2.ZERO, tip, colour, width, true)
