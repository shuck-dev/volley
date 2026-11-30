class_name BendLevel
extends UpgradeLevel

## How hard the return bends back toward the partner, in radians a second.
@export var pull := 0.0

## How far a return swings out toward the way the paddle moves, at full speed.
@export var kick_degrees := 50.0

## How long after the hit the pull takes to build to full strength, so the banana flies out first.
@export var pull_ramp_seconds := 0.2


func _validate_property(property: Dictionary) -> void:
	# Bend names its stats, so the generic value would only sit unused in the inspector.
	if property.name == "value":
		property.usage = PROPERTY_USAGE_NO_EDITOR
