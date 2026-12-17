## A ball's speed and soul tunables, shared by every ball without stats of its own.

class_name BaseBallStats
extends Resource

@export_group("Speed")
## Speed of the default launch, in pixels per second, for a ball let go with no motion.
@export var ball_speed_min := 450.0

## Fastest a ball may travel, in pixels per second.
@export var ball_speed_max := 790.0

## Fastest a ball out of play may travel, in pixels per second, as a swing or throw sends it.
@export var free_ball_speed_max := 1400.0

## Speed added on each successful paddle hit, in pixels per second.
@export var ball_speed_increment := 17.0

@export_group("Miss")
## Speed a missed ball eases down to once levitation lets go, in pixels per second.
@export var missed_ball_speed_max := 300.0

## Time a missed ball takes to ease down to [member missed_ball_speed_max], in seconds.
@export var miss_ease_seconds := 0.25

@export_group("Throw")
## Longest a caught throw takes to ease into the rally, in seconds.
@export var throw_ease_seconds := 0.8

@export_group("Soul")
## Scales the consolidation reward.
@export var consolidation_multiplier := 1.0

## Most soul one hit banks before any Multiplier Cap upgrade.
@export var soul_per_hit_cap := 15.0
