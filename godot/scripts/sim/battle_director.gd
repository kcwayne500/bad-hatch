class_name BattleDirector
extends RefCounted
## Stateless mapper: battle event stream in, presentation commands out
## (slice Phase 4), ported from BattleDirector.cs. No battle logic lives
## here — damage tracking is bookkeeping for display only. Each command
## carries the source tick so playback stays synchronized with
## deterministic replays.


## Play an animation on a pet.
class PlayAnimCommand:
	var tick: int
	var pet: int
	var anim: String

	func _init(tick_value: int, pet_value: int, anim_value: String) -> void:
		tick = tick_value
		pet = pet_value
		anim = anim_value


## Update a pet's health bar.
class HpCommand:
	var tick: int
	var pet: int
	var hp: float
	var max_hp: float

	func _init(tick_value: int, pet_value: int, hp_value: float, max_hp_value: float) -> void:
		tick = tick_value
		pet = pet_value
		hp = hp_value
		max_hp = max_hp_value


## Move a pet's sprite to a world position (free-movement arena, spec FR4).
## `pos` is the sim-space position; the view maps it to screen space.
class MoveCommand:
	var tick: int
	var pet: int
	var pos: Vector2

	func _init(tick_value: int, pet_value: int, pos_value: Vector2) -> void:
		tick = tick_value
		pet = pet_value
		pos = pos_value


## Append a log line.
class LogCommand:
	var tick: int
	var message: String

	func _init(tick_value: int, message_value: String) -> void:
		tick = tick_value
		message = message_value


## End the battle (winner may be null for a draw).
class BattleEndCommand:
	var tick: int
	var winner  ## BattleEnums.Team or null

	func _init(tick_value: int, winner_value) -> void:
		tick = tick_value
		winner = winner_value


static func map(events: Array) -> Array:
	var commands: Array = []
	var hp := {}
	var max_hp := {}
	for event in events:
		var spawned := event as BattleEvents.SpawnedEvent
		if spawned != null:
			var max_hp_value: float = spawned.pet.config.stats.max_hp
			hp[spawned.pet.id] = max_hp_value
			max_hp[spawned.pet.id] = max_hp_value
			commands.append(HpCommand.new(event.tick, spawned.pet.id, max_hp_value, max_hp_value))
			commands.append(PlayAnimCommand.new(event.tick, spawned.pet.id, "idle"))
			continue
		var moved := event as BattleEvents.MovedEvent
		if moved != null:
			commands.append(PlayAnimCommand.new(event.tick, moved.pet_id, "walk"))
			commands.append(MoveCommand.new(event.tick, moved.pet_id, moved.to_pos))
			continue
		var attacked := event as BattleEvents.AttackedEvent
		if attacked != null:
			commands.append(PlayAnimCommand.new(event.tick, attacked.attacker.id, "attack"))
			_apply_damage(commands, event.tick, attacked.target, attacked.damage, hp, max_hp)
			continue
		var projectile_spawned := event as BattleEvents.ProjectileSpawnedEvent
		if projectile_spawned != null:
			commands.append(
				PlayAnimCommand.new(event.tick, projectile_spawned.attacker.id, "attack")
			)
			continue
		var projectile_hit := event as BattleEvents.ProjectileHitEvent
		if projectile_hit != null:
			_apply_damage(
				commands, event.tick, projectile_hit.target, projectile_hit.damage, hp, max_hp
			)
			continue
		var dodged := event as BattleEvents.DodgedEvent
		if dodged != null:
			var target_name: String = dodged.target.config.name
			var attacker_name: String = dodged.attacker.config.name
			var message := "%s dodges %s!" % [target_name, attacker_name]
			commands.append(LogCommand.new(event.tick, message))
			continue
		var koed := event as BattleEvents.KoedEvent
		if koed != null:
			var ko_max: float = max_hp.get(koed.pet.id, koed.pet.config.stats.max_hp)
			hp[koed.pet.id] = 0.0
			commands.append(HpCommand.new(event.tick, koed.pet.id, 0.0, ko_max))
			commands.append(PlayAnimCommand.new(event.tick, koed.pet.id, "ko"))
			commands.append(LogCommand.new(event.tick, "%s is knocked out!" % koed.pet.config.name))
			continue
		var ended := event as BattleEvents.BattleEndedEvent
		if ended != null:
			var message := "Draw!"
			if ended.winner != null:
				message = "Team %s wins!" % BattleEnums.Team.find_key(ended.winner)
			commands.append(LogCommand.new(event.tick, message))
			commands.append(BattleEndCommand.new(event.tick, ended.winner))
	return commands


static func _apply_damage(
	commands: Array, tick: int, target: SimPet, damage: float, hp: Dictionary, max_hp: Dictionary
) -> void:
	var max_value: float = max_hp.get(target.id, target.config.stats.max_hp)
	var next: float = maxf(0.0, hp.get(target.id, max_value) - damage)
	hp[target.id] = next
	commands.append(HpCommand.new(tick, target.id, next, max_value))
	commands.append(PlayAnimCommand.new(tick, target.id, "hurt"))
	commands.append(
		LogCommand.new(tick, "%s takes %d damage." % [target.config.name, roundi(damage)])
	)
