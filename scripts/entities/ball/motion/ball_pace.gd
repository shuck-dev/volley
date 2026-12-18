## A ball's speed and its climb up the tier ladder.

class_name BallPace
extends RefCounted

## Speed change, in pixels per second, before a listener hears of it again.
const REPORT_STEP := 10.0

## Speed in pixels per second before any per-ball scale.
var speed := 0.0

## Speed in pixels per second after the tier clamp and any uncapped scale.
var scaled_speed := 0.0

## Speed added on each successful paddle hit, in pixels per second.
var increment: float

## Hard speed ceiling, in pixels per second, that no item or effect may exceed.
var world_max: float

## Index of the current speed-ladder tier, 0 at rally start.
var current_tier := 0

## Speed-tier ladder defining the ball's speed progression.
var tiers: SpeedTierTable

## Entry speed of the current tier, its floor fraction of the world max speed.
var tier_floor: float:
	get:
		var base_floor: float = _tier_fraction("floor_fraction") * world_max

		if current_tier == 0:
			return base_floor

		return minf(base_floor, tier_ceiling)

## Speed that completes the current tier.
var tier_ceiling: float:
	get:
		return _tier_fraction("ceiling_fraction") * world_max

var _reported_speed := 0.0
var _reported_floor := 0.0
var _reported_ceiling := 0.0


func _init(stats: BaseBallStats, speed_tiers: SpeedTierTable) -> void:
	increment = stats.ball_speed_increment
	world_max = minf(stats.ball_speed_max, GameRules.BALL_WORLD_MAX_SPEED)
	tiers = speed_tiers
	speed = tier_floor


## Drops back to the first tier's floor, as a fresh rally starts.
func reset() -> void:
	current_tier = 0
	speed = tier_floor


## Adds one hit's speed, returning true when it crosses the tier ceiling and steps up.
func climb() -> bool:
	if speed + increment < tier_ceiling:
		speed += increment

		return false

	# The top tier repeats its own range rather than climbing past the ladder.
	if current_tier < tiers.tier_count() - 1:
		current_tier += 1

	speed = tier_floor

	return true


## Whether the speed or the tier band has moved since it was last reported.
func has_unreported_change() -> bool:
	return (
		absf(speed - _reported_speed) >= REPORT_STEP
		or not is_equal_approx(tier_floor, _reported_floor)
		or not is_equal_approx(tier_ceiling, _reported_ceiling)
	)


## Records the speed and band a listener has just been told.
func mark_reported() -> void:
	_reported_speed = speed
	_reported_floor = tier_floor
	_reported_ceiling = tier_ceiling


func _tier_fraction(field: String) -> float:
	var tier: SpeedTier = tiers.get_tier(current_tier)

	if tier == null:
		return 0.0

	return tier.get(field)
