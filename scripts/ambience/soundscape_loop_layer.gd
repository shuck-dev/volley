## A mono loop that sounds from a point in the venue at its own volume.

class_name SoundscapeLoopLayer
extends Resource

## The looping recording's uid, loaded on demand so a missing file cannot break the definition.
@export_file("*.wav") var stream_uid: String

## Volume the layer plays at before distance fall-off, in decibels.
@export var volume_db := -18.0

## Where in the venue the layer sounds from.
@export var point := Vector2.ZERO
