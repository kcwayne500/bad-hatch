extends GdToolsTest
## Tests for the atlas layout of SpriteFramesBuilder.
##
## The procedurally generated art ships as one atlas page plus a manifest that
## names sub-rectangles, rather than as a directory of loose frame files. Both
## layouts have to work from the same entry point, because the existing ComfyUI
## art is still loose PNGs and is not going anywhere.
##
## The fixture atlas is generated at runtime rather than committed: the builder
## only ever needs pixel rectangles, and building it in the test keeps this file
## free of a binary that nobody can review in a diff.

const FIXTURE_DIR := "user://test_atlas"
const ATLAS_PNG := FIXTURE_DIR + "/atlas_0.png"
const ATLAS_JSON := FIXTURE_DIR + "/manifest.json"
const CELL := 10
const COLS := 3
const ROWS := 2
const CELLS := COLS * ROWS


func _make_atlas_fixture() -> void:
	DirAccess.make_dir_recursive_absolute(FIXTURE_DIR)
	var img := Image.create(CELL * COLS, CELL * ROWS, false, Image.FORMAT_RGBA8)
	# Distinct opaque colours so a wrong sub-rectangle is visible in the pixels,
	# not just in the numbers.
	for i in CELLS:
		img.fill_rect(Rect2i((i % COLS) * CELL, (i / COLS) * CELL, CELL, CELL), _cell_color(i))
	img.save_png(ATLAS_PNG)
	var frame := {
		"x": 0,
		"y": 0,
		"page": "atlas_0.png",
		"durationMs": 83,
	}
	var manifest := {
		"name": "Fixture",
		"family": "quadruped",
		"frameWidth": CELL,
		"frameHeight": CELL,
		"fps": 12,
		"pages": ["atlas_0.png"],
		"clips":
		[
			{
				"state": "idle",
				"clip": "Idle",
				"direction": 0,
				"fps": 12,
				"loop": true,
				"frames": [_frame_at(0), _frame_at(1), _frame_at(2)],
			},
			{
				"state": "hurt",
				"clip": "Hit",
				"direction": 0,
				"fps": 12,
				"loop": false,
				"frames": [_frame_at(3), _frame_at(4), _frame_at(5)],
			},
			{
				# No durationMs on any frame: this is the clip that has to fall back to
				# the manifest fps for its timing.
				"state": "ko",
				"clip": "Down",
				"direction": 0,
				"fps": 8,
				"loop": false,
				"frames": [_bare_frame_at(0), _bare_frame_at(1)],
			},
		],
	}
	var file := FileAccess.open(ATLAS_JSON, FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest))
	file.close()


func _frame_at(index: int) -> Dictionary:
	return {
		"x": (index % COLS) * CELL,
		"y": (index / COLS) * CELL,
		"page": "atlas_0.png",
		"durationMs": 83,
	}


func _bare_frame_at(index: int) -> Dictionary:
	return {"x": (index % COLS) * CELL, "y": (index / COLS) * CELL, "page": "atlas_0.png"}


func _cell_color(index: int) -> Color:
	var hue := float(index) / float(CELLS)
	return Color.from_hsv(hue, 0.8, 0.9)


func test_atlas_manifest_produces_one_animation_per_clip():
	_make_atlas_fixture()
	var frames := SpriteFramesBuilder.build(FIXTURE_DIR)
	assert_true(frames.has_animation("idle"), "missing idle")
	assert_true(frames.has_animation("hurt"), "missing hurt")


func test_atlas_frame_counts_come_from_the_manifest():
	_make_atlas_fixture()
	var frames := SpriteFramesBuilder.build(FIXTURE_DIR)
	assert_eq(frames.get_frame_count("idle"), 3)
	assert_eq(frames.get_frame_count("hurt"), 3)


func test_atlas_clip_loop_flag_is_applied():
	_make_atlas_fixture()
	var frames := SpriteFramesBuilder.build(FIXTURE_DIR)
	assert_eq(frames.get_animation_loop("idle"), true)
	assert_eq(frames.get_animation_loop("hurt"), false)


func test_atlas_frames_are_sub_rectangles_of_the_page():
	_make_atlas_fixture()
	var frames := SpriteFramesBuilder.build(FIXTURE_DIR)
	var tex := frames.get_frame_texture("idle", 1) as AtlasTexture
	assert_not_null(tex, "expected an AtlasTexture, got a per-frame texture")
	assert_eq(tex.region.size, Vector2(CELL, CELL))
	assert_eq(tex.region.position, Vector2(CELL, 0))


func test_atlas_frames_all_share_one_page_texture():
	_make_atlas_fixture()
	var frames := SpriteFramesBuilder.build(FIXTURE_DIR)
	var page := (frames.get_frame_texture("idle", 0) as AtlasTexture).atlas
	assert_not_null(page)
	for i in [1, 2]:
		# The page texture instance is shared, not merely equal: one upload per
		# page is the whole reason for baking an atlas instead of loose files. The
		# AtlasTexture regions themselves are deliberately distinct objects, so
		# this compares what they point at, not them.
		var tex := frames.get_frame_texture("idle", i) as AtlasTexture
		assert_true(tex.atlas == page, "frame %d reloaded the page" % i)


func test_atlas_per_frame_duration_is_honoured():
	_make_atlas_fixture()
	var frames := SpriteFramesBuilder.build(FIXTURE_DIR)
	# Frame durations are stored as 32-bit floats, so 83 ms does not come back as
	# exactly 0.083.
	assert_almost_eq(frames.get_frame_duration("idle", 0), 0.083, 0.0001)


func test_atlas_clip_with_durations_runs_at_speed_one():
	# Godot divides the per-frame duration by the animation speed. An explicit
	# 83 ms duration already IS the timing, so leaving speed at the manifest's 12
	# would play the clip at 7 ms per frame. This test exists to stop that coming
	# back: it is the exact bug that shipped in the first implementation.
	_make_atlas_fixture()
	var frames := SpriteFramesBuilder.build(FIXTURE_DIR)
	assert_eq(frames.get_animation_speed("idle"), 1.0)


func test_atlas_clip_without_durations_falls_back_to_manifest_fps():
	_make_atlas_fixture()
	var frames := SpriteFramesBuilder.build(FIXTURE_DIR)
	assert_eq(frames.get_animation_speed("ko"), 8.0)


func test_loose_png_directory_still_builds_as_before():
	var frames := SpriteFramesBuilder.build("res://art/Fox")
	assert_eq(frames.get_frame_count("walk"), 13)
	var tex := frames.get_frame_texture("walk", 0)
	assert_not_null(tex)
	assert_false(tex is AtlasTexture, "loose art must not be turned into atlas regions")
