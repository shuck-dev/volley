## Pays out a ball's consolidation when it climbs a tier.

class_name TierRewardHandler
extends Node

## Emitted when a tier crossing's banked soul and payout are computed.
signal payout_computed(ball: Ball, banked_soul: float, payout: int)

## Releases a consolidation's payout as a burst of soul.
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

	var banked_soul := ball.rally.accumulated_soul
	var consolidation_bonus := UpgradeManager.get_bonus(UpgradeManager.CONSOLIDATION_AMOUNT_KEY)
	var payout := ball.rally.pay_out(consolidation_bonus)

	payout_computed.emit(ball, banked_soul, payout)

	await get_tree().create_timer(burst_delay).timeout

	if not is_instance_valid(ball) or not is_instance_valid(soul_burst_handler):
		return

	soul_burst_handler.release_burst(ball, payout)
