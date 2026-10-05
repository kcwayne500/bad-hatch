extends GdToolsTest
## The in-battle HUD (spec FR7/AC8): every combatant gets a name + HP readout,
## the round is announced, and — because the sim is a free-movement arena — the
## sprites actually travel. A fight where the bars move but the pets stand
## still would contradict the deterministic sim the player is watching.


func _combatants() -> Array:
	return [
		{"id": 0, "name": "Rusty", "team": BattleEnums.Team.A, "max_hp": 100.0},
		{"id": 1, "name": "Rusty Mate", "team": BattleEnums.Team.A, "max_hp": 85.0},
		{"id": 2, "name": "Round 5 Challenger 1", "team": BattleEnums.Team.B, "max_hp": 90.0},
		{"id": 3, "name": "Round 5 Challenger 2", "team": BattleEnums.Team.B, "max_hp": 95.0},
	]


func _hud() -> BattleHud:
	var hud := BattleHud.new()
	add_child(hud)
	return hud


func test_one_row_per_combatant_with_names() -> void:
	var hud := _hud()
	hud.set_combatants(_combatants())
	assert_eq(hud.row_count(), 4)
	for i in 4:
		assert_eq(hud.row_name(i), _combatants()[i]["name"])


func test_rows_are_grouped_team_a_then_team_b() -> void:
	var hud := _hud()
	hud.set_combatants(_combatants())
	for i in 4:
		assert_eq(hud.row_team(i), _combatants()[i]["team"])


func test_set_hp_updates_the_matching_bar() -> void:
	var hud := _hud()
	hud.set_combatants(_combatants())
	hud.set_hp(2, 45.0, 90.0)
	assert_almost_eq(hud.row_hp(2), 0.5, 0.001, "challenger 1 at half health")
	assert_almost_eq(hud.row_hp(0), 1.0, 0.001, "untouched pets stay full")


func test_ko_pins_the_bar_at_zero() -> void:
	var hud := _hud()
	hud.set_combatants(_combatants())
	hud.set_hp(1, 0.0, 85.0)
	assert_almost_eq(hud.row_hp(1), 0.0, 0.001)


func test_round_indicator_reads_round_and_count() -> void:
	var hud := _hud()
	hud.set_round(5, 7)
	assert_eq(hud.round_text(), "Round 5 of 7")


func test_moved_events_map_to_move_commands() -> void:
	var events := [
		BattleEvents.MovedEvent.new(4, 1, Vector2(2.0, 3.0), Vector2(2.5, 3.0)),
	]
	var commands := BattleDirector.map(events)
	var moved := []
	for command in commands:
		if command is BattleDirector.MoveCommand:
			moved.append(command)
	assert_eq(moved.size(), 1)
	assert_eq(moved[0].pet, 1)
	assert_eq(moved[0].pos, Vector2(2.5, 3.0))
	assert_eq(moved[0].tick, 4)


func test_moved_events_still_play_the_walk_anim() -> void:
	var events := [
		BattleEvents.MovedEvent.new(4, 1, Vector2(2.0, 3.0), Vector2(2.5, 3.0)),
	]
	var commands := BattleDirector.map(events)
	var anims := []
	for command in commands:
		if command is BattleDirector.PlayAnimCommand:
			anims.append(command.anim)
	assert_has(anims, "walk")


func test_team_battle_spawns_one_sprite_per_combatant() -> void:
	var flow := _team_flow()
	var config := flow.next_battle()
	var battle := _setup_team_battle(config)
	assert_eq(battle.combatant_count(), 4)
	assert_eq(battle.hud.row_count(), 4)


func test_combatant_rows_carry_the_spawned_names() -> void:
	var flow := _team_flow()
	var config := flow.next_battle()
	var battle := _setup_team_battle(config)
	var expected: Array = []
	for pet in config.team_a:
		expected.append(pet.name)
	for pet in config.team_b:
		expected.append(pet.name)
	for i in expected.size():
		assert_eq(battle.hud.row_name(i), expected[i])


func test_sprites_travel_during_playback() -> void:
	var flow := _team_flow()
	var battle := _setup_team_battle(flow.next_battle())
	var start_positions := battle.combatant_positions()
	var advanced := false
	for i in 600:
		battle.advance(1.0 / 30.0)
		if battle.finished:
			break
	advanced = true
	assert_true(advanced)
	var moved_any := false
	var now := battle.combatant_positions()
	for i in start_positions.size():
		if start_positions[i].distance_to(now[i]) > 1.0:
			moved_any = true
	assert_true(moved_any, "at least one combatant must visibly travel")


func test_hud_bars_follow_the_battle() -> void:
	var flow := _team_flow()
	var battle := _setup_team_battle(flow.next_battle())
	for i in 600:
		battle.advance(1.0 / 30.0)
		if battle.finished:
			break
	assert_true(battle.finished, "the 2v2 bout must resolve")
	var damaged := 0
	for i in battle.hud.row_count():
		if battle.hud.row_hp(i) < 1.0:
			damaged += 1
	assert_true(damaged >= 2, "a real fight leaves more than one bar dented")


