class_name BattleResult
extends RefCounted
## Outcome of a completed battle, ported from BattleResult in Simulator.cs.
## `winner` holds a BattleEnums.Team value, or null for a draw.

var winner  # BattleEnums.Team value, or null for a draw
var ticks_elapsed: int


func _init(winner_value = null, ticks_elapsed_value: int = 0) -> void:
	winner = winner_value
	ticks_elapsed = ticks_elapsed_value
