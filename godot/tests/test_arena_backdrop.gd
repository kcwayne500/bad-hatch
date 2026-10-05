extends GdToolsTest
## Arena presentation (spec FR7/AC9, Digimon-style restyle): battles render on
## a bird's-eye painted floor that fills the screen — one full-screen texture
## per arena, no sky or horizon. Each combatant stands on a code-drawn team
## ring, pets are placed by depth and z-sorted, and the battle log sits in a
## framed box at the top. Backdrops are ARENAS ONLY — creature art stays
## procedural (art provenance).


func _backdrop() -> ArenaBackdrop:
	var backdrop := ArenaBackdrop.new()
	add_child(backdrop)
	return backdrop


func _hamster_frames() -> SpriteFrames:
	return SpriteFramesBuilder.build(
		PetArt.player_dir(PetConfig.Species.HAMSTER, EvolutionBranch.Branch.NONE)
	)


func test_stage_for_round_maps_the_bracket() -> void:
	assert_eq(ArenaBackdrop.stage_for_round(1), ArenaBackdrop.STAGE_MEADOW)
	assert_eq(ArenaBackdrop.stage_for_round(4), ArenaBackdrop.STAGE_MEADOW)
	assert_eq(ArenaBackdrop.stage_for_round(5), ArenaBackdrop.STAGE_HALL)
	assert_eq(ArenaBackdrop.stage_for_round(7), ArenaBackdrop.STAGE_HALL)


func test_meadow_floor_exists_on_disk() -> void:
	assert_true(ResourceLoader.exists(ArenaBackdrop.floor_path("meadow")), "missing meadow floor")


func test_hall_floor_exists_on_disk() -> void:
	assert_true(ResourceLoader.exists(ArenaBackdrop.floor_path("hall")), "missing hall floor")


func test_apply_stage_loads_the_painted_floor() -> void:
	var backdrop := _backdrop()
	assert_true(backdrop.apply_stage("meadow"))
	assert_not_null(backdrop.floor_texture(), "the meadow floor must load")
	assert_eq(backdrop.current_stage, "meadow")
	assert_true(backdrop.apply_stage("hall"))
	assert_not_null(backdrop.floor_texture(), "the hall swap must repaint the floor")
	assert_eq(backdrop.current_stage, "hall")


func test_apply_stage_rejects_a_missing_floor() -> void:
	assert_false(_backdrop().apply_stage("volcano"))


func test_battle_scene_installs_and_retargets_the_backdrop() -> void:
	var scene := load("res://scenes/battle.tscn") as PackedScene
	var battle := scene.instantiate() as BattleController
	add_child(battle)
	assert_not_null(battle.arena_backdrop(), "the battle scene must carry the backdrop")
	var flow := SeasonFlow.new(
		RaiseState.new(PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)), 20261006
	)
	(
		battle
		. setup_team(
			[
				_hamster_frames(),
				SpriteFramesBuilder.build(PetArt.season_opponent_dir(1, 0)),
			],
			flow.next_battle(),
			1,
			7
		)
	)
	assert_eq(battle.arena_backdrop().current_stage, "meadow", "a solo round plays in the meadow")
	flow.round_index = 5
	(
		battle
		. setup_team(
			[
				_hamster_frames(),
				_hamster_frames(),
				SpriteFramesBuilder.build(PetArt.season_opponent_dir(5, 0)),
				SpriteFramesBuilder.build(PetArt.season_opponent_dir(5, 1)),
			],
			flow.next_battle(),
			5,
			7
		)
	)
	assert_eq(battle.arena_backdrop().current_stage, "hall", "the 2v2 rounds play in the hall")
