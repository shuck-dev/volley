## The game's shared limits and tunable resources.

class_name GameRules
extends RefCounted

## Full paddle-to-paddle court span in pixels, for the soul-bound line width.
const COURT_WIDTH: float = 1500.0

## Top speed any ball may reach, kept under the thinnest collider's width per physics tick.
const BALL_WORLD_MAX_SPEED: float = 2000.0

## Speed and soul tunables for every ball without stats of its own.
const BASE: BaseBallStats = preload("res://resources/base_ball_stats.tres")

## Speed, return-angle and swing tunables for the paddles.
const PADDLE: PaddleConfig = preload("res://resources/paddle_stats.tres")

## Ball-speed ladder with tier bounds as fractions of the court-derived world max.
const SPEED_TIERS: SpeedTierTable = preload("res://resources/speed_tier_table.tres")
