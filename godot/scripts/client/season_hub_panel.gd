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
var _draft_cards: Array = []
var _reported := true


## Default starter stats (slice parity). Armor starts at 0.10 so the TANK
## branch's +30% armor is a real stat move rather than 0.0 * 1.3. Delegates
## to PetStats.juvenile_defaults() so the sim-side CLI probe never drifts.
static func default_base_stats() -> PetStats:
	return PetStats.juvenile_defaults()


## Arena name for a bracket stage: solo rounds play in the meadow, team rounds
## in the hall. Delegates to ArenaBackdrop so the stage split lives in one
## table (review fix: three parallel round→arena mappings).
static func arena_name_for_round(round_index: int) -> String:
	var stage := ArenaBackdrop.stage_for_round(round_index)
	return ArenaBackdrop.STAGE_NAMES[stage]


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
## Tests pass explicit `base_stats` to script deterministic outcomes.
func start_game(pet_name: String = "", base_stats: PetStats = null) -> void:
	var chosen := pet_name.strip_edges() if pet_name != "" else ""
	var stats := base_stats if base_stats != null else default_base_stats()
	flow = SeasonFlow.new(
		RaiseState.new(stats, chosen if chosen != "" else "Rusty", PLAYER_SPECIES), SEASON_SEED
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
	if flow == null:
		return "future"
	if flow.season_over and flow.champion:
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
	if flow.season_over:
		# A finished season has no next battle to preview.
		return "The season is over."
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
	# Per-combatant dressing in spawn order (team A first): the player and the
	# stablemate share the player's species/branch art; season opponents pick
	# baked roster creatures deterministically by (round, slot).
	var player_dir := PetArt.player_dir(flow.raise.species, flow.raise.evolution_branch)
	var player_scale := PetArt.species_scale(flow.raise.species)
	var dressings := []
	for i in last_config.team_a.size():
		dressings.append({"dir": player_dir, "scale": player_scale})
	for slot in last_config.team_b.size():
		var dir := PetArt.season_opponent_dir(flow.round_index, slot)
		(
			dressings
			. append(
				{
					"dir": dir,
					"scale":
					PetArt.species_scale(PetArt.season_opponent_species(flow.round_index, slot)),
				}
			)
		)
	var frames := []
	for dressing in dressings:
		frames.append(SpriteFramesBuilder.build(dressing["dir"]))
	battle.setup_team(frames, last_config, flow.round_index, _chips.size())
	for i in dressings.size():
		battle.dress_combatant(i, dressings[i]["dir"], dressings[i]["scale"])
	battle.log_label = battle_log_text
	_reported = false
	_show("BattlePanel")


## Resolves a finished battle's outcome against the season flow and routes to
## the right screen. A timed-out draw resolves as a defeat: nobody won the
## round, so the run pays a stock (or ends) exactly as on an outright loss —
## otherwise draws would allow infinite free retries.
func _resolve_battle_outcome(winner, draw_note: String = "") -> void:
	var counted: BattleEnums.Team = winner if winner != null else BattleEnums.Team.B
	var survived := flow.report_result(counted)
	if flow.champion:
		_show_end(_summary_text())
	elif not survived:
		_show_end(_summary_text())
	elif counted == BattleEnums.Team.A:
		# Every win pends its reward draft (spec FR6).
		_show_draft()
	elif draw_note != "":
		_show_round_end(draw_note)
	else:
		_show_round_end("Defeat. Feed, train, and try the round again!")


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
		# The sim times out into a draw; calling it a clean defeat would
		# contradict the "Draw!" line already on screen, but the round is
		# still lost — the note keeps the two stories straight.
		_resolve_battle_outcome(
			winner,
			"%s's bout ended in a draw. The round is lost — restock and retry!" % flow.raise.name
		)
		return
	_resolve_battle_outcome(winner)


## Builds the three deterministic reward cards from the pending draft. The
## options come straight from RewardDraft.generate via the flow — the panel
## never invents prizes.
func _show_draft() -> void:
	_clear_draft_cards()
	var row := get_node("DraftPanel/DraftBox/DraftRow") as HBoxContainer
	var options := flow.reward_options()
	for i in options.size():
		var card := PanelContainer.new()
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(200, 0)
		card.add_child(box)
		var title := Label.new()
		title.text = "Option %s" % char(65 + i)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(title)
		var desc := Label.new()
		desc.text = _option_text(options[i])
		desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(desc)
		var claim := Button.new()
		claim.text = "Claim"
		claim.pressed.connect(claim_draft.bind(i))
		box.add_child(claim)
		row.add_child(card)
		_draft_cards.append(card)
	_show("DraftPanel")


func _clear_draft_cards() -> void:
	var row := get_node("DraftPanel/DraftBox/DraftRow") as HBoxContainer
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	_draft_cards.clear()


static func _option_text(option: Array) -> String:
	var parts: Array[String] = []
	for entry in option:
		parts.append("+%d %s" % [entry["amount"], _food_label(entry["food"])])
	return ", ".join(parts)


## Claims the drafted reward at `option_index` (one-shot per win). A successful
## claim restocks the real inventory and returns the player to the hub.
func claim_draft(option_index: int) -> bool:
	if flow == null or not flow.can_claim_reward():
		return false
	if not flow.claim_reward(option_index):
		return false
	raise_log_text.text = "Stocked up! The draft is spent."
	_show("HubPanel")
	refresh_hub()
	return true


## Test/inspection surface: number of drafted reward cards.
func draft_card_count() -> int:
	return _draft_cards.size()


## Test/inspection surface: the visible text of each draft card.
func draft_texts() -> Array[String]:
	var row := get_node("DraftPanel/DraftBox/DraftRow") as HBoxContainer
	var texts: Array[String] = []
	for card in row.get_children():
		var box := (card as PanelContainer).get_child(0) as VBoxContainer
		texts.append(
			"%s\n%s" % [(box.get_child(0) as Label).text, (box.get_child(1) as Label).text]
		)
	return texts


## The run-end summary: everything it reports is read from the finished flow —
## champion runs and defeated runs get visibly different treatment.
func _summary_text() -> String:
	var stocks_lost: int = flow.config.get_stocks() - flow.stocks
	var form := flow.raise.evolution_name
	if form == "":
		form = "no evolution yet"
	if flow.champion:
		return (
			"CHAMPION!\n%s took the title!\nRounds won: %d · Stocks left: %d · Final form: %s"
			% [flow.raise.name, flow.rounds_won, flow.stocks, form]
		)
	return (
		"The season ends here.\nRounds won: %d · Stocks left: %d · Stocks lost: %d · Final form: %s"
		% [flow.rounds_won, flow.stocks, stocks_lost, form]
	)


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


## Full AI-assisted season through the real UI path (headless-test parity with
## the slice playthrough): battles via tick(), rewards auto-claimed (option 0),
## defeats retried while stocks last. Returns "OK: ..." or "FAIL: ...".
func run_headless_playthrough() -> String:
	start_game("Rusty")
	var rounds := 0
	while flow != null and not flow.season_over:
		rounds += 1
		if rounds > 100:
			return "FAIL: season did not finish"
		begin_battle()
		for i in 20000:
			tick(1.0 / 30.0)
			if current_panel() != "battle":
				break
		if current_panel() == "battle":
			return "FAIL: battle did not finish"
		if current_panel() == "draft":
			claim_draft(0)
	return "OK: playthrough complete, champion=%s" % flow.champion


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
