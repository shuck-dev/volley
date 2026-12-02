extends GutTest

const MULTIPLIER := 2.0


func test_owning_one_more_copy_raises_the_price(owned_count = use_parameters([0, 1, 2, 5])) -> void:
	var price: int = ShopPricing.price_of_next_copy(10, owned_count, MULTIPLIER)
	var next_price: int = ShopPricing.price_of_next_copy(10, owned_count + 1, MULTIPLIER)

	assert_gt(next_price, price)


func test_first_copy_costs_the_base_cost() -> void:
	assert_eq(ShopPricing.price_of_next_copy(120, 0, MULTIPLIER), 120)


func test_free_ball_stays_free_with_copies_owned() -> void:
	assert_eq(ShopPricing.price_of_next_copy(0, 5, MULTIPLIER), 0)
