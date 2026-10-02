extends GdToolsTest
## Tests for the BattleController presentation logic (slice Phase 4), ported
## from BattleController.cs: runs the sim to completion, maps the event stream
## to ViewCommands, replays them at 30 ticks/sec into sprite/HP-bar/log views.


func _make_controller() -> BattleController:
	var controller := BattleController.new()
	add_child(controller)
	var log_label := Label.new()
	controller.log_label = log_label
	return controller


func _make_side(sprite_frames: SpriteFrames) -> Array:
	var anim := AnimatedSprite2D.new()
	anim.sprite_frames = sprite_frames
	var hp_bar := ProgressBar.new()
	add_child(anim)
	add_child(hp_bar)
	return [anim, hp_bar]


func test_replay_finishes_with_winner_and_empty_hp_for_loser():
	var controller := _make_controller()
	var frames := SpriteFramesBuilder.build("res://art/Fox")
	var player := _make_side(frames)
	var enemy := _make_side(frames)

	var team_a: Array[PetConfig] = [
		PetConfig.new("Alpha", PetStats.new(100.0, 100.0, 15, 1.0, 0.5, 0.0, 0.0))
	]
	var team_b: Array[PetConfig] = [
		PetConfig.new("Beta", PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0))
	]
	var config := BattleConfig.new(23, ArenaBounds.new(20.0, 10.0), team_a, team_b)

	controller.begin(config)
	controller.register_sides_from_spawns(player[0], player[1], enemy[0], enemy[1])

	var guard := 0
	while not controller.finished and guard < 10000:
		controller.advance(1.0 / 30.0)
		guard += 1

	assert_true(controller.finished, "battle should finish")
	assert_eq(controller.winner, BattleEnums.Team.A)
	assert_eq(enemy[1].value, 0.0)
	# Ported C# semantics: the loser may land one same-tick hit before the KO
	# (pet snapshot is taken at loop start, matching C# Where()). The sim is
	# fully seeded, so that hit is worth exactly 10 damage — pin the number
	# instead of accepting any value inside a range.
	assert_eq(player[1].value, 90.0, "Beta lands exactly one 10-damage hit on tick 1")
	assert_true(controller.log_label.text.length() > 0, "log should show final message")


func test_playhead_gates_command_application():
	var controller := _make_controller()
	var frames := SpriteFramesBuilder.build("res://art/Fox")
	var player := _make_side(frames)
	var enemy := _make_side(frames)

	var team_a: Array[PetConfig] = [
		PetConfig.new("Alpha", PetStats.new(100.0, 100.0, 15, 1.0, 0.5, 0.0, 0.0))
	]
	var team_b: Array[PetConfig] = [
		PetConfig.new("Beta", PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0))
	]
	var config := BattleConfig.new(23, ArenaBounds.new(20.0, 10.0), team_a, team_b)

	controller.begin(config)
	controller.register_sides_from_spawns(player[0], player[1], enemy[0], enemy[1])

	# A single tick of playback should have applied the tick-0 spawn commands
	# (HP bars full) and the tick-1 MovedEvents (walk anim), nothing more:
	# battle not finished, no damage dealt yet.
	controller.advance(1.0 / 30.0)
	assert_false(controller.finished)
	assert_eq(player[1].value, player[1].max_value)
	assert_eq(enemy[1].value, enemy[1].max_value)
	assert_eq(player[0].animation, "walk")


func test_loser_plays_ko_anim_and_stays_down():
	var controller := _make_controller()
	var frames := SpriteFramesBuilder.build("res://art/Fox")
	var player := _make_side(frames)
	var enemy := _make_side(frames)

	var team_a: Array[PetConfig] = [
		PetConfig.new("Alpha", PetStats.new(100.0, 12.0, 15, 1.0, 0.5, 0.0, 0.0))
	]
	var team_b: Array[PetConfig] = [
		PetConfig.new("Beta", PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0))
	]
	var config := BattleConfig.new(99, ArenaBounds.new(20.0, 10.0), team_a, team_b)

	controller.begin(config)
	controller.register_sides_from_spawns(player[0], player[1], enemy[0], enemy[1])

	var guard := 0
	while not controller.finished and guard < 10000:
		controller.advance(1.0 / 30.0)
		guard += 1

	# The losing side should have played the ko one-shot at least once.
	assert_true(enemy[0].animation == "ko", "loser should end in ko anim")
	# ko is non-looping in every art manifest, so the engine fires
	# animation_finished once it plays out. A knockout is terminal: the
	# defeated pet must never stand back up.
	enemy[0].animation_finished.emit()
	assert_eq(enemy[0].animation, "ko", "a knocked-out pet must stay down")


func test_battle_scene_plays_through_named_nodes():
	var scene := load("res://scenes/battle.tscn") as PackedScene
	assert_not_null(scene)
	var controller := scene.instantiate() as BattleController
	assert_not_null(controller, "scene root should carry battle_controller.gd")
	add_child(controller)

	var player := controller.get_node("Player") as AnimatedSprite2D
	var player_hp := controller.get_node("PlayerHp") as ProgressBar
	var log_label := controller.get_node("Log") as Label
	assert_not_null(player)
	assert_not_null(player_hp)
	assert_not_null(log_label)

	var team_a: Array[PetConfig] = [
		PetConfig.new("Alpha", PetStats.new(100.0, 12.0, 15, 1.0, 0.5, 0.0, 0.0))
	]
	var team_b: Array[PetConfig] = [
		PetConfig.new("Beta", PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0))
	]
	var config := BattleConfig.new(99, ArenaBounds.new(20.0, 10.0), team_a, team_b)

	var frames := SpriteFramesBuilder.build("res://art/Fox")
	controller.setup(frames, frames, config)

	var guard := 0
	while not controller.finished and guard < 10000:
		controller.advance(1.0 / 30.0)
		guard += 1

	assert_true(controller.finished, "scene battle should finish")
	assert_eq(controller.get_node("EnemyHp").value, 0.0)
	assert_false(log_label.text.begins_with("Battle begins..."), "log should be updated")
