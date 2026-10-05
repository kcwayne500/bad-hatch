class_name World
extends RefCounted
## Immutable starting state of a battle, created from a BattleConfig —
## ported from World.cs. Team A spawns on the left half, Team B on the right
## half, spread vertically centered. Deterministic placement — no RNG.

var seed: int
var bounds: ArenaBounds
var pets: Array[WorldPet]


static func create(config: BattleConfig) -> World:
	var world := World.new()
	world.seed = config.seed
	world.bounds = config.bounds
	var next_id := 0
	for pet in _place_team(config.team_a, BattleEnums.Team.A, config.bounds, next_id):
		world.pets.append(pet)
		next_id += 1
	for pet in _place_team(config.team_b, BattleEnums.Team.B, config.bounds, next_id):
		world.pets.append(pet)
		next_id += 1
	return world


static func _place_team(
	configs: Array[PetConfig], team: BattleEnums.Team, bounds: ArenaBounds, first_id: int
) -> Array[WorldPet]:
	var placed: Array[WorldPet] = []
	var x := bounds.width * 0.25 if team == BattleEnums.Team.A else bounds.width * 0.75
	var spacing := bounds.height / float(configs.size() + 1)
	# Depth offset: team A lines up a tenth of the arena height north of its
	# slots, team B the same amount south, so engagements run diagonally and
	# depth-wise temperament behavior (retreat, kiting, chase) is visible in
	# the bird's-eye arena view. Deterministic — no RNG.
	var depth_offset := -bounds.height * 0.1 if team == BattleEnums.Team.A else bounds.height * 0.1
	for i in configs.size():
		# Clamped so a large roster can never spawn outside the bounds.
		var y := clampf(spacing * float(i + 1) + depth_offset, 0.0, bounds.height)
		placed.append(WorldPet.new(first_id + i, configs[i], team, Vector2(x, y)))
	return placed
