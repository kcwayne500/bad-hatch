class_name LadderOpponent
extends RefCounted
## One rung of the slice ladder: fixed opponent identity + stats (spec FR2),
## ported from SliceFlow.cs LadderOpponent. Difficulty rises per battle.

var name: String
var stats: PetStats


func _init(name_value: String, stats_value: PetStats) -> void:
	name = name_value
	stats = stats_value
