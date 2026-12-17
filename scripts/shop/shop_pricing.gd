class_name ShopPricing
extends RefCounted

const CONFIG: ShopConfig = preload("res://resources/shop_config.tres")


## Prices the next copy of a ball, which rises with the copies already owned.
static func price_for(definition: BallDefinition) -> int:
	var owned_count: int = BallManager.get_owned_count(definition.key)

	return price_of_next_copy(definition.base_cost, owned_count, CONFIG.copy_price_multiplier)


## Scales the base cost by the multiplier once per copy owned, truncated to a whole number.
static func price_of_next_copy(base_cost: int, owned_count: int, multiplier: float) -> int:
	return int(base_cost * pow(multiplier, owned_count))
