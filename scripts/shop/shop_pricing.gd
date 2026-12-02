class_name ShopPricing
extends RefCounted

## How much the price multiplies by for each copy already owned.
const COPY_PRICE_STEP := 2.0


static func price_for(definition: BallDefinition) -> int:
	return price_of_next_copy(definition.base_cost, BallManager.get_owned_count(definition.key))


static func price_of_next_copy(base_cost: int, owned_count: int) -> int:
	return int(base_cost * pow(COPY_PRICE_STEP, owned_count))
