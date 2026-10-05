extends GdToolsTest
## Ported from BattlePets.Sim.Tests/BatchRunnerTests.cs (spec FR4). Batch
## aggregation over N seeded battles: win rates, average length, KO
## distribution. Battle i uses seed template.seed + i.


func _stats(
	max_hp: float = 100.0,
	attack_damage: float = 10.0,
	cooldown: int = 15,
	speed: float = 0.0,
	attack_range: float = 10.0
) -> PetStats:
	return PetStats.new(max_hp, attack_damage, cooldown, speed, attack_range, 0.0, 0.0)


## Alpha one-shots Beta every battle; seeds 500..504.
func _template() -> BattleConfig:
	var team_a: Array[PetConfig] = [PetConfig.new("Alpha", _stats(100.0, 100.0))]
	var team_b: Array[PetConfig] = [PetConfig.new("Biscuit", _stats())]
	return BattleConfig.new(500, ArenaBounds.new(19.0, 10.0), team_a, team_b)


func test_batch_win_counts_sum_to_battle_count() -> void:
	var summary := BatchRunner.run(_template(), 5, 100)
	assert_eq(summary.count, 5)
	assert_eq(summary.team_a_wins + summary.team_b_wins + summary.draws, 5)
	assert_eq(summary.team_a_wins, 5)
	assert_eq(summary.team_b_wins, 0)
	assert_eq(summary.draws, 0)


func test_batch_average_ticks_is_positive_and_within_cap() -> void:
	var summary := BatchRunner.run(_template(), 5, 100)
	assert_gt(summary.average_ticks, 0.0)
	assert_lte(summary.average_ticks, 100.0)


func test_batch_tracks_ko_distribution_per_pet() -> void:
	var summary := BatchRunner.run(_template(), 5, 100)
	assert_eq(summary.ko_counts.get("Biscuit", 0), 5)
	assert_false(summary.ko_counts.has("Alpha"))


func test_batch_is_deterministic_for_same_template() -> void:
	var a := BatchRunner.run(_template(), 5, 100)
	var b := BatchRunner.run(_template(), 5, 100)
	assert_eq(a.team_a_wins, b.team_a_wins)
	assert_eq(a.average_ticks, b.average_ticks)
	assert_eq(a.ko_counts, b.ko_counts)
