class_name Simulator
extends RefCounted
## Fixed-tick battle simulator (spec FR1), ported from Simulator.cs:
## deterministic combat resolution per tick — targeting, steering, attacks
## (melee + homing projectiles), temperament behavior, KO and battle-end
## resolution — emitting a tick-ordered event stream for rendering, replays,
## and ghost battles. Alive-pet iteration re-checks IsAlive lazily, matching
## the C# Where() semantics so pets killed earlier in the same tick skip
## their own action.

const PROJECTILE_SPEED := 5.0
const TIMID_RETREAT_HP_FRACTION := 0.3

var tick := 0
var events: Array = []
var pets: Array[SimPet] = []

var _config: BattleConfig
var _rng: SeededRng
var _spawns: Array[WorldPet]
var _projectiles: Array[Projectile] = []
var _ko_announced := {}
var _battle_over := false
var _winner = null


func _init(config: BattleConfig) -> void:
	_config = config
	_rng = SeededRng.new(config.seed)
	_spawns = World.create(config).pets
	for spawn in _spawns:
		pets.append(SimPet.new(spawn))


func step() -> void:
	if _battle_over:
		return
	tick += 1
	for pet in pets:
		if not pet.is_alive:
			continue
		if pet.target == null or not pet.target.is_alive:
			pet.target = select_target(pet)
		_move_pet(pet)
		_try_attack(pet)
		pet.ticks_since_last_attack += 1
	_advance_projectiles()
	_resolve_kos()
	_resolve_battle_end()


func run_to_completion(tick_limit: int) -> BattleResult:
	# Spawn events are emitted once, from the constructor's world; a second
	# run_to_completion call on a finished battle must not duplicate them.
	if events.is_empty():
		for spawn in _spawns:
			events.append(BattleEvents.SpawnedEvent.new(tick, spawn))
	while not _battle_over and tick < tick_limit:
		step()
	if not _battle_over:
		_battle_over = true
		events.append(BattleEvents.BattleEndedEvent.new(tick, null))
	return BattleResult.new(_winner, tick)


## Emits a KoedEvent for every pet that just died.
func _resolve_kos() -> void:
	for pet in pets:
		if not pet.is_alive and not _ko_announced.has(pet.id):
			_ko_announced[pet.id] = true
			events.append(BattleEvents.KoedEvent.new(tick, pet))


## Ends the battle the moment one team has no pets left (spec FR3):
## BattleEndedEvent carries the surviving team; simultaneous wipes end in a
## draw. After the battle is over, step becomes a no-op.
func _resolve_battle_end() -> void:
	# A battle only ends when a team loses all of its pets; rosters without
	# combatants (e.g. empty-team config tests) run to the cap.
	var a_total := false
	var b_total := false
	for pet in pets:
		if pet.team == BattleEnums.Team.A:
			a_total = true
		elif pet.team == BattleEnums.Team.B:
			b_total = true
	if not a_total or not b_total:
		return
	var a_alive := _team_alive(BattleEnums.Team.A)
	var b_alive := _team_alive(BattleEnums.Team.B)
	if a_alive and b_alive:
		return
	_battle_over = true
	_winner = BattleEnums.Team.A if a_alive else (BattleEnums.Team.B if b_alive else null)
	events.append(BattleEvents.BattleEndedEvent.new(tick, _winner))


func _team_alive(team: BattleEnums.Team) -> bool:
	for pet in pets:
		if pet.team == team and pet.is_alive:
			return true
	return false


