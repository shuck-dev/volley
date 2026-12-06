class_name BallDefinition
extends Resource

@export var key: String
@export var display_name: String

## One line of in-game copy the shop banner shows while the ball is hovered.
@export var description: String
@export var scene: PackedScene
@export var base_cost: int
@export var max_level := 3
@export var stats: BaseBallStats = load("res://resources/base_ball_stats.tres")
@export var speed_tiers: SpeedTierTable = load("res://resources/speed_tier_table.tres")
