## How a ball thrown by the player comes into play.

class_name ThrowConfig
extends Resource

@export_group("Release")
## How far inside the court edge a fast release still counts as a throw, in pixels.
@export var entry_depth := 200.0

## The sideways hand speed, in pixels per second, that makes a release near the edge a throw.
@export var entry_speed := 600.0

@export_group("Join")
## How near the court floor a short throw comes before it joins, in pixels.
@export var landing_reach := 24.0

## Seconds a caught throw takes to ease into the rally.
@export var join_ease_seconds := 0.4
