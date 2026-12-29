## One pose of the player's glove, such as open or closed around a ball.

class_name GloveGesture
extends Resource

## The pose, drawn at one texture pixel per screen pixel in a 1080p window.
@export var art: Texture2D

## The art pixel that points, and where a held ball sits.
@export var hotspot: Vector2

@export_group("Optional")

## The part of the hand behind a held ball, matching [member art] in size.
@export var back_art: Texture2D
