class_name ShopPricing
extends RefCounted

const CONFIG: ShopConfig = preload("res://resources/shop_config.tres")


static func price_for(definition: BallDefinition) -> int:
	var owned_count: int = BallManager.get_owned_count(definition.key)

	return price_of_next_copy(definition.base_cost, owned_count, CONFIG.copy_price_multiplier)


static func price_of_next_copy(base_cost: int, owned_count: int, multiplier: float) -> int:
	return int(base_cost * pow(multiplier, owned_count))
