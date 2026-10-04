extends GdToolsTest
## Tests the atlas loader against real generator output rather than a fixture.
##
## The synthetic fixture in test_sprite_frames_atlas.gd proves the builder
## understands the manifest *shape*. This file proves the generator actually
## emits that shape, and it is where both sides get pinned together: a change to
## the C# bake that renames a state or drops a field fails here.
##
## The art in res://art/PpcQuadruped is baked from the pinned generator and
## genome, so the expected frame count is exact rather than approximate.

const BAKED_DIR := "res://art/PpcQuadruped"
const BATTLE_STATES := ["idle", "walk", "attack", "hurt", "ko"]
const TOTAL_FRAMES := 88


func _frames() -> SpriteFrames:
	return SpriteFramesBuilder.build(BAKED_DIR)


func test_baked_creature_has_every_state_the_game_plays():
	var frames := _frames()
	for state in BATTLE_STATES:
		assert_true(frames.has_animation(state), "missing state: %s" % state)


func test_baked_manifest_names_the_knockout_clip_ko():
	# The exporter's clip is called Down and the manifest's state was "down",
	# while BattleController plays "ko". A clip named "down" loads cleanly and
	# then never plays, which is the worst kind of bug to notice.
	var frames := _frames()
	assert_false(frames.has_animation("down"), "state must be 'ko', not 'down'")


func test_baked_frame_counts_sum_to_the_pinned_total():
	var frames := _frames()
	var total := 0
	for state in BATTLE_STATES:
		total += frames.get_frame_count(state)
	assert_eq(total, TOTAL_FRAMES)


func test_baked_frames_are_atlas_regions_of_one_page():
	var frames := _frames()
	var page := (frames.get_frame_texture("idle", 0) as AtlasTexture).atlas
	assert_not_null(page)
	var region := (frames.get_frame_texture("idle", 0) as AtlasTexture).region
	assert_true(region.size.x > 1.0 and region.size.y > 1.0, "empty region")
	for state in BATTLE_STATES:
		var tex := frames.get_frame_texture(state, 0)
		assert_true(tex is AtlasTexture, "%s is not an atlas region" % state)
		assert_true((tex as AtlasTexture).atlas == page, "%s reloaded the page" % state)


func test_baked_clips_carry_real_durations_at_speed_one():
	# 12 fps is 83 ms. A duration of exactly 1.0 would mean the per-frame
	# durations were dropped and the clip falls back to speed.
	var frames := _frames()
	for state in BATTLE_STATES:
		var duration := frames.get_frame_duration(state, 0)
		assert_almost_eq(duration, 0.083, 0.002, "%s duration" % state)
		assert_eq(frames.get_animation_speed(state), 1.0, "%s speed" % state)


func test_baked_loop_flags_match_how_the_game_plays_each_state():
	# Idle and walk cycle; attack, hurt and ko are terminal one-shots.
	var frames := _frames()
	assert_eq(frames.get_animation_loop("idle"), true)
	assert_eq(frames.get_animation_loop("walk"), true)
	assert_eq(frames.get_animation_loop("attack"), false)
	assert_eq(frames.get_animation_loop("hurt"), false)
	assert_eq(frames.get_animation_loop("ko"), false)
