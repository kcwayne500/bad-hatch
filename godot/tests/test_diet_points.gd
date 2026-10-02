extends GdToolsTest
## Tests for DietPoints accumulation (spec FR1): food type enum, +10 points
## per feed, deterministic, no decay.


func test_new_diet_points_starts_at_zero() -> void:
	var dp := DietPoints.new()
	assert_eq(dp.get_points(DietPoints.FoodType.MEAT), 0)
	assert_eq(dp.get_points(DietPoints.FoodType.FISH), 0)
	assert_eq(dp.get_points(DietPoints.FoodType.GRAIN), 0)


func test_feed_meat_adds_10_points() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.MEAT)
	assert_eq(dp.get_points(DietPoints.FoodType.MEAT), 10)
	assert_eq(dp.get_points(DietPoints.FoodType.FISH), 0)
	assert_eq(dp.get_points(DietPoints.FoodType.GRAIN), 0)


func test_feed_fish_adds_10_points() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.FISH)
	assert_eq(dp.get_points(DietPoints.FoodType.FISH), 10)
	assert_eq(dp.get_points(DietPoints.FoodType.MEAT), 0)
	assert_eq(dp.get_points(DietPoints.FoodType.GRAIN), 0)


func test_feed_grain_adds_10_points() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.GRAIN)
	assert_eq(dp.get_points(DietPoints.FoodType.GRAIN), 10)
	assert_eq(dp.get_points(DietPoints.FoodType.MEAT), 0)
	assert_eq(dp.get_points(DietPoints.FoodType.FISH), 0)


func test_multiple_feeds_accumulate() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.MEAT)
	assert_eq(dp.get_points(DietPoints.FoodType.MEAT), 30)


func test_mixed_feeds_track_separately() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.FISH)
	dp.feed(DietPoints.FoodType.GRAIN)
	assert_eq(dp.get_points(DietPoints.FoodType.MEAT), 20)
	assert_eq(dp.get_points(DietPoints.FoodType.FISH), 10)
	assert_eq(dp.get_points(DietPoints.FoodType.GRAIN), 10)


func test_diet_points_never_decay() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.MEAT)
	assert_eq(dp.get_points(DietPoints.FoodType.MEAT), 40)
	# No decay mechanism exists — points only go up
	assert_eq(dp.get_points(DietPoints.FoodType.MEAT), 40)


func test_dominant_type_returns_correct_food_type() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.FISH)
	assert_eq(dp.dominant_type(), DietPoints.FoodType.MEAT)


func test_dominant_type_with_tie_returns_first() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.FISH)
	# Tie: both have 10, MEAT wins (first in enum order)
	assert_eq(dp.dominant_type(), DietPoints.FoodType.MEAT)


func test_dominant_type_all_zero_returns_meat() -> void:
	var dp := DietPoints.new()
	# All zero: default to MEAT (first in enum)
	assert_eq(dp.dominant_type(), DietPoints.FoodType.MEAT)


func test_total_points_sums_all_types() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.FISH)
	dp.feed(DietPoints.FoodType.GRAIN)
	assert_eq(dp.total_points(), 40)


func test_has_clear_lead_true_when_dominant_over_50_percent() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.FISH)
	# Meat: 30/40 = 75% > 50%
	assert_true(dp.has_clear_lead())


func test_has_clear_lead_false_when_no_dominant() -> void:
	var dp := DietPoints.new()
	dp.feed(DietPoints.FoodType.MEAT)
	dp.feed(DietPoints.FoodType.FISH)
	# Meat: 10/20 = 50%, not > 50%
	assert_false(dp.has_clear_lead())


func test_has_clear_lead_false_when_all_zero() -> void:
	var dp := DietPoints.new()
	assert_false(dp.has_clear_lead())
