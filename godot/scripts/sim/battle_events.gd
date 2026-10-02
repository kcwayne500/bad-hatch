class_name BattleEvents
extends RefCounted
## Tick-ordered battle event records (spec FR4), ported from BattleEvents.cs
## as inner classes (GDScript allows one class_name per file). MovedEvent's
## C# `From`/`To` are renamed `from_pos`/`to_pos` (`from` is a keyword).
## Every event is stamped with the simulation tick it occurred on; the
## tick-ordered stream is the input for rendering, replays, and ghosts.


class BattleEvent:
	extends RefCounted
	var tick: int

	func _init(tick_value: int) -> void:
		tick = tick_value


class SpawnedEvent:
	extends BattleEvent
	var pet: WorldPet

	func _init(tick_value: int, pet_value: WorldPet) -> void:
		super(tick_value)
		pet = pet_value


class MovedEvent:
	extends BattleEvent
	var pet_id: int
	var from_pos: Vector2
	var to_pos: Vector2

	func _init(tick_value: int, pet_id_value: int, from_value: Vector2, to_value: Vector2) -> void:
		super(tick_value)
		pet_id = pet_id_value
		from_pos = from_value
		to_pos = to_value


class AttackedEvent:
	extends BattleEvent
	var attacker: SimPet
	var target: SimPet
	var damage: float

	func _init(
		tick_value: int, attacker_value: SimPet, target_value: SimPet, damage_value: float
	) -> void:
		super(tick_value)
		attacker = attacker_value
		target = target_value
		damage = damage_value


class ProjectileSpawnedEvent:
	extends BattleEvent
	var attacker: SimPet
	var target: SimPet
	var damage: float
	var arrival_tick: int

	func _init(
		tick_value: int,
		attacker_value: SimPet,
		target_value: SimPet,
		damage_value: float,
		arrival_tick_value: int
	) -> void:
		super(tick_value)
		attacker = attacker_value
		target = target_value
		damage = damage_value
		arrival_tick = arrival_tick_value


class ProjectileHitEvent:
	extends BattleEvent
	var target: SimPet
	var damage: float

	func _init(tick_value: int, target_value: SimPet, damage_value: float) -> void:
		super(tick_value)
		target = target_value
		damage = damage_value


class DodgedEvent:
	extends BattleEvent
	var attacker: SimPet
	var target: SimPet

	func _init(tick_value: int, attacker_value: SimPet, target_value: SimPet) -> void:
		super(tick_value)
		attacker = attacker_value
		target = target_value


class KoedEvent:
	extends BattleEvent
	var pet: SimPet

	func _init(tick_value: int, pet_value: SimPet) -> void:
		super(tick_value)
		pet = pet_value


class BattleEndedEvent:
	extends BattleEvent
	var winner  # BattleEnums.Team value, or null for a draw

	func _init(tick_value: int, winner_value = null) -> void:
		super(tick_value)
		winner = winner_value
