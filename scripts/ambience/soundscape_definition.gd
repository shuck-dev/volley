## The loops and one-off calls a venue's ambience is made of.

class_name SoundscapeDefinition
extends Resource

## Loop layers that play continuously from their points in the venue.
@export var loop_layers: Array[SoundscapeLoopLayer] = []

## One-off pools that fire a take from a random point in their area.
@export var one_off_pools: Array[SoundscapeOneOffPool] = []
