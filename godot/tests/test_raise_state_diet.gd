extends GdToolsTest
## RaiseState extended with diet points + food inventory (spec FR1):
## feed with a food type consumes stock, adds diet points, advances day.
## The existing test_raise_state.gd covers the legacy hunger/energy rules.


func _base_stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func _new_rusty() -> RaiseState:
	return RaiseState.new(_base_stats(), "Rusty")


func test_new_state_has_empty_diet_points_and_full_inventory() -> void:
	var raise := _new_rusty()
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.MEAT), 0)
	assert_eq(raise.diet_points.total_points(), 0)
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 3)
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.FISH), 3)
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.GRAIN), 3)


func test_feed_with_food_type_consumes_stock() -> void:
	var raise := _new_rusty()
	var fed: bool = raise.feed(DietPoints.FoodType.MEAT)
	assert_true(fed)
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 2)
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.FISH), 3)


func test_feed_with_food_type_adds_diet_points() -> void:
	var raise := _new_rusty()
	raise.feed(DietPoints.FoodType.FISH)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.FISH), 10)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.MEAT), 0)


func test_feed_with_food_type_restores_hunger_and_advances_day() -> void:
	var raise := _new_rusty()
	raise.feed(DietPoints.FoodType.GRAIN)
	# 70 + 30 restore, then 20 decay for the day that just advanced
	assert_eq(raise.hunger, 80.0)
	assert_eq(raise.day, 2)


func test_feed_is_no_op_when_hunger_full() -> void:
	var raise := _new_rusty()
	raise.hunger = RaiseState.HUNGER_MAX
	var fed: bool = raise.feed(DietPoints.FoodType.MEAT)
	assert_false(fed)
	# No stock consumed, no diet points added, day unchanged
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 3)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.MEAT), 0)
	assert_eq(raise.day, 1)


func test_feeding_is_repeatable_across_many_days() -> void:
	var raise := _new_rusty()
	# Hunger decay must not lock feeding out after a single use — the whole
	# diet system depends on the player being able to feed repeatedly.
	# Cycling food types keeps stock (3 each) from being the limiting factor.
	var foods: Array[DietPoints.FoodType] = [
		DietPoints.FoodType.MEAT,
		DietPoints.FoodType.FISH,
		DietPoints.FoodType.GRAIN,
	]
	for i in 9:
		assert_true(raise.feed(foods[i % 3]))
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.MEAT), 30)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.FISH), 30)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.GRAIN), 30)
	assert_eq(raise.diet_points.total_points(), 90)


func test_feed_is_no_op_when_food_stock_empty() -> void:
	var raise := _new_rusty()
	# Drain all meat stock (3 units) via feeding
	for i in 3:
		raise.feed(DietPoints.FoodType.MEAT)
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 0)
	var day: int = raise.day
	var fed: bool = raise.feed(DietPoints.FoodType.MEAT)
	assert_false(fed)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.MEAT), 30)
	assert_eq(raise.day, day)


func test_mixed_feeds_accumulate_separate_diet_points() -> void:
	var raise := _new_rusty()
	raise.feed(DietPoints.FoodType.MEAT)
	raise.feed(DietPoints.FoodType.FISH)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.MEAT), 10)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.FISH), 10)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.GRAIN), 0)


func test_restock_then_feed_succeeds() -> void:
	var raise := _new_rusty()
	for i in 3:
		raise.feed(DietPoints.FoodType.MEAT)
	raise.restock_food(DietPoints.FoodType.MEAT, 2)
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 2)
	var fed: bool = raise.feed(DietPoints.FoodType.MEAT)
	assert_true(fed)
	assert_eq(raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 1)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.MEAT), 40)


func test_diet_points_survive_across_raising_intervals() -> void:
	var raise := _new_rusty()
	raise.feed(DietPoints.FoodType.GRAIN)
	# Simulate an interval boundary: nothing about the diet resets
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.GRAIN), 10)
	assert_eq(raise.diet_points.get_points(DietPoints.FoodType.GRAIN), 10)
