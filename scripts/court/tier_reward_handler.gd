class_name TierRewardHandler
extends Node

## Emitted when a tier crossing's banked soul and payout are computed.
signal payout_computed(ball: Ball, banked_soul: float, payout: int)

@export var soul_burst_handler: SoulBurstHandler

## Seconds between the shake cue and the motes spawning.
@export var burst_delay := 1.0

## Swells through the shake and peaks as the burst releases, so its take lasts [member burst_delay].
@export var consolidation_sound: PitchedSound


## Computes the consolidation reward for whichever ball crossed a tier.
func on_tier_advanced(ball: Ball, _new_tier: int) -> void:
	if ball == null:
		return

	consolidation_sound.play_take()

	ball.increment_soul_multiplier(1.0)

	var banked_soul := ball.accumulated_soul
	var consolidation_bonus := UpgradeManager.get_bonus(UpgradeManager.CONSOLIDATION_AMOUNT_KEY)

	var payout := roundi(
		banked_soul * (ball.get_stats().consolidation_multiplier + consolidation_bonus)
	)

	ball.reset_accumulated_soul()

	payout_computed.emit(ball, banked_soul, payout)

	await get_tree().create_timer(burst_delay).timeout

	if not is_instance_valid(ball) or not is_instance_valid(soul_burst_handler):
		return

	soul_burst_handler.release_burst(ball, payout)
