extends GdToolsTest
## The season hub and matchup screen (spec FR7/AC8): one cozy panel that shows
## round progress, stocks, the raised pet's diet form, and the next matchup
## card. Every label is driven by live SeasonFlow state — no mock data paths,
## because a hub that lies about the season is worse than no hub at all.


func _make_panel() -> SeasonHubPanel:
	var scene := load("res://scenes/season.tscn") as PackedScene
	var panel := scene.instantiate() as SeasonHubPanel
	add_child(panel)
	return panel


func test_start_game_creates_flow_and_shows_the_hub() -> void:
	var panel := _make_panel()
	panel.start_game("Pip")
	assert_not_null(panel.flow)
	assert_eq(panel.flow.raise.name, "Pip")
	assert_eq(panel.current_panel(), "hub")


func test_start_game_falls_back_to_default_name() -> void:
	var panel := _make_panel()
	panel.start_game("")
	assert_eq(panel.flow.raise.name, "Rusty")


func test_round_progress_labels_all_seven_rounds() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	assert_eq(panel.round_chip_count(), 7)
	assert_eq(panel.round_chip_state(0), "current", "round 1 is where a fresh run stands")
	for i in range(1, 7):
		assert_eq(panel.round_chip_state(i), "future")


func test_round_chips_mark_won_rounds_done() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.flow.report_result(BattleEnums.Team.A)
	panel.refresh_hub()
	assert_eq(panel.round_chip_state(0), "done")
	assert_eq(panel.round_chip_state(1), "current")


func test_round_header_shows_position_and_arena() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.refresh_hub()
	assert_eq(panel.round_text.text, "Round 1 of 7 — Backyard Meadow")


func test_stocks_label_tracks_the_flow() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.refresh_hub()
	assert_true(panel.stocks_text.text.contains("2"), "fresh run starts with 2 stocks")
	panel.flow.report_result(BattleEnums.Team.B)
	panel.refresh_hub()
	assert_true(panel.stocks_text.text.contains("1"), "a spent stock must be visible")


func test_matchup_card_names_the_solo_opponent() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.refresh_hub()
	var config: BattleConfig = panel.flow.next_battle()
	assert_true(
		panel.matchup_text.text.contains(config.team_b[0].name),
		"matchup must show the real seeded opponent, got: %s" % panel.matchup_text.text
	)
	assert_false(panel.matchup_text.text.contains("2v2"))


func test_matchup_card_lists_both_team_round_opponents() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.flow.round_index = 5
	panel.refresh_hub()
	var config: BattleConfig = panel.flow.next_battle()
	assert_eq(config.team_b.size(), 2)
	for pet in config.team_b:
		assert_true(
			panel.matchup_text.text.contains(pet.name),
			"missing %s in: %s" % [pet.name, panel.matchup_text.text]
		)
	assert_true(panel.matchup_text.text.contains("2v2"))


func test_matchup_arena_switches_for_team_rounds() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	assert_eq(SeasonHubPanel.arena_name_for_round(1), "Backyard Meadow")
	assert_eq(SeasonHubPanel.arena_name_for_round(4), "Backyard Meadow")
	assert_eq(SeasonHubPanel.arena_name_for_round(5), "Tournament Hall")
	assert_eq(SeasonHubPanel.arena_name_for_round(7), "Tournament Hall")


func test_matchup_reminds_the_player_of_remaining_stocks() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.refresh_hub()
	assert_true(
		panel.matchup_text.text.contains("Stocks: 2"),
		"the card must carry the stakes, got: %s" % panel.matchup_text.text
	)


func test_diet_summary_announces_form_and_stats() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.refresh_hub()
	assert_true(panel.form_text.text.contains("Rusty"), "got: %s" % panel.form_text.text)
	assert_true(panel.form_text.text.contains("HP 100"), "got: %s" % panel.form_text.text)


func test_diet_summary_shows_the_lean_hint_and_evolution() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	for i in 3:
		panel.feed_food(DietPoints.FoodType.MEAT)
	panel.refresh_hub()
	assert_true(panel.lean_text.text != "", "a dominant diet must show its hint")
	for i in RaiseState.EVOLUTION_INTERVAL:
		panel.flow.raise.advance_interval()
	panel.refresh_hub()
	assert_true(
		panel.lean_text.text.contains(panel.flow.raise.evolution_name),
		"got: %s" % panel.lean_text.text
	)


func test_feed_buttons_drive_the_real_inventory() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	(panel.get_node("HubPanel/HubBox/ActionRow/FeedMeatButton") as Button).pressed.emit()
	assert_eq(panel.flow.raise.diet_points.get_points(DietPoints.FoodType.MEAT), 10)
	assert_eq(panel.flow.raise.food_inventory.get_stock(DietPoints.FoodType.MEAT), 2)


func test_to_battle_starts_the_round_battle() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	var to_battle := (
		panel.get_node("HubPanel/HubBox/MatchupCard/MatchupBox/ToBattleButton") as Button
	)
	to_battle.pressed.emit()
	assert_eq(panel.current_panel(), "battle")
	assert_not_null(panel.battle)
	assert_eq(panel.last_config.seed, panel.flow.next_battle().seed)


func test_feed_buttons_disabled_when_out_of_stock() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	for i in 3:
		panel.feed_food(DietPoints.FoodType.MEAT)
	panel.refresh_hub()
	var button := panel.get_node("HubPanel/HubBox/ActionRow/FeedMeatButton") as Button
	assert_true(button.disabled, "the meat button must be disabled at zero stock")
