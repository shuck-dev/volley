class_name ShopPricing
extends RefCounted

## How much the price multiplies by for each copy already owned.
const COPY_PRICE_STEP := 2.0


static func price_for(definition: BallDefinition) -> int:
	var owned_count: int = BallManager.get_owned_count(definition.key)

	return int(definition.base_cost * pow(COPY_PRICE_STEP, owned_count))
