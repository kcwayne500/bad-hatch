class_name SeasonHubPanel
extends Control
## Season loop glue (spec FR7). Owns a SeasonFlow and shows exactly one screen
## at a time: Name → Hub → Battle → (Draft | Hub | End). Every visible label is
## formatted from live SeasonFlow state — the hub must never invent data, or
## the player stops trusting the stocks counter. Battle playback advances via
## tick(delta) so the same code runs in _process and in headless tests.

const BATTLE_SCENE := "res://scenes/battle.tscn"
## Deterministic per-run seed (slice parity): every run replays identically,
## which is the product's headline promise.
const SEASON_SEED := 20261006
## The player raises (and therefore draws) as a hamster; naming a hamster a
## fox evolution would read as a bug (slice parity).
const PLAYER_SPECIES := PetConfig.Species.HAMSTER

# Longest single playback step. A hitch must not dump the whole command stream
# into one frame — following the fight at 1x is a hard requirement.
const MAX_STEP_SECONDS := 0.1

const ARENA_MEADOW := "Backyard Meadow"
const ARENA_HALL := "Tournament Hall"

const _FOOD_TYPES := [DietPoints.FoodType.MEAT, DietPoints.FoodType.FISH, DietPoints.FoodType.GRAIN]

var flow: SeasonFlow = null
var battle: BattleController = null
## The BattleConfig the current (or last) battle was started with.
var last_config: BattleConfig = null
var round_text: Label
var stocks_text: Label
var form_text: Label
var lean_text: Label
var matchup_text: Label
var raise_log_text: Label
var battle_log_text: Label
var summary_text: Label

var _panels := {}
var _battle_host: Node = null
var _food_buttons := {}
var _chips: Array = []
var _reported := true


## Default starter stats (slice parity). Armor starts at 0.10 so the TANK
## branch's +30% armor is a real stat move rather than 0.0 * 1.3.
static func default_base_stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.1, 0.0)


## Arena name for a bracket stage: solo rounds play in the meadow, team rounds
## in the hall (Phase 7 maps the parallax backdrops to this same split).
static func arena_name_for_round(round_index: int) -> String:
	var config := SeasonConfig.from_dict({})
	if config.get_team_size_for_round(round_index) > 1:
		return ARENA_HALL
	return ARENA_MEADOW


func _ready() -> void:
	theme = SeasonTheme.build()
	round_text = get_node("HubPanel/HubBox/HeaderCard/HeaderBox/RoundText") as Label
	stocks_text = get_node("HubPanel/HubBox/HeaderCard/HeaderBox/StocksText") as Label
	form_text = get_node("HubPanel/HubBox/FormCard/FormBox/FormText") as Label
	lean_text = get_node("HubPanel/HubBox/FormCard/FormBox/LeanText") as Label
	matchup_text = get_node("HubPanel/HubBox/MatchupCard/MatchupBox/MatchupText") as Label
	raise_log_text = get_node("HubPanel/HubBox/RaiseLog") as Label
	battle_log_text = get_node("BattlePanel/BattleLog") as Label
	summary_text = get_node("EndPanel/EndBox/SummaryText") as Label
	_battle_host = get_node("BattlePanel/BattleHost")
	for panel_name in ["NamePanel", "HubPanel", "BattlePanel", "DraftPanel", "EndPanel"]:
		_panels[panel_name] = get_node(panel_name) as Control
	_build_round_chips()
	_connect("NamePanel/NameBox/StartButton", _on_start_pressed)
	for food_type in _FOOD_TYPES:
		var path := "HubPanel/HubBox/ActionRow/" + _feed_name(food_type)
		_food_buttons[food_type] = get_node(path) as Button
		_connect(path, feed_food.bind(food_type))
	_connect("HubPanel/HubBox/ActionRow/TrainButton", train)
	_connect("HubPanel/HubBox/MatchupCard/MatchupBox/ToBattleButton", begin_battle)
	_connect("EndPanel/EndBox/RetryButton", retry)
	_show("NamePanel")


func _build_round_chips() -> void:
	var chips_row := get_node("HubPanel/HubBox/HeaderCard/HeaderBox/RoundChips") as HBoxContainer
	var total := SeasonConfig.from_dict({}).get_round_count()
	for i in total:
		var chip := Label.new()
		chip.text = "R%d" % (i + 1)
		chips_row.add_child(chip)
		_chips.append(chip)


