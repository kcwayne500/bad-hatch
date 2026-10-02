extends GdToolsTest
## Tests for SpriteFramesBuilder, which assembles SpriteFrames resources from
## the per-species art frame sequences + manifest.json.

const FOX_DIR := "res://art/Fox"


func test_build_creates_all_state_animations():
	var frames := SpriteFramesBuilder.build(FOX_DIR)
	for anim in ["idle", "walk", "attack", "hurt", "ko"]:
		assert_true(frames.has_animation(anim), "missing animation: %s" % anim)


func test_manifest_values_are_applied():
	var frames := SpriteFramesBuilder.build(FOX_DIR)
	assert_eq(frames.get_animation_speed("walk"), 24.0)
	assert_eq(frames.get_animation_loop("walk"), true)
	assert_eq(frames.get_frame_count("walk"), 13)
	assert_eq(frames.get_animation_loop("hurt"), false)
	assert_eq(frames.get_frame_count("hurt"), 22)
	assert_eq(frames.get_animation_loop("ko"), false)
	assert_eq(frames.get_frame_count("ko"), 28)
	assert_eq(frames.get_animation_loop("attack"), true)
	assert_eq(frames.get_frame_count("attack"), 20)
	assert_eq(frames.get_frame_count("idle"), 1)


func test_frames_have_textures():
	var frames := SpriteFramesBuilder.build(FOX_DIR)
	var tex := frames.get_frame_texture("walk", 0)
	assert_not_null(tex)
