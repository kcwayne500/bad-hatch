class_name OpponentGenerator
extends RefCounted
## Seeded opponent & stablemate generation (tournament-season spec FR2/FR3).
##
## Opponents are derived from the player's BASE juvenile stats through a
## per-round stat budget (SeasonConfig.get_budget_factor) with seeded
## per-stat jitter, so difficulty scales with the roster, AI filler stays
## invisible inside the budget, and the same season seed always reproduces
## the same roster. The budget anchors to base stats so raising is a real
## edge (spec FR2 amendment). `factor_override` (>= 0) replaces the config
## ramp — SeasonFlow passes the team-scaled factor; tests use -1.0 to read
## the default ramp. Pure functions, no Godot scene types, headless-testable.

## Seeded jitter band applied per stat around the budget-scaled baseline.
const _JITTER_MIN := 0.9
const _JITTER_SPAN := 0.2


static func generate_opponents(
	rng: SeededRng,
	round_index: int,
	player_stats: PetStats,
	config: SeasonConfig,
	factor_override: float = -1.0
) -> Array[PetConfig]:
	var count := config.get_team_size_for_round(round_index)
	var factor := (
		factor_override if factor_override >= 0.0 else config.get_budget_factor(round_index)
	)
	var opponents: Array[PetConfig] = []
	for slot in range(count):
		var archetype: BattleEnums.Archetype = (
			BattleEnums.Archetype.MELEE if rng.next_int(2) == 0 else BattleEnums.Archetype.RANGED
		)
		var temperament := _pick_temperament(rng, -1)
		opponents.append(
			PetConfig.new(
				"Round %d Challenger %d" % [round_index, slot + 1],
				_budget_stats(player_stats, factor, rng),
				archetype,
				BattleEnums.Stance.NEUTRAL,
				temperament
			)
		)
	return opponents


## The 2v2 teammate: same tier family as the player (scaled below the player's
## tier per config), with a temperament that complements the player's. Species
## identity for art mapping is resolved on the client side (see spec FR7); the
## sim only carries stats, archetype and temperament.
static func generate_stablemate(
	rng: SeededRng,
	player_stats: PetStats,
	player_temperament: BattleEnums.Temperament,
	config: SeasonConfig,
	mate_name: String = "Stablemate"
) -> PetConfig:
	var temperament := _pick_temperament(rng, player_temperament)
	return PetConfig.new(
		mate_name,
		_budget_stats(player_stats, config.get_stablemate_tier_offset(), rng),
		BattleEnums.Archetype.MELEE,
		BattleEnums.Stance.NEUTRAL,
		temperament
	)


## Distributes a stat budget: every derived stat is the player's stat scaled
## by the budget factor with seeded jitter. Draw order is fixed (hp, damage,
## cooldown, speed) so replays are identical. Cooldown scales inversely — a
## bigger budget means faster attacks, not slower ones.
static func _budget_stats(base: PetStats, factor: float, rng: SeededRng) -> PetStats:
	var max_hp := base.max_hp * factor * _jitter(rng)
	var attack_damage := base.attack_damage * factor * _jitter(rng)
	var cooldown := maxi(1, roundi(base.attack_cooldown_ticks / (factor * _jitter(rng))))
	var move_speed := maxf(0.1, base.move_speed * factor * _jitter(rng))
	return PetStats.new(
		max_hp,
		attack_damage,
		cooldown,
		move_speed,
		base.attack_range,
		base.armor,
		base.dodge_chance
	)


static func _jitter(rng: SeededRng) -> float:
	return _JITTER_MIN + rng.next_double() * _JITTER_SPAN


## Picks a temperament deterministically from the rng stream, skipping the
## `avoid` value (used by the stablemate so it complements the player instead
## of mirroring them). `avoid` is an int index or -1 for no constraint.
static func _pick_temperament(rng: SeededRng, avoid: int) -> BattleEnums.Temperament:
	var count := BattleEnums.Temperament.size()
	var picked := rng.next_int(count)
	if picked == avoid:
		picked = (picked + 1) % count
	return picked as BattleEnums.Temperament
