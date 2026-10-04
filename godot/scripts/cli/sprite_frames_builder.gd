class_name SpriteFramesBuilder
extends RefCounted
## Assembles a SpriteFrames resource from a species art directory.
##
## Two layouts are supported, told apart by what manifest.json holds:
##
##  - Loose frames: one subdirectory per state (idle, walk, attack, hurt, ko)
##    holding frame-000.png, frame-001.png, ... This is the original art
##    pipeline and stays supported unchanged.
##  - Atlas: a `clips` array naming sub-rectangles of one or more page PNGs.
##    This is what the procedural generator emits. One page upload serves every
##    frame, so a 90-frame creature is a single texture rather than 90.
##
## Both go through the same entry point because the game mixes them: the
## existing art is loose and the generated art is atlas-backed.

const STATES := ["idle", "walk", "attack", "hurt", "ko"]
const DEFAULT_FPS := 24.0


## The parsed manifest for an art directory, or {} when there is none. Public so
## callers can read frame geometry and the baked scale without re-parsing JSON.
static func manifest(species_dir: String) -> Dictionary:
	return _read_manifest(species_dir + "/manifest.json")


static func build(species_dir: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if not DirAccess.dir_exists_absolute(species_dir):
		push_error("Sprite art directory '%s' is missing." % species_dir)
		return frames
	var manifest := _read_manifest(species_dir + "/manifest.json")
	if manifest.has("clips"):
		return _build_atlas(frames, species_dir, manifest)
	return _build_loose(frames, species_dir, manifest)


static func _read_manifest(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
	if parsed is Dictionary:
		return parsed
	push_error(
		(
			"Sprite manifest '%s' is not a JSON object; falling back to %d fps."
			% [path, int(DEFAULT_FPS)]
		)
	)
	return {}


static func _build_loose(
	frames: SpriteFrames, species_dir: String, manifest: Dictionary
) -> SpriteFrames:
	for state in STATES:
		var state_dir: String = species_dir + "/" + state
		var pngs := _sorted_frames(state_dir)
		if pngs.is_empty():
			continue
		if not frames.has_animation(state):
			frames.add_animation(state)
		var entry: Dictionary = manifest.get(state, {})
		frames.set_animation_speed(state, float(entry.get("fps", DEFAULT_FPS)))
		frames.set_animation_loop(state, bool(entry.get("loop", true)))
		for path in pngs:
			var tex := load(path)
			if tex != null:
				frames.add_frame(state, tex)
	return frames


static func _build_atlas(
	frames: SpriteFrames, species_dir: String, manifest: Dictionary
) -> SpriteFrames:
	var pages := {}
	var frame_width := float(manifest.get("frameWidth", 0))
	var frame_height := float(manifest.get("frameHeight", 0))
	for clip in manifest.get("clips", []):
		var state := String(clip.get("state", ""))
		var clip_frames: Array = clip.get("frames", [])
		if state == "" or clip_frames.is_empty():
			continue
		if not frames.has_animation(state):
			frames.add_animation(state)
		# Godot plays a frame for duration / speed, and an explicit duration already
		# carries the timing. Setting both runs the clip at duration/fps -- with 83 ms
		# frames and speed 12 that is 7 ms per frame, twelve times too fast. So a clip
		# that ships its own durations runs at speed 1.0, and only a clip without them
		# falls back to the manifest fps.
		var speed := 1.0
		if not _has_durations(clip_frames):
			speed = float(clip.get("fps", manifest.get("fps", DEFAULT_FPS)))
		frames.set_animation_speed(state, speed)
		frames.set_animation_loop(state, bool(clip.get("loop", false)))
		for entry in clip_frames:
			var page := _page_texture(pages, species_dir + "/" + String(entry.get("page", "")))
			if page == null:
				push_error("Atlas page missing for clip '%s' in '%s'." % [state, species_dir])
				continue
			var region := AtlasTexture.new()
			region.atlas = page
			# Four floats, not (x, y, size): Godot 4 has no three-argument Rect2 taking
			# a position and a size separately.
			region.region = Rect2(
				float(entry.get("x", 0)), float(entry.get("y", 0)), frame_width, frame_height
			)
			var duration := float(entry.get("durationMs", 0.0)) / 1000.0
			frames.add_frame(state, region, duration if duration > 0.0 else 1.0)
	return frames


static func _has_durations(clip_frames: Array) -> bool:
	for entry in clip_frames:
		if float(entry.get("durationMs", 0.0)) > 0.0:
			return true
	return false


static func _page_texture(pages: Dictionary, path: String) -> Texture2D:
	if pages.has(path):
		return pages[path]
	var tex: Texture2D = null
	if path.begins_with("res://"):
		# Imported resources must go through ResourceLoader: the source PNG is not
		# necessarily shipped in an export, only the imported texture is.
		tex = load(path)
	else:
		var img := Image.load_from_file(path)
		if img != null:
			tex = ImageTexture.create_from_image(img)
	pages[path] = tex
	return tex


static func _sorted_frames(state_dir: String) -> Array:
	var pngs := []
	if DirAccess.dir_exists_absolute(state_dir):
		for file in DirAccess.get_files_at(state_dir):
			if file.ends_with(".png"):
				pngs.append(state_dir + "/" + file)
	pngs.sort()
	return pngs