func test_round_indicator_is_wired_from_setup() -> void:
	var flow := _team_flow()
	var battle := _setup_team_battle(flow.next_battle(), 5)
	assert_eq(battle.round_text(), "Round 5 of 7")


func _team_flow() -> SeasonFlow:
	var flow := SeasonFlow.new(
		RaiseState.new(PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)), 20261006
	)
	flow.round_index = 5
	return flow


func _frames_for(config: BattleConfig) -> Array:
	var frames := []
	var dirs := [PetArt.player_dir(PetConfig.Species.HAMSTER, EvolutionBranch.Branch.NONE)]
	dirs.append(PetArt.player_dir(PetConfig.Species.HAMSTER, EvolutionBranch.Branch.NONE))
	for i in config.team_b.size():
		dirs.append(PetArt.season_opponent_dir(5, i))
	for dir in dirs:
		frames.append(SpriteFramesBuilder.build(dir))
	return frames


func _setup_team_battle(config: BattleConfig, round_index: int = 5) -> BattleController:
	var scene := load("res://scenes/battle.tscn") as PackedScene
	var battle := scene.instantiate() as BattleController
	add_child(battle)
	battle.setup_team(_frames_for(config), config, round_index, 7)
	return battle


func test_engaged_sprites_never_overlap_on_screen() -> void:
	var flow := SeasonFlow.new(
		RaiseState.new(PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)), 20261006
	)
	var battle := _setup_team_battle(flow.next_battle(), 1)
	for i in 600:
		battle.advance(1.0 / 30.0)
		if battle.finished:
			break
	var positions: Array = battle.combatant_positions()
	var needed: float = (
		battle.combatant_half_width(0)
		+ battle.combatant_half_width(1)
		+ BattleController.VISUAL_MARGIN
	)
	assert_true(
		absf(positions[1].x - positions[0].x) >= needed - 0.001,
		"two engaged pets must not overlap: gap must cover both sprite widths"
	)


func test_team_b_faces_toward_team_a() -> void:
	var flow := SeasonFlow.new(
		RaiseState.new(PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)), 20261006
	)
	var battle := _setup_team_battle(flow.next_battle(), 1)
	assert_false(battle.combatant_facing(0), "team A faces right (art default)")
	assert_true(battle.combatant_facing(1), "team B is flipped to face left")


func test_every_combatant_gets_a_team_ring() -> void:
	var flow := SeasonFlow.new(
		RaiseState.new(PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)), 20261006
	)
	var battle := _setup_team_battle(flow.next_battle(), 1)
	assert_eq(battle.combatant_ring_color(0), BattleController.RING_TEAM_A)
	assert_eq(battle.combatant_ring_color(1), BattleController.RING_TEAM_B)


func test_rings_follow_their_combatant_across_the_floor() -> void:
	var flow := SeasonFlow.new(
		RaiseState.new(PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)), 20261006
	)
	var battle := _setup_team_battle(flow.next_battle(), 1)
	for i in 300:
		battle.advance(1.0 / 30.0)
		if battle.finished:
			break
	var positions: Array = battle.combatant_positions()
	var rings: Array = battle.combatant_ring_positions()
	# The ring marks the pet's feet on the floor: it must sit under the sprite
	# (same x, at or below the sprite centre) and travel with it.
	assert_almost_eq(rings[0].x, positions[0].x, 0.5)
	assert_true(rings[0].y >= positions[0].y, "the ring sits under the sprite")


func test_depth_maps_world_y_down_the_floor() -> void:
	var flow := _team_flow()
	var battle := _setup_team_battle(flow.next_battle(), 5)
	var positions: Array = battle.combatant_positions()
	# Team A spans two depth lines (world y 2.33 vs 5.67); the bird's-eye view
	# must spread them far more than the old 80 px side-view strip did.
	assert_true(
		absf(positions[1].y - positions[0].y) > 80.0,
		"world depth must map to visible floor depth, not a flat strip"
	)


func test_the_battle_log_sits_in_a_framed_box_at_the_top() -> void:
	var flow := _team_flow()
	var battle := _setup_team_battle(flow.next_battle(), 5)
	assert_true(battle.log_label != null, "the battle scene must expose the log")
	assert_true(
		battle.log_label.get_global_rect().position.y < 120.0,
		"the framed log box belongs at the top, Digimon-style"
	)


func test_team_path_hides_the_legacy_side_ui() -> void:
	# The fixed-side Player/Enemy fixtures and the top log panel are legacy
	# slice-era presentation: the team path renders per-combatant sprites and
	# must not leave stale full-HP bars or a frozen log panel drawing over the
	# arena (review findings High-1/High-2).
	var flow := _team_flow()
	var battle := _setup_team_battle(flow.next_battle(), 5)
	for legacy_name in ["Player", "PlayerHp", "Enemy", "EnemyHp", "LogPanel"]:
		var legacy := battle.get_node(legacy_name) as Node
		assert_false(legacy.visible, "%s must be hidden on the team path" % legacy_name)
