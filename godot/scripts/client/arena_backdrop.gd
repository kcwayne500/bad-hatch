class_name ArenaBackdrop
extends Sprite2D
## Bird's-eye painted floor for the demo arenas (spec FR7/AC9, Digimon-style
## restyle): one full-screen top-down texture per arena — no sky, no horizon.
## Combatants stand anywhere on it, placed by depth and z-sorted by the battle
## controller; each combatant draws its own team ring. Backdrops are ARENAS
## ONLY — creature art stays procedural (art provenance).

const STAGE_MEADOW := "meadow"
const STAGE_HALL := "hall"
## Display names for the two demo stages, keyed by stage_for_round values —
## the single round→arena table the hub reuses for its header text.
const STAGE_NAMES := {STAGE_MEADOW: "Backyard Meadow", STAGE_HALL: "Tournament Hall"}
const ARENA_ROOT := "res://art/arenas/"

var current_stage := ""


## Solo rounds (1-4) play in the meadow; team rounds (5-7) in the hall.
static func stage_for_round(round_index: int) -> String:
	var config := SeasonConfig.from_dict({})
	return STAGE_HALL if config.get_team_size_for_round(round_index) > 1 else STAGE_MEADOW


static func floor_path(stage: String) -> String:
	return "%s%s/floor.png" % [ARENA_ROOT, stage]


## Test/inspection surface: the currently painted floor texture.
func floor_texture() -> Texture2D:
	return texture


## Load a stage's painted floor. Returns false (leaving the previous stage
## painted) when the texture is missing, so a half-baked arena can never blank
## the screen.
func apply_stage(stage: String) -> bool:
	var path := floor_path(stage)
	if not ResourceLoader.exists(path):
		return false
	texture = load(path)
	current_stage = stage
	return true
