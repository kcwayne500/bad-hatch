class_name PetConfig
extends RefCounted
## Declarative pet description, ported from PetConfig in BattleConfig.cs.
## Stance is the pre-battle agency hook (hardcoded Neutral for now);
## Temperament is one of the five product presets whose behavior parameters
## drive the sim — the raising-system hook point.

enum Species { FOX, HAMSTER }

var name: String
var stats: PetStats
var archetype: BattleEnums.Archetype
var stance: BattleEnums.Stance
var temperament: BattleEnums.Temperament
var species: Species


func _init(
	name_value: String,
	stats_value: PetStats,
	archetype_value: BattleEnums.Archetype = BattleEnums.Archetype.MELEE,
	stance_value: BattleEnums.Stance = BattleEnums.Stance.NEUTRAL,
	temperament_value: BattleEnums.Temperament = BattleEnums.Temperament.BOLD,
	species_value: Species = Species.FOX
) -> void:
	name = name_value
	stats = stats_value
	archetype = archetype_value
	stance = stance_value
	temperament = temperament_value
	species = species_value
