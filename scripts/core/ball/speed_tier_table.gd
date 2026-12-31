## The ladder of ball speed tiers.

class_name SpeedTierTable
extends Resource

## The tiers in the order a rally climbs them.
@export var tiers: Array[SpeedTier] = []


## Returns the tier at [param index] clamped to the ends, or null when there are no tiers.
func get_tier(index: int) -> SpeedTier:
	if tiers.is_empty():
		return null

	var clamped := clampi(index, 0, tiers.size() - 1)

	return tiers[clamped]


## Returns the tier whose key matches, or null if not found.
func get_tier_by_key(key: StringName) -> SpeedTier:
	for tier: SpeedTier in tiers:
		if tier.key == key:
			return tier

	return null


## True when tier is the last rung.
func is_top_tier(tier: SpeedTier) -> bool:
	return tier == tiers.back()


## Count of rungs on the speed ladder, one more than the top tier's index.
func tier_count() -> int:
	return tiers.size()
