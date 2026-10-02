extends GdToolsTest
## The battle screen names the form the pet is fighting as and shows the three
## stats the diet branch actually moves (spec FR5/FR6). Before evolution it
## reads as the plain pet; after, the contrast with the evolved name is the
## payoff for the diet the player chose.


func _make_panel() -> SliceFlowPanel:
	var scene := load("res://scenes/slice_flow.tscn") as PackedScene
	var panel := scene.instantiate() as SliceFlowPanel
	add_child(panel)
	return panel


func _evolve_to_meat_branch(panel: SliceFlowPanel) -> void:
	# Three meat feeds is all the starting stock allows, and a clean single-food
	# diet is exactly what should resolve to the species' natural lean (POWER).
	for i in 3:
		panel.flow.raise.feed(DietPoints.FoodType.MEAT)
	for i in RaiseState.EVOLUTION_INTERVAL:
		panel.flow.raise.advance_interval()


func test_form_label_exists_and_is_blank_before_a_battle() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	assert_true(panel.form_text != null, "the battle screen needs a form label")
	assert_eq(panel.form_text.text, "", "nothing to announce until the fight starts")


func test_form_label_shows_plain_pet_name_before_evolution() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.begin_battle()
	var text: String = panel.form_text.text
	assert_true(text.contains("Rusty"), "got: %s" % text)
	assert_false(text.contains("Feral"), "not evolved yet, so no branch name")
	assert_true(text.contains("HP 100"), "got: %s" % text)
	assert_true(text.contains("ATK 10"), "got: %s" % text)


func test_form_label_shows_evolved_name_and_branch_stats() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	_evolve_to_meat_branch(panel)
	panel.begin_battle()
	var text: String = panel.form_text.text
	assert_true(text.contains("Brawler Hamster"), "got: %s" % text)
	# POWER branch: attack x1.3, move speed x0.9 on the untrained base.
	assert_true(text.contains("ATK 13"), "got: %s" % text)
	assert_true(text.contains("SPD 0.90"), "got: %s" % text)
	assert_true(text.contains("HP 100"), "the POWER branch leaves HP alone")


func test_form_label_reflects_training_on_top_of_the_branch() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	for i in 2:
		panel.flow.raise.train()
	_evolve_to_meat_branch(panel)
	panel.begin_battle()
	# Trained first (+5 per session, +10 total), then the branch multiplies it.
	assert_true(panel.form_text.text.contains("ATK 26"), "got: %s" % panel.form_text.text)


func test_form_label_is_rewritten_for_each_new_battle() -> void:
	var panel := _make_panel()
	panel.start_game("Rusty")
	panel.begin_battle()
	var first: String = panel.form_text.text
	_evolve_to_meat_branch(panel)
	panel.begin_battle()
	assert_ne(panel.form_text.text, first, "the second fight must announce the new form")
