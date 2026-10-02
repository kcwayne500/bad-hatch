class_name EvolutionBranch
extends RefCounted
## Evolution branch determination and stat modifiers (spec FR2).
## Dominant diet wins; ties break toward species' natural lean.

enum Branch { POWER, SPEED, TANK }

const BRANCH_NAMES: Dictionary = {
	Branch.POWER:
	{
		PetConfig.Species.FOX: "Feral Fox",
		PetConfig.Species.HAMSTER: "Brawler Hamster",
	},
	Branch.SPEED:
	{
		PetConfig.Species.FOX: "Swiftpaw",
		PetConfig.Species.HAMSTER: "Zoomer Hamster",
	},
	Branch.TANK:
	{
		PetConfig.Species.FOX: "Bristlecoat",
		PetConfig.Species.HAMSTER: "Armored-Ball Hamster",
	},
}

const SPECIES_LEAN: Dictionary = {
	PetConfig.Species.FOX: Branch.POWER,
	PetConfig.Species.HAMSTER: Branch.TANK,
}


static func determine_branch(diet_points: DietPoints, species: PetConfig.Species) -> Branch:
	var dominant: DietPoints.FoodType = diet_points.dominant_type()
	var total: int = diet_points.total_points()
	if total == 0:
		return SPECIES_LEAN[species]
	var dominant_points: int = diet_points.get_points(dominant)
	if dominant_points > total * 0.5:
		return _food_type_to_branch(dominant)
	# No clear majority — check for tie
	var points_list: Array = []
	for ft in DietPoints.FoodType.values():
		points_list.append(diet_points.get_points(ft))
	var max_points: int = points_list.max()
	var tied: Array = []
	for ft in DietPoints.FoodType.values():
		if diet_points.get_points(ft) == max_points:
			tied.append(ft)
	if tied.size() == 1:
		return _food_type_to_branch(tied[0])
	# Tie — break toward species lean
	return SPECIES_LEAN[species]


static func get_branch_name(branch: Branch, species: PetConfig.Species) -> String:
	return BRANCH_NAMES[branch][species]


static func apply_modifiers(branch: Branch, stats: PetStats) -> PetStats:
	var modified := PetStats.new(
		stats.max_hp,
		stats.attack_damage,
		stats.attack_cooldown_ticks,
		stats.move_speed,
		stats.attack_range,
		stats.armor,
		stats.dodge_chance
	)
	match branch:
		Branch.POWER:
			modified.attack_damage = stats.attack_damage * 1.3
			modified.move_speed = stats.move_speed * 0.9
		Branch.SPEED:
			modified.move_speed = stats.move_speed * 1.3
			modified.max_hp = stats.max_hp * 0.9
		Branch.TANK:
			modified.max_hp = stats.max_hp * 1.3
			modified.armor = stats.armor * 1.3
			modified.attack_damage = stats.attack_damage * 0.9
	return modified


static func _food_type_to_branch(food_type: DietPoints.FoodType) -> Branch:
	match food_type:
		DietPoints.FoodType.MEAT:
			return Branch.POWER
		DietPoints.FoodType.FISH:
			return Branch.SPEED
		DietPoints.FoodType.GRAIN:
			return Branch.TANK
	return Branch.POWER
