extends GdToolsTest
## Phase 6 art lookup: the raised pet and the ladder opponents resolve to real
## procedural art directories, the in-engine scale comes from the SPECIES rather
## than the creature, and sprites land feet-down on one shared ground line.

const TARGET := PetArt.TARGET_HEIGHT
const GROUND := PetArt.GROUND_Y


func test_unevolved_pets_use_their_species_juvenile() -> void:
	assert_eq(
		PetArt.player_dir(PetConfig.Species.HAMSTER, EvolutionBranch.Branch.NONE),
		PetArt.ROOT + "HamsterJuvenile"
	)
	assert_eq(
		PetArt.player_dir(PetConfig.Species.FOX, EvolutionBranch.Branch.NONE),
		PetArt.ROOT + "FoxJuvenile"
	)


func test_an_evolved_branch_picks_its_own_directory() -> void:
	assert_eq(
		PetArt.player_dir(PetConfig.Species.HAMSTER, EvolutionBranch.Branch.POWER),
		PetArt.ROOT + "HamsterBrawler"
	)
	assert_eq(
		PetArt.player_dir(PetConfig.Species.HAMSTER, EvolutionBranch.Branch.SPEED),
		PetArt.ROOT + "HamsterZoomer"
	)
	assert_eq(
		PetArt.player_dir(PetConfig.Species.HAMSTER, EvolutionBranch.Branch.TANK),
		PetArt.ROOT + "HamsterArmoredBall"
	)
	assert_eq(
		PetArt.player_dir(PetConfig.Species.FOX, EvolutionBranch.Branch.POWER),
		PetArt.ROOT + "FoxFeral"
	)
	assert_eq(
		PetArt.player_dir(PetConfig.Species.FOX, EvolutionBranch.Branch.SPEED),
		PetArt.ROOT + "FoxSwiftpaw"
	)
	assert_eq(
		PetArt.player_dir(PetConfig.Species.FOX, EvolutionBranch.Branch.TANK),
		PetArt.ROOT + "FoxBristlecoat"
	)


func test_every_directory_the_tables_name_actually_exists() -> void:
	# A typo here would fall back to a missing texture at runtime, which is far
	# harder to notice in game than a failing test is now.
	var dirs: Array = [
		PetArt.JUVENILE[PetConfig.Species.FOX],
		PetArt.JUVENILE[PetConfig.Species.HAMSTER],
	]
	for species: int in PetArt.BRANCHES:
		for branch: int in PetArt.BRANCHES[species]:
			dirs.append(PetArt.BRANCHES[species][branch])
	for opponent: String in PetArt.OPPONENTS:
		dirs.append(opponent)
	for dir: String in dirs:
		assert_true(DirAccess.dir_exists_absolute(PetArt.ROOT + dir), "missing " + dir)


func test_opponents_map_to_the_species_their_scale_comes_from() -> void:
	assert_eq(PetArt.opponent_species("Nibbles"), PetConfig.Species.HAMSTER)
	assert_eq(PetArt.opponent_species("Frost"), PetConfig.Species.FOX)
	assert_eq(PetArt.opponent_species("Champion"), PetConfig.Species.FOX)


func test_species_scale_is_derived_from_the_juvenile_frame_height() -> void:
	for species: int in PetArt.JUVENILE:
		var dir: String = PetArt.ROOT + PetArt.JUVENILE[species]
		var h := float(SpriteFramesBuilder.manifest(dir).get("frameHeight", 1))
		var s := PetArt.species_scale(species)
		assert_true(s >= 1, "scale must be at least one whole multiple")
		assert_true(float(s) * h >= TARGET, "scale must reach the target height")
		assert_true(float(s) * h < TARGET + h, "scale must not overshoot by a whole frame")


func test_the_two_species_do_not_resolve_to_the_same_scale() -> void:
	# The hamster's frame is shorter than the fox's, so one target height gives
	# each species its own multiplier. If these ever come out equal the
	# per-species rule has quietly become a per-creature one.
	assert_true(
		(
			PetArt.species_scale(PetConfig.Species.FOX)
			!= PetArt.species_scale(PetConfig.Species.HAMSTER)
		),
		(
			"fox %d, hamster %d"
			% [
				PetArt.species_scale(PetConfig.Species.FOX),
				PetArt.species_scale(PetConfig.Species.HAMSTER)
			]
		)
	)


func test_the_ground_point_lands_on_the_ground_line_at_the_species_scale() -> void:
	# The manifest's originY is the generator's ground point, NOT the frame
	# bottom: the shared crop extends below the standing feet because the Down
	# clip's lying pose widens the union. The juvenile and the tank share the
	# fox scale but have different frame heights AND different origins, so this
	# only passes if the offset reads each creature's own geometry.
	var juvenile := PetArt.ROOT + "FoxJuvenile"
	var tank := PetArt.ROOT + "FoxBristlecoat"
	var s := PetArt.species_scale(PetConfig.Species.FOX)
	var mj := SpriteFramesBuilder.manifest(juvenile)
	var mt := SpriteFramesBuilder.manifest(tank)
	var hj := float(mj.get("frameHeight", 1))
	var ht := float(mt.get("frameHeight", 1))
	var oj := float(mj.get("originY", hj))
	var ot := float(mt.get("originY", ht))
	assert_true(ht != hj, "the branches must differ in height for this to mean anything")
	# Top edge + origin rows = the ground line, for both creatures.
	assert_almost_eq(PetArt.ground_offset(juvenile, s) - hj * s / 2.0 + oj * s, GROUND, 0.01)
	assert_almost_eq(PetArt.ground_offset(tank, s) - ht * s / 2.0 + ot * s, GROUND, 0.01)
	# Regression pin on the reviewed bug: with real manifests originY is well
	# above the frame bottom, so the correct offset must differ from anchoring
	# the frame bottom -- if these ever come out equal, originY is being
	# ignored again.
	assert_true(
		PetArt.ground_offset(juvenile, s) != GROUND - hj * s / 2.0,
		"ground_offset must anchor the origin row, not the frame bottom"
	)