## Attack resolution (spec FR3): when in range and off cooldown, the pet
## attacks. Each attack consumes one roll from the seeded RNG stream for the
## target's dodge check — damage = max(0, attack − armor).
func _try_attack(pet: SimPet) -> void:
	var target := pet.target
	if target == null or not target.is_alive:
		return
	var on_cooldown := pet.ticks_since_last_attack < pet.config.stats.attack_cooldown_ticks
	var out_of_range := pet.position.distance_to(target.position) > pet.config.stats.attack_range
	if on_cooldown or out_of_range:
		return
	pet.ticks_since_last_attack = 0
	var damage: float = maxf(0.0, pet.config.stats.attack_damage - target.config.stats.armor)
	if _rng.next_double() < target.config.stats.dodge_chance:
		events.append(BattleEvents.DodgedEvent.new(tick, pet, target))
		return
	if pet.config.archetype == BattleEnums.Archetype.RANGED:
		_launch_projectile(pet, target, damage)
		return
	target.current_hp -= damage
	events.append(BattleEvents.AttackedEvent.new(tick, pet, target, damage))


func _launch_projectile(attacker: SimPet, target: SimPet, damage: float) -> void:
	var travel_ticks := ceili(attacker.position.distance_to(target.position) / PROJECTILE_SPEED)
	_projectiles.append(Projectile.new(target, damage, tick + travel_ticks))
	events.append(
		BattleEvents.ProjectileSpawnedEvent.new(tick, attacker, target, damage, tick + travel_ticks)
	)


func _advance_projectiles() -> void:
	for i in range(_projectiles.size() - 1, -1, -1):
		var projectile := _projectiles[i]
		if projectile.arrival_tick != tick:
			continue
		_projectiles.remove_at(i)
		if projectile.target.is_alive:
			projectile.target.current_hp -= projectile.damage
			events.append(
				BattleEvents.ProjectileHitEvent.new(tick, projectile.target, projectile.damage)
			)


## Target selection (spec FR3): nearest alive enemy by default; Clever
## temperament targets the weakest enemy (lowest current HP). Ties break
## deterministically by pet id.
## Note: public despite internal use, mirroring the C# `internal`
## SelectTarget exposed for tests.
func select_target(pet: SimPet) -> SimPet:
	var best: SimPet = null
	var best_score := 0.0
	var best_id := 0
	for enemy in pets:
		if enemy.team == pet.team or not enemy.is_alive:
			continue
		var is_clever := pet.config.temperament == BattleEnums.Temperament.CLEVER
		var score := enemy.current_hp if is_clever else pet.position.distance_to(enemy.position)
		if best == null or score < best_score or (score == best_score and enemy.id < best_id):
			best = enemy
			best_score = score
			best_id = enemy.id
	return best


## Archetype movement (spec FR3): melee approaches until within attack
## range; ranged holds its kiting range (backs away when the target is
## inside it, approaches when outside). Temperament layer: a Timid pet below
## the retreat threshold flees from its target instead. Bold never retreats.
## All movement clamps to arena bounds; movement never overshoots the
## equilibrium distance in one tick.
func _move_pet(pet: SimPet) -> void:
	var target := pet.target
	if target == null:
		return
	var offset: Vector2 = target.position - pet.position
	var dist := offset.length()
	if dist < 1e-6:
		return
	var dir := offset * (1.0 / dist)
	var range_stat := pet.config.stats.attack_range
	var speed := pet.config.stats.move_speed
	var is_timid := pet.config.temperament == BattleEnums.Temperament.TIMID
	var flee_threshold := TIMID_RETREAT_HP_FRACTION * pet.config.stats.max_hp
	var fleeing := is_timid and pet.current_hp < flee_threshold
	var new_pos: Vector2
	if fleeing:
		new_pos = pet.position - dir * speed
	elif pet.config.archetype == BattleEnums.Archetype.RANGED:
		var step: float = minf(speed, absf(dist - range_stat))
		if dist < range_stat:
			new_pos = pet.position - dir * step
		else:
			new_pos = pet.position + dir * step
	elif dist > range_stat:
		new_pos = pet.position + dir * minf(speed, dist - range_stat)
	else:
		new_pos = pet.position
	new_pos = Vector2(
		clampf(new_pos.x, 0.0, _config.bounds.width), clampf(new_pos.y, 0.0, _config.bounds.height)
	)
	if new_pos != pet.position:
		events.append(BattleEvents.MovedEvent.new(tick, pet.id, pet.position, new_pos))
		pet.position = new_pos
