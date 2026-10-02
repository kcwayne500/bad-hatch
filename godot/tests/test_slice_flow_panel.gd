extends GdToolsTest
## Tests for the playable-slice flow panel (SliceFlowPanel port), which owns
## the raise phase inline: Name → Raise → Battle → End, feeding/training
## between ladder battles, headless playthrough, and the exhausted-ladder
## state left behind once the final rung is won.


func _make_raise_panel() -> SliceFlowPanel:
	var scene := load("res://scenes/slice_flow.tscn") as PackedScene
	var panel := scene.instantiate() as SliceFlowPanel
	add_child(panel)
	return panel


func test_panel_paints_hunger_energy_day():
	var raise := _make_raise_panel()
	raise.start_game("Rusty")
	raise.refresh_raise()
	assert_eq(raise.hunger_text.text, "Hunger 70/100")
	assert_eq(raise.energy_text.text, "Energy 100/100")
	assert_true(raise.day_text.text.begins_with("Day 1"))


func test_feed_and_train_update_logs_and_state():
	var raise := _make_raise_panel()
	raise.start_game("Rusty")
	raise.feed_food(DietPoints.FoodType.MEAT)
	assert_true(raise.raise_log_text.text.contains("eats happily"))
	raise.train()
	assert_true(raise.raise_log_text.text.contains("Training pays off"))
	assert_eq(raise.flow.raise.bonus_power, RaiseState.POWER_PER_TRAIN)


func test_start_game_falls_back_to_default_name():
	var panel := _make_raise_panel()
	panel.start_game("")
	assert_eq(panel.flow.raise.name, "Rusty")
	assert_eq(panel.current_panel(), "raise")


func test_buttons_are_wired_to_the_panel():
	var panel := _make_raise_panel()
	var name_input := panel.get_node("NamePanel/NameInput") as LineEdit
	name_input.text = "Pip"
	(panel.get_node("NamePanel/StartButton") as Button).pressed.emit()
	assert_eq(panel.flow.raise.name, "Pip")
	(panel.get_node("RaisePanel/FeedMeatButton") as Button).pressed.emit()
	assert_true(panel.raise_log_text.text.contains("eats happily"))
	(panel.get_node("RaisePanel/BattleButton") as Button).pressed.emit()
	assert_eq(panel.current_panel(), "battle")
	(panel.get_node("EndPanel/RetryButton") as Button).pressed.emit()
	assert_eq(panel.current_panel(), "raise")


func test_ladder_battle_wins_advance_to_next_rung():
	var panel := _make_raise_panel()
	panel.start_game("Rusty")
	while panel.flow.raise.train():
		pass
	panel.begin_battle()
	var guard := 0
	while not panel.battle.finished and guard < 10000:
		panel.tick(1.0 / 30.0)
		guard += 1
	assert_true(panel.battle.finished)
	assert_eq(panel.flow.battle_index, 1)
	assert_eq(panel.current_panel(), "raise")


func test_headless_playthrough_reaches_champion():
	var panel := _make_raise_panel()
	var result := panel.run_headless_playthrough()
	assert_true(result.begins_with("OK:"), "playthrough failed: %s" % result)
	assert_true(panel.flow.slice_complete)
	assert_eq(panel.current_panel(), "end")
	assert_true(panel.end_text.text.contains("champion of the ladder"))


func test_defeat_shows_end_panel_with_retry():
	var panel := _make_raise_panel()
	# A deliberately weak pet: slower, weaker, and low HP — cannot beat rung 1.
	panel.flow = SliceFlow.new(PetStats.new(20.0, 1.0, 30, 0.2, 0.5, 0.0, 0.0), "Tiny")
	panel.refresh_raise()
	panel.begin_battle()
	var guard := 0
	while not panel.battle.finished and guard < 10000:
		panel.tick(1.0 / 30.0)
		guard += 1
	assert_eq(panel.current_panel(), "end")
	assert_true(panel.end_text.text.contains("Defeat"))
	panel.retry()
	assert_eq(panel.current_panel(), "raise")
	assert_eq(panel.end_text.text, "")


func test_retry_after_champion_starts_a_fresh_run():
	var panel := _make_raise_panel()
	assert_true(panel.run_headless_playthrough().begins_with("OK:"))
	assert_true(panel.flow.slice_complete)
	# The ladder has no fourth rung: retrying must not walk off the end of it.
	panel.retry()
	assert_eq(panel.current_panel(), "raise")
	assert_false(panel.flow.slice_complete)
	assert_eq(panel.flow.battle_index, 0)


func test_begin_battle_after_champion_is_a_no_op():
	var panel := _make_raise_panel()
	panel.run_headless_playthrough()
	var finished_battle := panel.battle
	panel.begin_battle()
	assert_true(
		panel.battle == finished_battle, "no new opponent is created once the ladder is won"
	)
	assert_eq(panel.current_panel(), "end", "the champion screen stays up")


func test_long_frame_does_not_fast_forward_the_whole_battle():
	var panel := _make_raise_panel()
	panel.start_game("Rusty")
	panel.begin_battle()
	# A hitching frame must be clamped: the player has to be able to read the
	# fight, so one 10-second frame cannot resolve a 4-second battle.
	panel.tick(10.0)
	assert_false(panel.battle.finished)
