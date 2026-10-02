extends GdToolsTest
## Ported from BattlePets.Sim.Tests/WorldStateTests.cs, plus config and
## SimPet construction coverage (plan task 2.2).


func _default_stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.0, 0.0)


func _pet(name_value: String) -> PetConfig:
	return PetConfig.new(name_value, _default_stats())


func _two_pet_config() -> BattleConfig:
	var team_a: Array[PetConfig] = [_pet("Nugget")]
	var team_b: Array[PetConfig] = [_pet("Biscuit")]
	return BattleConfig.new(99, ArenaBounds.new(20.0, 10.0), team_a, team_b)


func _find_pet(pets: Array[WorldPet], pet_name: String) -> WorldPet:
	for pet in pets:
		if pet.config.name == pet_name:
			return pet
	fail("pet not found: %s" % pet_name)
	return null


func test_world_places_team_a_on_left_half() -> void:
	var world := World.create(_two_pet_config())
	var pet := _find_pet(world.pets, "Nugget")
	assert_lt(pet.position.x, world.bounds.width / 2.0)


func test_world_places_team_b_on_right_half() -> void:
	var world := World.create(_two_pet_config())
	var pet := _find_pet(world.pets, "Biscuit")
	assert_gt(pet.position.x, world.bounds.width / 2.0)


func test_world_assigns_unique_ids_and_correct_teams() -> void:
	var world := World.create(_two_pet_config())
	assert_eq(world.pets.size(), 2)
	var ids := {}
	for pet in world.pets:
		ids[pet.id] = true
	assert_eq(ids.size(), 2, "ids are unique")
	assert_eq(_find_pet(world.pets, "Nugget").team, BattleEnums.Team.A)
	assert_eq(_find_pet(world.pets, "Biscuit").team, BattleEnums.Team.B)


func test_world_stores_bounds_and_seed() -> void:
	var config := _two_pet_config()
	var world := World.create(config)
	assert_eq(world.bounds.width, config.bounds.width)
	assert_eq(world.bounds.height, config.bounds.height)
	assert_eq(world.seed, config.seed)


func test_pet_config_defaults() -> void:
	var config := _pet("Nugget")
	assert_eq(config.archetype, BattleEnums.Archetype.MELEE)
	assert_eq(config.stance, BattleEnums.Stance.NEUTRAL)
	assert_eq(config.temperament, BattleEnums.Temperament.BOLD)


func test_sim_pet_initializes_from_spawn() -> void:
	var world := World.create(_two_pet_config())
	var spawn := _find_pet(world.pets, "Nugget")
	var sim_pet := SimPet.new(spawn)
	assert_eq(sim_pet.id, spawn.id)
	assert_eq(sim_pet.config, spawn.config)
	assert_eq(sim_pet.team, spawn.team)
	assert_eq(sim_pet.position, spawn.position)
	assert_eq(sim_pet.current_hp, 100.0, "starts at max hp")
	assert_eq(sim_pet.ticks_since_last_attack, 15, "starts on cooldown")
	assert_true(sim_pet.is_alive)


func test_sim_pet_is_alive_reflects_hp() -> void:
	var world := World.create(_two_pet_config())
	var sim_pet := SimPet.new(_find_pet(world.pets, "Nugget"))
	sim_pet.current_hp = 0.0
	assert_false(sim_pet.is_alive)