func _connect(path: String, handler: Callable) -> void:
	var button := get_node(path) as Button
	if button != null and not button.pressed.is_connected(handler):
		button.pressed.connect(handler)


func _on_start_pressed() -> void:
	start_game(get_node("NamePanel/NameBox/NameInput").text)


## Begin a run. An empty/whitespace name falls back to "Rusty" (slice parity).
func start_game(pet_name: String = "") -> void:
	var chosen := pet_name.strip_edges() if pet_name != "" else ""
	flow = SeasonFlow.new(
		RaiseState.new(default_base_stats(), chosen if chosen != "" else "Rusty", PLAYER_SPECIES),
		SEASON_SEED
	)
	raise_log_text.text = "%s enters the season!" % flow.raise.name
	_show("HubPanel")
	refresh_hub()


func current_panel() -> String:
	for panel_name in _panels:
		if _panels[panel_name].visible:
			return String(panel_name).replace("Panel", "").to_lower()
	return ""


## Number of round-progress chips; equals the configured bracket length.
func round_chip_count() -> int:
	return _chips.size()


## Chip state for round i (0-based): "done", "current", or "future".
func round_chip_state(index: int) -> String:
	var round_number: int = index + 1
	if flow != null and flow.season_over and flow.champion:
		return "done"
	if round_number < flow.round_index:
		return "done"
	if round_number == flow.round_index:
		return "current"
	return "future"


static func _food_label(food_type: DietPoints.FoodType) -> String:
	if food_type == DietPoints.FoodType.FISH:
		return "Fish"
	if food_type == DietPoints.FoodType.GRAIN:
		return "Grain"
	return "Meat"


static func _feed_name(food_type: DietPoints.FoodType) -> String:
	return "Feed%sButton" % _food_label(food_type)


func feed_food(food_type: DietPoints.FoodType) -> void:
	if flow == null:
		return
	var label := _food_label(food_type)
	if not flow.raise.food_inventory.has_stock(food_type):
		raise_log_text.text = "No %s left." % label
		refresh_hub()
		return
	if flow.raise.feed(food_type):
		raise_log_text.text = "%s eats happily (%s)." % [flow.raise.name, label]
	else:
		raise_log_text.text = "Not hungry right now."
	refresh_hub()


func train() -> void:
	if flow == null:
		return
	if flow.raise.train():
		raise_log_text.text = "Training pays off (+%d power)." % RaiseState.POWER_PER_TRAIN
	else:
		raise_log_text.text = "%s is too tired to train. Rest is coming soon." % flow.raise.name
	refresh_hub()


## Refresh every hub label from live flow state. This is the single place the
## hub reads the sim — screens never carry stale copies of season data.
func refresh_hub() -> void:
	if flow == null:
		return
	round_text.text = (
		"Round %d of %d — %s"
		% [flow.round_index, _chips.size(), arena_name_for_round(flow.round_index)]
	)
	stocks_text.text = "Stocks %d" % flow.stocks
	_paint_round_chips()
	form_text.text = _form_summary()
	_paint_diet_hint()
	matchup_text.text = _matchup_summary()
	for food_type in _FOOD_TYPES:
		var button: Button = _food_buttons[food_type]
		var amount: int = flow.raise.food_inventory.get_stock(food_type)
		# Disabling at zero stock is the whole stock system made legible.
		button.disabled = amount <= 0
		button.text = "Feed %s (%d)" % [_food_label(food_type), amount]


func _paint_round_chips() -> void:
	for i in _chips.size():
		var state := round_chip_state(i)
		var chip: Label = _chips[i]
		if state == "done":
			chip.modulate = SeasonTheme.COLOR_ACCENT
		elif state == "current":
			chip.modulate = SeasonTheme.COLOR_TEXT
		else:
			chip.modulate = Color(SeasonTheme.COLOR_TEXT, 0.4)


func _paint_diet_hint() -> void:
	# The hint is deliberately vague until a direction clearly leads (slice
	# parity): the evolution stays a reveal, not a spreadsheet.
	if flow.raise.has_evolved() and flow.raise.evolution_name != "":
		lean_text.text = "Now a %s." % flow.raise.evolution_name
	elif flow.raise.diet_points.has_clear_lead():
		lean_text.text = "Something is taking shape..."
	else:
		lean_text.text = ""


