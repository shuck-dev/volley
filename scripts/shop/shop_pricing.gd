class_name ShopPricing
extends RefCounted


## Prices the next copy of a ball, which rises with the copies already owned.
static func price_for(definition: BallDefinition, config: ShopConfig) -> int:
	assert(config != null, "ShopPricing.price_for needs the shop's config")

	var owned_count: int = BallManager.get_owned_count(definition.key)

	return price_of_next_copy(definition.base_cost, owned_count, config.copy_price_multiplier)


## Scales the base cost by the multiplier once per copy owned, truncated to a whole number.
static func price_of_next_copy(base_cost: int, owned_count: int, multiplier: float) -> int:
	return int(base_cost * pow(multiplier, owned_count))
