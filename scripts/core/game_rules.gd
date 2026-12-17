class_name GameRules
extends RefCounted

const BASE_CONFIG: BaseBallStats = preload("res://resources/base_ball_stats.tres")
const PADDLE_CONFIG: PaddleConfig = preload("res://resources/paddle_stats.tres")
const SPEED_TIER_TABLE: SpeedTierTable = preload("res://resources/speed_tier_table.tres")

## Full paddle-to-paddle court span in pixels, for the soul-bound line width.
const COURT_WIDTH: float = 1500.0

## Top speed any ball may reach, kept under the thinnest collider's width per physics tick.
const BALL_WORLD_MAX_SPEED: float = 2000.0

## Speed and soul tunables for every ball without stats of its own.
static var base: BaseBallStats = BASE_CONFIG

## Speed, return-angle and swing tunables for the paddles.
static var paddle: PaddleConfig = PADDLE_CONFIG

## Ball-speed ladder with tier bounds as fractions of the court-derived world max.
static var speed_tiers: SpeedTierTable = SPEED_TIER_TABLE
