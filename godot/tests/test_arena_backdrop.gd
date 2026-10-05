extends GdToolsTest
## Arena backdrops (spec FR7/AC9): AI-painted parallax scenery for the two
## demo arenas. The backdrop is a ParallaxBackground with four depth layers
## (Sky/Far/Mid/Ground) sliced from one coherent painted scene, and the
## Ground layer's top edge is the battle line the creatures stand on.
## Backdrops are ARENAS ONLY — creature art stays procedural (art provenance).


func _backdrop() -> ArenaBackdrop:
	var backdrop := ArenaBackdrop.new()
	add_child(backdrop)
	return backdrop


func _hamster_frames() -> SpriteFrames:
	return SpriteFramesBuilder.build(
		PetArt.player_dir(PetConfig.Species.HAMSTER, EvolutionBranch.Branch.NONE)
	)


func test_four_parallax_layers_named() -> void:
	assert_eq(_backdrop().layer_names(), ["Sky", "Far", "Mid", "Ground"])


func test_layers_deepen_toward_the_ground() -> void:
	var scales: Array = _backdrop().layer_motion_scales()
	assert_eq(scales.size(), 4)
	for i in 3:
		assert_true(scales[i] <= scales[i + 1], "the sky must move least, the ground most")


func test_stage_for_round_maps_the_bracket() -> void:
	assert_eq(ArenaBackdrop.stage_for_round(1), ArenaBackdrop.STAGE_MEADOW)
	assert_eq(ArenaBackdrop.stage_for_round(4), ArenaBackdrop.STAGE_MEADOW)
	assert_eq(ArenaBackdrop.stage_for_round(5), ArenaBackdrop.STAGE_HALL)
	assert_eq(ArenaBackdrop.stage_for_round(7), ArenaBackdrop.STAGE_HALL)


func test_meadow_bands_exist_on_disk() -> void:
	for band in ["sky", "far", "mid", "ground"]:
		assert_true(
			ResourceLoader.exists(ArenaBackdrop.band_path("meadow", band)),
			"missing meadow band: %s" % band
		)


func test_hall_bands_exist_on_disk() -> void:
	for band in ["sky", "far", "mid", "ground"]:
		assert_true(
			ResourceLoader.exists(ArenaBackdrop.band_path("hall", band)),
			"missing hall band: %s" % band
		)


func test_apply_stage_loads_the_painted_layers() -> void:
	var backdrop := _backdrop()
	assert_true(backdrop.apply_stage("meadow"))
	for i in 4:
		assert_not_null(backdrop.layer_texture(i), "layer %d has no texture" % i)
	assert_true(backdrop.apply_stage("hall"))
	assert_not_null(backdrop.layer_texture(0), "the hall swap must repaint the sky")


func test_ground_band_tops_out_on_the_battle_line() -> void:
	var backdrop := _backdrop()
	backdrop.apply_stage("meadow")
	assert_almost_eq(backdrop.ground_top(), PetArt.GROUND_Y, 8.0)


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