func _matchup_summary() -> String:
	var config: BattleConfig = flow.next_battle()
	var names: Array[String] = []
	for pet in config.team_b:
		names.append(pet.name)
	var tag := " — 2v2" if flow.is_team_round() else ""
	return "%s%s\nStocks: %d" % [" vs ".join(names), tag, flow.stocks]


## Name and the three stats a diet branch can move (slice parity): the fight
## announces the form the player actually raised.
func _form_summary() -> String:
	var stats: PetStats = flow.raise.effective_stats()
	var form_name: String = flow.raise.name
	if flow.raise.has_evolved() and flow.raise.evolution_name != "":
		form_name = flow.raise.evolution_name
	return (
		"%s · HP %d · ATK %d · SPD %.2f"
		% [form_name, roundi(stats.max_hp), roundi(stats.attack_damage), stats.move_speed]
	)


func begin_battle() -> void:
	if flow == null or flow.season_over:
		return
	_clear_battle()
	var packed := load(BATTLE_SCENE) as PackedScene
	battle = packed.instantiate() as BattleController
	_battle_host.add_child(battle)
	last_config = flow.next_battle()
	var player_dir := PetArt.player_dir(flow.raise.species, flow.raise.evolution_branch)
	var player_scale := PetArt.species_scale(flow.raise.species)
	# Season opponents have no name-keyed art: (round, slot) picks a baked
	# roster creature deterministically. Task: in-battle HUD replaces the fixed
	# Player/Enemy pair with per-combatant dressing.
	var opponent_dir := PetArt.season_opponent_dir(flow.round_index, 0)
	var opponent_scale := PetArt.species_scale(PetArt.season_opponent_species(flow.round_index, 0))
	battle.setup(
		SpriteFramesBuilder.build(player_dir), SpriteFramesBuilder.build(opponent_dir), last_config
	)
	battle.dress("Player", player_dir, player_scale)
	battle.dress("Enemy", opponent_dir, opponent_scale)
	battle.log_label = battle_log_text
	_reported = false
	_show("BattlePanel")


func _process(delta: float) -> void:
	tick(delta)


## Advance the battle replay; resolves the round once the replay finishes.
func tick(delta: float) -> void:
	if flow == null or battle == null or battle.finished or _reported:
		return
	battle.advance(minf(delta, MAX_STEP_SECONDS))
	if not battle.finished:
		return
	_reported = true
	var winner = battle.winner
	if winner == null:
		# The sim times out into a draw; calling it a defeat would contradict
		# the "Draw!" line already on screen.
		_show_round_end("%s's bout ended in a draw. Try the round again." % flow.raise.name)
		return
	var survived := flow.report_result(winner)
	if flow.champion:
		_show_end("%s is the season CHAMPION!" % flow.raise.name)
	elif not survived:
		_show_end("The season ends here. %s fought %d rounds." % [flow.raise.name, flow.rounds_won])
	elif flow.can_claim_reward():
		# Reward draft screens land in the next task; until then the win is
		# acknowledged on the hub without granting anything.
		raise_log_text.text = "Victory! The prize awaits..."
		_show("HubPanel")
		refresh_hub()
	else:
		raise_log_text.text = "Victory! On to the next round."
		_show("HubPanel")
		refresh_hub()


## A round that must be retried: back to the hub with a log line.
func _show_round_end(message: String) -> void:
	raise_log_text.text = message
	_show("HubPanel")
	refresh_hub()


func _show_end(message: String) -> void:
	summary_text.text = message
	_show("EndPanel")


func retry() -> void:
	summary_text.text = ""
	if flow != null and flow.season_over:
		# The season is finished — retrying starts a brand-new run.
		start_game(flow.raise.name)
		return
	_show("HubPanel")
	refresh_hub()


func _clear_battle() -> void:
	if battle != null:
		# Detach first: queue_free() is deferred to end of frame, so the old
		# sprites would keep drawing under the new battle for the rest of it.
		_battle_host.remove_child(battle)
		battle.queue_free()
		battle = null


func _show(panel_name: String) -> void:
	for other in _panels:
		_panels[other].visible = other == panel_name
