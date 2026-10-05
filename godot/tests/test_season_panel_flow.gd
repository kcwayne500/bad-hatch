extends GdToolsTest
## The full season loop through the real panel (spec FR7, AC6/AC7/AC8):
## matchup -> battle -> 3-card draft (one-shot) -> next round -> run-end
## summary with champion/defeat treatment — and SliceFlow fully retired, with
## the season panel inheriting everything the slice panel used to guarantee
## (frame clamp, name fallback, no-op guards).


func _make_panel() -> SeasonHubPanel:
	var scene := load("res://scenes/season.tscn") as PackedScene
	var panel := scene.instantiate() as SeasonHubPanel
	add_child(panel)
	return panel


## Plays the current battle out through the panel's real tick path until the
## panel leaves the battle screen (draft, hub after a loss, or end).
func _play_out(panel: SeasonHubPanel) -> void:
	for i in 20000:
		panel.tick(1.0 / 30.0)
		if panel.current_panel() != "battle":
			return


func test_win_shows_three_draft_cards() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.begin_battle()
	_play_out(panel)
	assert_eq(panel.current_panel(), "draft", "a won round must offer its draft")
	assert_eq(panel.draft_card_count(), 3)


func test_draft_cards_describe_the_real_options() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.begin_battle()
	_play_out(panel)
	var texts := panel.draft_texts()
	assert_eq(texts.size(), 3)
	for text in texts:
		assert_true(text.begins_with("Option "), "got: %s" % text)
	# Option A is deterministic: two units of one food type.
	assert_true(texts[0].contains("+2 "), "got: %s" % texts[0])


func test_claim_is_one_shot_and_restocks_the_real_inventory() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.begin_battle()
	_play_out(panel)
	# Option A's food type is seed-chosen, so measure that food, not meat.
	var option: Array = panel.flow.reward_options()[0]
	var food: DietPoints.FoodType = option[0]["food"]
	var before := panel.flow.raise.food_inventory.get_stock(food)
	assert_true(panel.claim_draft(0), "the first claim must succeed")
	var after := panel.flow.raise.food_inventory.get_stock(food)
	assert_eq(after, before + option[0]["amount"], "claiming must restock the inventory")
	assert_false(panel.claim_draft(1), "a second claim on the same win must fail")
	assert_eq(
		panel.flow.raise.food_inventory.get_stock(food), after, "the draft must not double-pay"
	)
	assert_eq(panel.current_panel(), "hub")


# Solo rounds always scale opponents below the player (budget ends at 1.0),
# so a defeat cannot be forced through battle stats — it is forced through the
# outcome domain instead: _resolve_battle_outcome is the exact code tick()
# runs after a finished battle, called here with a known winner.
func test_defeat_returns_to_the_hub_while_stocks_last() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel._resolve_battle_outcome(BattleEnums.Team.B)
	assert_eq(panel.current_panel(), "hub", "a survivable defeat goes back to raising")
	assert_eq(panel.flow.stocks, 1)
	assert_true(panel.raise_log_text.text.contains("Defeat"), "got: %s" % panel.raise_log_text.text)


func test_run_end_summary_reports_the_run() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	for i in 3:
		panel._resolve_battle_outcome(BattleEnums.Team.B)
	assert_eq(panel.current_panel(), "end", "the third defeat must end the run")
	var summary := panel.summary_text.text
	assert_true(summary.contains("Rounds won: 0"), "got: %s" % summary)
	assert_true(summary.contains("Stocks left: 0"), "got: %s" % summary)
	assert_true(summary.contains("Stocks lost: 2"), "got: %s" % summary)
	assert_true(summary.contains("Final form:"), "got: %s" % summary)


func test_champion_summary_distinct_from_defeat() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	for i in 7:
		panel.flow.report_result(BattleEnums.Team.A)
	panel.refresh_hub()
	var summary := panel._summary_text()
	assert_true(summary.contains("CHAMPION"), "got: %s" % summary)
	assert_true(summary.contains("Rounds won: 7"), "got: %s" % summary)


func test_champion_skips_the_draft_and_goes_to_the_end() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.flow.round_index = 7
	panel.begin_battle()
	_play_out(panel)
	# Win, loss, or draw — the championship round must land on the end screen
	# with a summary, never on a draft (draws resolve as defeats).
	assert_eq(panel.current_panel(), "end")
	assert_true(panel.summary_text.text.length() > 0)


func test_long_frame_cannot_skip_a_battle() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.begin_battle()
	panel.tick(10.0)
	assert_false(panel.battle.finished, "a 10s frame must clamp to the step limit")
	assert_eq(panel.current_panel(), "battle")


func test_begin_battle_after_the_run_ends_is_a_noop() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	for i in 3:
		panel.flow.report_result(BattleEnums.Team.B)
	assert_true(panel.flow.season_over)
	panel.begin_battle()
	assert_null(panel.battle, "no battle may start for a finished run")


func test_retry_after_the_run_ends_starts_fresh() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	for i in 3:
		panel.flow.report_result(BattleEnums.Team.B)
	panel.retry()
	assert_eq(panel.flow.round_index, 1)
	assert_eq(panel.flow.stocks, 2)
	assert_false(panel.flow.season_over)
	assert_eq(panel.current_panel(), "hub")


func test_headless_playthrough_completes() -> void:
	var panel := _make_panel()
	var result := panel.run_headless_playthrough()
	assert_true(result.begins_with("OK"), "got: %s" % result)


func test_slice_flow_is_fully_retired() -> void:
	# FileAccess (not load()): loading a missing resource logs engine errors,
	# which would trip the runner's engine-error gate on a passing assertion.
	assert_false(
		FileAccess.file_exists("res://scripts/sim/slice_flow.gd"), "slice_flow.gd must be gone"
	)
	assert_false(
		FileAccess.file_exists("res://scenes/slice_flow.tscn"), "slice_flow.tscn must be gone"
	)
	assert_false(
		FileAccess.file_exists("res://scripts/client/slice_flow_panel.gd"),
		"the old panel must be gone"
	)
