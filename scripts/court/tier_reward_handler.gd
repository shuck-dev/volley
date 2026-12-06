class_name TierRewardHandler
extends Node

@export var soul_burst_handler: SoulBurstHandler

## Delay between the shake cue and the motes actually spawning.
@export var burst_delay := 1.0


## Computes the consolidation reward for whichever ball crossed a tier.
func on_tier_advanced(ball: Ball, _new_tier: int) -> void:
	if ball == null:
		return

	ball.increment_soul_multiplier(1.0)

	var payout := roundi(ball.accumulated_soul * ball.get_stats().consolidation_multiplier)
	ball.reset_accumulated_soul()

	await get_tree().create_timer(burst_delay).timeout

	if not is_instance_valid(ball) or not is_instance_valid(soul_burst_handler):
		return

	# The burst streams motes over time and nothing here depends on it finishing.
	@warning_ignore("missing_await")
	soul_burst_handler.release_burst(ball, payout)
