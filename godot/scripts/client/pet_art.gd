class_name PetArt
extends RefCounted
## Maps the raised pet and the ladder opponents onto procedural art directories,
## and resolves the integer in-engine scale. The only place that knows which
## creature a given species/branch/opponent is baked into.

const ROOT := "res://art/procedural/"

## On-screen height, in pixels, of a species' juvenile. Battle sprites are
## static and centred near the middle of a 560-tall arena with HP bars at the
## top, so 240 keeps even the largest branch below the bars and inside the
## arena. Larger also collides the two combatants in a 1280-wide arena.
const TARGET_HEIGHT := 240.0

## Where feet rest. Sprites are centre-anchored, so each is raised by half its
## own scaled height to put every creature on the same ground line.
const GROUND_Y := 460.0

const JUVENILE := {
	PetConfig.Species.FOX: "FoxJuvenile",
	PetConfig.Species.HAMSTER: "HamsterJuvenile",
}

const BRANCHES := {
	PetConfig.Species.FOX:
	{
		EvolutionBranch.Branch.POWER: "FoxFeral",
		EvolutionBranch.Branch.SPEED: "FoxSwiftpaw",
		EvolutionBranch.Branch.TANK: "FoxBristlecoat",
	},
	PetConfig.Species.HAMSTER:
	{
		EvolutionBranch.Branch.POWER: "HamsterBrawler",
		EvolutionBranch.Branch.SPEED: "HamsterZoomer",
		EvolutionBranch.Branch.TANK: "HamsterArmoredBall",
	},
}

## Ladder opponents, keyed by the name the sim already uses. Values are the
## species whose scale they inherit, not their own: Nibbles is the same species
## as the player's pet, so colour is what tells them apart, and scaling Nibbles
## to the species norm reads as a small hamster rather than a shrinking bug.
const OPPONENTS := {
	"Nibbles": PetConfig.Species.HAMSTER,
	"Frost": PetConfig.Species.FOX,
	"Champion": PetConfig.Species.FOX,
}

## Deterministic art for generated season opponents ("Round N Challenger M"),
## which have no name-keyed entry: (round, slot) rotates through the baked
## roster so a given matchup always shows the same creature. Recolored variants
## dedicated to the season roster replace this stopgap when they are baked.
const SEASON_OPPONENT_ART := [
	"FoxFeral",
	"FoxBristlecoat",
	"FoxSwiftpaw",
	"HamsterBrawler",
	"HamsterZoomer",
	"HamsterArmoredBall",
]


## Directory for a raised pet. NONE is the unevolved branch, which is exactly
## the juvenile; every other value is looked up in the branch tables.
static func player_dir(species: PetConfig.Species, branch: EvolutionBranch.Branch) -> String:
	if branch != EvolutionBranch.Branch.NONE and BRANCHES.has(species):
		var row: Dictionary = BRANCHES[species]
		if row.has(branch):
			return ROOT + row[branch]
	return ROOT + JUVENILE[species]


## The species an opponent's scale is derived from. Defaults to the hamster so a
## name the tables have never heard of still produces sane art.
static func opponent_species(name: String) -> PetConfig.Species:
	var species: PetConfig.Species = OPPONENTS.get(name, PetConfig.Species.HAMSTER)
	return species


## Art directory for a generated season opponent. Deterministic in
## (round_index, slot): the same matchup always shows the same creature.
static func season_opponent_dir(round_index: int, slot: int) -> String:
	var pick: String = SEASON_OPPONENT_ART[(round_index - 1 + slot) % SEASON_OPPONENT_ART.size()]
	return ROOT + pick


## The species a season opponent's art belongs to, read back from its roster
## entry so the scale derivation stays a species property.
static func season_opponent_species(round_index: int, slot: int) -> PetConfig.Species:
	var pick: String = SEASON_OPPONENT_ART[(round_index - 1 + slot) % SEASON_OPPONENT_ART.size()]
	return PetConfig.Species.FOX if pick.begins_with("Fox") else PetConfig.Species.HAMSTER


## Whole-number scale for a whole species, derived from its juvenile's baked
## frame height. Every branch of the species reuses it, so a branch that grew
## reads as grown; per-creature scaling would normalise every branch back to the
## same on-screen height and erase exactly the payoff evolution is about.
static func species_scale(species: PetConfig.Species) -> int:
	# Explicit String: indexing a typed const dict yields Variant, and ":="
	# cannot infer from it.
	var dir: String = ROOT + JUVENILE[species]
	var h := float(SpriteFramesBuilder.manifest(dir).get("frameHeight", 1))
	return maxi(1, roundi(TARGET_HEIGHT / h))


## Sprite centre for a creature drawn at `scale`, so the generator's ground
## point lands on GROUND_Y. The anchor is the manifest's originY -- documented
## upstream as "the ground point below the root" -- NOT the frame bottom: the
## shared crop extends below the standing feet (the Down clip's lying pose
## widens the union), so frame-bottom anchoring floats the feet by whatever
## empty rows the crop happens to have. Measured across the shipped roster:
## 16-32 on-screen px, varying per creature, so two combatants did not even
## float by the same amount. Falls back to the frame bottom only when a
## manifest carries no origin at all.
static func ground_offset(dir: String, scale: int) -> float:
	var m := SpriteFramesBuilder.manifest(dir)
	var h := float(m.get("frameHeight", 1))
	var origin_y := float(m.get("originY", h))
	return GROUND_Y + float(scale) * (h / 2.0 - origin_y)
