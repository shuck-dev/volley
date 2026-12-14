class_name TierRewardHandler
extends Node

## A tier crossing settled its payout, before the burst is released.
signal payout_computed(ball: Ball, banked_soul: float, payout: int)

@export var soul_burst_handler: SoulBurstHandler

## Delay between the shake cue and the motes actually spawning.
@export var burst_delay := 1.0


## Computes the consolidation reward for whichever ball crossed a tier.
func on_tier_advanced(ball: Ball, _new_tier: int) -> void:
	if ball == null:
		return

	ball.increment_soul_multiplier(1.0)

	var banked_soul := ball.accumulated_soul
	var payout := roundi(banked_soul * ball.get_stats().consolidation_multiplier)
	ball.reset_accumulated_soul()

	payout_computed.emit(ball, banked_soul, payout)

	await get_tree().create_timer(burst_delay).timeout

	if not is_instance_valid(ball) or not is_instance_valid(soul_burst_handler):
		return

	soul_burst_handler.release_burst(ball, payout)
