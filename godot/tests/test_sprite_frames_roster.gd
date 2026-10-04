extends GdToolsTest

## The baked creature roster: two species, each with a juvenile and the three
## diet-evolution branches.
##
## The atlas loader was proven against one hand-made fixture and one scratch bake
## during Phase 4. This pins the real shipped art instead, because the thing most
## likely to break is not the loader but the art drifting out of its contract: a
## renamed state, a clip that silently lost its frames, or a genome re-baked without
## the five clips the battle controller asks for. BattleController treats "ko" as
## terminal and the others as loops, so a swapped loop flag is a visible bug in
## game that no unit test elsewhere would catch.
##
## The roster itself is defined in tools/ppc/bake_roster.ps1 and is regenerated with
## it; these tests assume that script, not the PNGs, is the source of truth.

const ART_ROOT := "res://art/procedural/"
const STATES := ["idle", "walk", "attack", "hurt", "ko"]
const LOOPING := ["idle", "walk"]


## Everything under art/procedural, discovered rather than listed. A hardcoded
## list would let a new creature ship without ever being checked — the three
## ladder opponents were silently uncovered by these tests for exactly that
## reason until this became a directory walk. The directory IS the roster.
func _roster() -> Array[String]:
	var names: Array[String] = []
	var dir := DirAccess.open(ART_ROOT)
	if dir != null:
		for entry: String in dir.get_directories():
			names.append(entry)
	names.sort()
	return names


func test_every_roster_creature_loads_all_five_battle_states() -> void:
	for creature: String in _roster():
		var frames := SpriteFramesBuilder.build(ART_ROOT + creature)
		assert_true(frames != null, "%s produced no SpriteFrames" % creature)
		for state: String in STATES:
			assert_true(
				frames.has_animation(state),
				"%s is missing the '%s' state the battle controller plays" % [creature, state]
			)


func test_no_roster_creature_has_an_empty_state() -> void:
	for creature: String in _roster():
		var frames := SpriteFramesBuilder.build(ART_ROOT + creature)
		for state: String in STATES:
			assert_true(
				frames.get_frame_count(state) > 1,
				(
					"%s state '%s' has %d frame(s); a single frame reads as a freeze, not an animation"
					% [creature, state, frames.get_frame_count(state)]
				)
			)


func test_only_the_idle_and_walk_states_loop() -> void:
	for creature: String in _roster():
		var frames := SpriteFramesBuilder.build(ART_ROOT + creature)
		for state: String in STATES:
			var should_loop: bool = state in LOOPING
			assert_eq(
				frames.get_animation_loop(state),
				should_loop,
				"%s state '%s' loop flag is wrong" % [creature, state]
			)


func test_roster_frames_come_from_atlas_regions_not_loose_files() -> void:
	for creature: String in _roster():
		var frames := SpriteFramesBuilder.build(ART_ROOT + creature)
		for state: String in STATES:
			for index in frames.get_frame_count(state):
				var texture := frames.get_frame_texture(state, index)
				assert_true(
					texture is AtlasTexture,
					(
						"%s '%s' frame %d is a %s, not an atlas region"
						% [creature, state, index, texture]
					)
				)


func test_each_roster_creature_shares_one_atlas_page() -> void:
	# One page per creature keeps the draw call count down and is what the bake
	# produces; if a future bake spills to a second page this is the canary.
	for creature: String in _roster():
		var frames := SpriteFramesBuilder.build(ART_ROOT + creature)
		var first := (frames.get_frame_texture("idle", 0) as AtlasTexture).atlas
		assert_true(first != null, "%s idle frame has no atlas page" % creature)
		for state: String in STATES:
			var probe := frames.get_frame_texture(state, 0) as AtlasTexture
			assert_true(
				probe.atlas == first, "%s state '%s' came from a second page" % [creature, state]
			)


func test_roster_art_stays_far_under_the_size_ceiling() -> void:
	# The spec caps all eight creatures' committed art at 5 MB. Measured rather than
	# assumed, because a genome edit that widens a creature's crop could quietly
	# multiply page area.
	var total := 0
	for creature: String in _roster():
		var path := ART_ROOT + creature + "/"
		var dir := DirAccess.open(path)
		if dir == null:
			continue
		for file_name: String in dir.get_files():
			if file_name.ends_with(".png"):
				total += FileAccess.get_file_as_bytes(path + file_name).size()
	assert_true(total > 0, "no roster art was found")
	assert_true(
		total < 5 * 1024 * 1024, "roster art is %d KB, over the 5 MB spec ceiling" % (total / 1024)
	)


func test_every_creature_directory_ships_its_bake_inputs_and_outputs() -> void:
	# Spec AC5: each creature directory contains an atlas page, a manifest and
	# its committed genome JSON. Those three files are what make the art
	# regenerable and inspectable rather than a pile of PNGs.
	for creature: String in _roster():
		var path := ART_ROOT + creature + "/"
		assert_true(
			FileAccess.file_exists(path + "manifest.json"), "%s has no manifest.json" % creature
		)
		assert_true(
			FileAccess.file_exists(path + creature + ".genome.json"),
			"%s has no committed genome JSON" % creature
		)
		assert_true(
			FileAccess.file_exists(path + creature + "_0.png"), "%s has no atlas page" % creature
		)
