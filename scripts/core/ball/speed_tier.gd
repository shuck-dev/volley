class_name SpeedTier
extends Resource

## One rung of the ball speed tier ladder.
## Bounds are fractions of the derived world max so widening the court rescales the whole ladder.

## The key this tier is looked up by.
@export var key: StringName = &""

## Tier entry speed as a fraction of [constant GameRules.BALL_WORLD_MAX_SPEED].
@export_range(0.0, 1.0) var floor_fraction := 0.0

## Tier ceiling speed as a fraction of [constant GameRules.BALL_WORLD_MAX_SPEED].
@export_range(0.0, 1.0) var ceiling_fraction := 0.0
