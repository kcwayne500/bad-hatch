class_name ArenaBackdrop
extends ParallaxBackground
## Painted parallax scenery for the demo arenas (spec FR7/AC9). Four depth
## bands (Sky/Far/Mid/Ground) are sliced offline from one coherent painted
## scene per arena (art/scripts/slice_arena_bands.py); the Ground band tops
## out on the battle line so creatures stand on the painted floor. Backdrops
## are ARENAS ONLY — creature art stays procedural.

const STAGE_MEADOW := "meadow"
const STAGE_HALL := "hall"
const BAND_NAMES: Array[String] = ["sky", "far", "mid", "ground"]
## Display names of the four depth layers, shallowest (sky) to deepest.
const LAYER_NAMES: Array[String] = ["Sky", "Far", "Mid", "Ground"]
## Band heights in the 648-tall viewport; the last one ends at 648.
const BAND_HEIGHTS: Array[int] = [230, 130, 100, 188]
## The sky barely drifts; the ground is locked to the battle line.
const MOTION_SCALES: Array[float] = [0.1, 0.3, 0.6, 1.0]
const ARENA_ROOT := "res://art/arenas/"
const VIEW_WIDTH := 1152.0
const GROUND_Y := 460.0  # keep in sync with PetArt.GROUND_Y

var current_stage := ""
var _sprites: Array[Sprite2D] = []


func _init() -> void:
	for i in BAND_NAMES.size():
		var layer := ParallaxLayer.new()
		layer.motion_scale = Vector2(MOTION_SCALES[i], 1.0)
		var sprite := Sprite2D.new()
		sprite.centered = false
		layer.add_child(sprite)
		add_child(layer)
		_sprites.append(sprite)


## Solo rounds (1-4) play in the meadow; team rounds (5-7) in the hall.
static func stage_for_round(round_index: int) -> String:
	var config := SeasonConfig.from_dict({})
	return STAGE_HALL if config.get_team_size_for_round(round_index) > 1 else STAGE_MEADOW


static func band_path(stage: String, band: String) -> String:
	return "%s%s/%s.png" % [ARENA_ROOT, stage, band]


func layer_names() -> Array[String]:
	return LAYER_NAMES.duplicate()


func layer_motion_scales() -> Array:
	return MOTION_SCALES.duplicate()


func layer_texture(index: int) -> Texture2D:
	return _sprites[index].texture


## Screen-space y of the battle line: the top edge of the Ground band.
func ground_top() -> float:
	return GROUND_Y


## Load a stage's four painted bands. Returns false (leaving the previous
## stage painted) when any band is missing, so a half-baked arena can never
## blank the screen.
func apply_stage(stage: String) -> bool:
	var textures: Array = []
	for band in BAND_NAMES:
		var path := band_path(stage, band)
		if not ResourceLoader.exists(path):
			return false
		textures.append(load(path))
	for i in textures.size():
		var sprite := _sprites[i]
		sprite.texture = textures[i]
		sprite.position = Vector2(0.0, _band_top(i))
	current_stage = stage
	return true


func _band_top(index: int) -> float:
	var top := 0.0
	for i in index:
		top += float(BAND_HEIGHTS[i])
	return top
