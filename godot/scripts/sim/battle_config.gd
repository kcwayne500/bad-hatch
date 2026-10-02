class_name BattleConfig
extends RefCounted
## Everything needed to start a deterministic battle, ported from
## BattleConfig.cs in BattlePets.Sim. `seed` shadows Object.seed on Node, but
## this class extends RefCounted where that property does not exist.

var seed: int
var bounds: ArenaBounds
var team_a: Array[PetConfig]
var team_b: Array[PetConfig]


func _init(
	seed_value: int,
	bounds_value: ArenaBounds,
	team_a_value: Array[PetConfig],
	team_b_value: Array[PetConfig]
) -> void:
	seed = seed_value
	bounds = bounds_value
	team_a = team_a_value
	team_b = team_b_value
