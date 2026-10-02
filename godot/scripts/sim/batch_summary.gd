class_name BatchSummary
extends RefCounted
## Aggregated statistics over N seeded battles run from one config template,
## ported from BattleReport.cs BatchSummary (spec FR4).

var count: int
var team_a_wins: int
var team_b_wins: int
var draws: int
var average_ticks: float
var ko_counts: Dictionary


func _init(
	count_value: int,
	team_a_wins_value: int,
	team_b_wins_value: int,
	draws_value: int,
	average_ticks_value: float,
	ko_counts_value: Dictionary
) -> void:
	count = count_value
	team_a_wins = team_a_wins_value
	team_b_wins = team_b_wins_value
	draws = draws_value
	average_ticks = average_ticks_value
	ko_counts = ko_counts_value
