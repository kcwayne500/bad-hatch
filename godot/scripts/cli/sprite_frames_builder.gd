class_name SpriteFramesBuilder
extends RefCounted
## Assembles a SpriteFrames resource from a species art directory: one
## animation per state subdirectory (idle, walk, attack, hurt, ko), with fps,
## frame count and loop semantics taken from the state entries in
## manifest.json. Frame images are named frame-000.png, frame-001.png, ...

const STATES := ["idle", "walk", "attack", "hurt", "ko"]


static func build(species_dir: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if not DirAccess.dir_exists_absolute(species_dir):
		push_error("Sprite art directory '%s' is missing." % species_dir)
		return frames
	var manifest_path := species_dir + "/manifest.json"
	var manifest: Dictionary = {}
	if FileAccess.file_exists(manifest_path):
		var parsed = JSON.parse_string(
			FileAccess.open(manifest_path, FileAccess.READ).get_as_text()
		)
		if parsed is Dictionary:
			manifest = parsed
		else:
			push_error(
				"Sprite manifest '%s' is not a JSON object; falling back to 24 fps." % manifest_path
			)
	for state in STATES:
		var state_dir: String = species_dir + "/" + state
		var pngs := _sorted_frames(state_dir)
		if pngs.is_empty():
			continue
		if not frames.has_animation(state):
			frames.add_animation(state)
		var entry: Dictionary = manifest.get(state, {})
		frames.set_animation_speed(state, float(entry.get("fps", 24.0)))
		frames.set_animation_loop(state, bool(entry.get("loop", true)))
		for path in pngs:
			var tex := load(path)
			if tex != null:
				frames.add_frame(state, tex)
	return frames


static func _sorted_frames(state_dir: String) -> Array:
	var pngs := []
	if DirAccess.dir_exists_absolute(state_dir):
		for file in DirAccess.get_files_at(state_dir):
			if file.ends_with(".png"):
				pngs.append(state_dir + "/" + file)
	pngs.sort()
	return pngs
