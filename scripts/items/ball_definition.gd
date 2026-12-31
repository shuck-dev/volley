## A kind of ball.

class_name BallDefinition
extends Resource

## Identifies the ball kind in saves and instance keys.
@export var key: String

## The ball's name as the player reads it.
@export var display_name: String

## One line of in-game copy describing the ball.
@export var description: String

## The scene instanced as the ball's body.
@export var scene: PackedScene

@export_group("Shop")
## Soul the first copy costs, before duplicates raise the price.
@export var base_cost: int

## How much the price multiplies by for each copy already owned.
@export var copy_price_multiplier: float = 2.0

## Given to every new save on the court, and left out of the shop.
@export var is_starting_ball: bool = false

@export_group("Speed")
## Speed and consolidation stats the ball plays with.
@export var stats: BaseBallStats = load("res://resources/base_ball_stats.tres")

## Speed bands the ball climbs through during a rally.
@export var speed_tiers: SpeedTierTable = load("res://resources/speed_tier_table.tres")
