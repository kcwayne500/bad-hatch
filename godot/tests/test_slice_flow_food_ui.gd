extends GdToolsTest
## UI wiring for the diet system (spec FR4/F5): three food buttons with stock
## counts, disabled when out of stock, a lean indicator, and a reward banner
## after a won round.


func _make_panel() -> SliceFlowPanel:
	var scene := load("res://scenes/slice_flow.tscn") as PackedScene
	var panel := scene.instantiate() as SliceFlowPanel
	add_child(panel)
	return panel


func test_food_stock_label_shows_all_three_types() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.refresh_raise()
	var text: String = panel.food_stock_text.text
	assert_true(text.contains("Meat 3"), "got: %s" % text)
	assert_true(text.contains("Fish 3"), "got: %s" % text)
	assert_true(text.contains("Grain 3"), "got: %s" % text)


func test_three_feed_buttons_exist() -> void:
	var panel := _make_panel()
	for path in [
		"RaisePanel/FeedMeatButton", "RaisePanel/FeedFishButton", "RaisePanel/FeedGrainButton"
	]:
		assert_true(panel.get_node_or_null(path) != null, "missing %s" % path)


func test_feed_button_presses_that_food_type() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	(panel.get_node("RaisePanel/FeedGrainButton") as Button).pressed.emit()
	assert_eq(panel.flow.raise.diet_points.get_points(DietPoints.FoodType.GRAIN), 10)
	assert_eq(panel.flow.raise.food_inventory.get_stock(DietPoints.FoodType.GRAIN), 2)


func test_feed_buttons_disabled_when_out_of_stock() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	var button := panel.get_node("RaisePanel/FeedMeatButton") as Button
	# Drain the starting stock of 3
	for i in 3:
		panel.feed_food(DietPoints.FoodType.MEAT)
	panel.refresh_raise()
	assert_eq(panel.flow.raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 0)
	assert_true(button.disabled, "the meat button must be disabled at zero stock")


func test_food_buttons_reenable_after_restock() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	for i in 3:
		panel.feed_food(DietPoints.FoodType.MEAT)
	panel.flow.raise.restock_food(DietPoints.FoodType.MEAT, 2)
	panel.refresh_raise()
	assert_false((panel.get_node("RaisePanel/FeedMeatButton") as Button).disabled)


func test_lean_indicator_hidden_when_no_clear_lead() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.feed_food(DietPoints.FoodType.MEAT)
	panel.feed_food(DietPoints.FoodType.FISH)
	panel.refresh_raise()
	assert_eq(panel.lean_text.text, "")


func test_lean_indicator_shows_when_one_food_dominates() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.feed_food(DietPoints.FoodType.MEAT)
	panel.feed_food(DietPoints.FoodType.MEAT)
	panel.feed_food(DietPoints.FoodType.MEAT)
	panel.refresh_raise()
	assert_true(panel.flow.raise.diet_points.has_clear_lead())
	assert_true(panel.lean_text.text != "", "a clear dominant diet must show a hint")


func test_reward_banner_hidden_before_any_win() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.refresh_raise()
	assert_false(panel.reward_panel.visible)


func test_reward_banner_shows_after_win_and_stock_can_be_claimed() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.flow.report_result(BattleEnums.Team.A)
	panel.refresh_raise()
	assert_true(panel.reward_panel.visible)
	var before: int = panel.flow.raise.food_inventory.get_stock(DietPoints.FoodType.MEAT)
	(panel.get_node("RaisePanel/RewardPanel/RewardMeatButton") as Button).pressed.emit()
	assert_eq(
		panel.flow.raise.food_inventory.get_stock(DietPoints.FoodType.MEAT),
		before + SliceFlow.REWARD_FOOD_AMOUNT
	)
	assert_false(panel.reward_panel.visible, "banner hides once the reward is claimed")


func test_food_buttons_are_wired_in_the_scene() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	(panel.get_node("RaisePanel/FeedFishButton") as Button).pressed.emit()
	assert_true(panel.raise_log_text.text.contains("eats happily"))
	assert_eq(panel.flow.raise.diet_points.get_points(DietPoints.FoodType.FISH), 10)
