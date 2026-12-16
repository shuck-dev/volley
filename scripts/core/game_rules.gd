class_name GameRules
extends RefCounted

const BASE_CONFIG: BaseBallStats = preload("res://resources/base_ball_stats.tres")
const PADDLE_CONFIG: PaddleConfig = preload("res://resources/paddle_stats.tres")
const SPEED_TIER_TABLE: SpeedTierTable = preload("res://resources/speed_tier_table.tres")
const THROW_CONFIG: ThrowConfig = preload("res://resources/throw_config.tres")

## Full paddle-to-paddle court span in pixels, for the soul-bound line width.
const COURT_WIDTH: float = 1500.0

## Top speed any ball may reach, kept under the thinnest collider's width per physics tick.
const BALL_WORLD_MAX_SPEED: float = 2000.0

## Typed base-stats config.
static var base: BaseBallStats = BASE_CONFIG

## Typed paddle-stats config.
static var paddle: PaddleConfig = PADDLE_CONFIG

## Ball-speed ladder with tier bounds as fractions of the court-derived world max.
static var speed_tiers: SpeedTierTable = SPEED_TIER_TABLE

## How a thrown ball is let go and eased into the rally.
static var throw: ThrowConfig = THROW_CONFIG
