class_name RewardDraft
extends RefCounted
## Deterministic 3-option food draft (tournament-season spec FR6/AC6).
##
## After a won round the player picks exactly one of three options:
##   A — 2 units of one seeded food,
##   B — 1 + 1 units of two distinct seeded foods,
##   C — 3 units of the food the player is currently lowest on (the "rare
##       twist": a comeback lever that is deterministic from inventory state).
## Option shapes come from SeasonConfig; generation is pure and replay-safe.


## Returns one option per configured shape (three with the defaults); each
## option is an Array of {"food": FoodType, "amount": int}
## entries. Rng draw order is fixed (A's food, B's first food, B's second-food
## offset) so the same seed and inventory reproduce identical options.
static func generate(rng: SeededRng, config: SeasonConfig, inventory: FoodInventory) -> Array:
	var shapes: Array = config.get_reward_shapes()
	var food_count := DietPoints.FoodType.size()
	var options: Array = []
	for shape in shapes:
		var amounts: Array = shape["amounts"]
		var option: Array = []
		if shape["rare_twist"]:
			option.append({"food": _lowest_stock_food(inventory), "amount": amounts[0]})
		elif amounts.size() == 1:
			option.append({"food": rng.next_int(food_count), "amount": amounts[0]})
		else:
			var first := rng.next_int(food_count)
			var second := (first + 1 + rng.next_int(food_count - 1)) % food_count
			option.append({"food": first, "amount": amounts[0]})
			option.append({"food": second, "amount": amounts[1]})
		options.append(option)
	return options


## Restocks every entry of the chosen option into the inventory.
static func apply(option: Array, inventory: FoodInventory) -> void:
	for entry in option:
		inventory.restock(entry["food"], entry["amount"])


## The rare twist target: the food type with the lowest current stock, ties
## broken by food-type order so the result is fully deterministic.
static func _lowest_stock_food(inventory: FoodInventory) -> int:
	var best := 0
	var best_stock := -1
	for food in DietPoints.FoodType.size():
		var stock := inventory.get_stock(food)
		if best_stock < 0 or stock < best_stock:
			best_stock = stock
			best = food
	return best
