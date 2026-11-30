class_name BendLevel
extends UpgradeLevel

## How hard the return bends back toward the partner, in radians a second.
@export var pull := 0.0

## How far a return swings out toward the way the paddle moves, at full speed.
@export var kick_degrees := 50.0

## How long the pull takes to fade to about a third of its strength.
@export var fade_seconds := 1.0


func _validate_property(property: Dictionary) -> void:
	# Bend names its stats, so the generic value would only sit unused in the inspector.
	if property.name == "value":
		property.usage = PROPERTY_USAGE_NO_EDITOR
