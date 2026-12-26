## One ball's speed and soul through a rally, and the rules that change them.

class_name BallRally
extends RefCounted

const BASE_SOUL_MULTIPLIER := 1.0

## Added to [member soul_multiplier] by each payout.
const SOUL_MULTIPLIER_STEP := 1.0

## Speed and its climb up the tier ladder.
var pace: BallPace

## Soul each hit banks before the per-hit cap.
var soul_multiplier := BASE_SOUL_MULTIPLIER

## Soul banked since the last payout or miss.
var accumulated_soul := 0.0

var _stats: BaseBallStats


func _init(stats: BaseBallStats, speed_tiers: SpeedTierTable) -> void:
	_stats = stats
	pace = BallPace.new(stats, speed_tiers)


## Banks this hit's capped soul, then climbs, returning true when the hit crosses a tier ceiling.
func hit(cap_bonus: float) -> bool:
	accumulated_soul += minf(soul_multiplier, _stats.soul_per_hit_cap + cap_bonus)

	return pace.climb()


## Empties the banked soul into a payout and raises the multiplier for the hits that follow.
func pay_out(consolidation_bonus: float) -> int:
	var payout := roundi(accumulated_soul * (_stats.consolidation_multiplier + consolidation_bonus))

	soul_multiplier += SOUL_MULTIPLIER_STEP
	accumulated_soul = 0.0

	return payout


## Drops the banked soul, the multiplier and the pace back to the start of a rally.
func miss() -> void:
	soul_multiplier = BASE_SOUL_MULTIPLIER
	accumulated_soul = 0.0
	pace.reset()
