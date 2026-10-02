extends GdToolsTest
## Tests for FoodInventory stock tracking (spec FR1): start with 3 of each,
## consume on feed, no negative stock, restock via rewards.


func test_new_inventory_starts_with_3_of_each() -> void:
	var inv := FoodInventory.new()
	assert_eq(inv.get_stock(DietPoints.FoodType.MEAT), 3)
	assert_eq(inv.get_stock(DietPoints.FoodType.FISH), 3)
	assert_eq(inv.get_stock(DietPoints.FoodType.GRAIN), 3)


func test_consume_reduces_stock() -> void:
	var inv := FoodInventory.new()
	var consumed: bool = inv.consume(DietPoints.FoodType.MEAT)
	assert_true(consumed)
	assert_eq(inv.get_stock(DietPoints.FoodType.MEAT), 2)


func test_consume_returns_false_when_empty() -> void:
	var inv := FoodInventory.new()
	inv.consume(DietPoints.FoodType.MEAT)
	inv.consume(DietPoints.FoodType.MEAT)
	inv.consume(DietPoints.FoodType.MEAT)
	var consumed: bool = inv.consume(DietPoints.FoodType.MEAT)
	assert_false(consumed)
	assert_eq(inv.get_stock(DietPoints.FoodType.MEAT), 0)


func test_consume_does_not_go_negative() -> void:
	var inv := FoodInventory.new()
	for i in 5:
		inv.consume(DietPoints.FoodType.FISH)
	assert_eq(inv.get_stock(DietPoints.FoodType.FISH), 0)


func test_restock_adds_to_stock() -> void:
	var inv := FoodInventory.new()
	inv.consume(DietPoints.FoodType.MEAT)
	inv.consume(DietPoints.FoodType.MEAT)
	inv.restock(DietPoints.FoodType.MEAT, 2)
	assert_eq(inv.get_stock(DietPoints.FoodType.MEAT), 3)


func test_restock_can_exceed_starting_amount() -> void:
	var inv := FoodInventory.new()
	inv.restock(DietPoints.FoodType.GRAIN, 5)
	assert_eq(inv.get_stock(DietPoints.FoodType.GRAIN), 8)


func test_total_stock_sums_all_types() -> void:
	var inv := FoodInventory.new()
	assert_eq(inv.total_stock(), 9)
	inv.consume(DietPoints.FoodType.MEAT)
	assert_eq(inv.total_stock(), 8)


func test_has_stock_true_when_available() -> void:
	var inv := FoodInventory.new()
	assert_true(inv.has_stock(DietPoints.FoodType.MEAT))


func test_has_stock_false_when_empty() -> void:
	var inv := FoodInventory.new()
	inv.consume(DietPoints.FoodType.MEAT)
	inv.consume(DietPoints.FoodType.MEAT)
	inv.consume(DietPoints.FoodType.MEAT)
	assert_false(inv.has_stock(DietPoints.FoodType.MEAT))
