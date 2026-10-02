class_name SliceFlowPanel
extends Control
## Playable-slice flow glue, ported from SliceFlowPanel.cs. Owns a SliceFlow
## and shows exactly one panel at a time: Name → Raise → Battle → (Raise |
## End). All rules live in the sim; this class only moves UI state. Playback
## is advanced by tick(delta) so the same code runs in _process and in
## headless tests.

const BATTLE_SCENE := "res://scenes/battle.tscn"
const PLAYER_ART := "res://art/Hamster"
## The player is drawn as a hamster, so it must also raise as one: naming it a
## fox evolution ("Feral Fox") while a hamster sprite stands in the arena reads
## as a bug to the player.
const PLAYER_SPECIES := PetConfig.Species.HAMSTER
const OPPONENT_ART := ["res://art/Hamster", "res://art/FoxFrost", "res://art/FoxChampion"]

# Longest single playback step. A hitch (first frame, GC, alt-tab) must not
# dump the whole command stream into one frame — following the fight at 1x is
# a hard requirement, so playback is time-clamped and catches up next frame.
const MAX_STEP_SECONDS := 0.1

const REWARD_DIR := "RaisePanel/RewardPanel/"

const _FOOD_TYPES := [DietPoints.FoodType.MEAT, DietPoints.FoodType.FISH, DietPoints.FoodType.GRAIN]

var flow: SliceFlow = null
var battle: BattleController = null
var name_input: LineEdit
var raise_log_text: Label
var hunger_text: Label
var energy_text: Label
var day_text: Label
var food_stock_text: Label
var lean_text: Label
var battle_log_text: Label
var form_text: Label
var end_text: Label

var reward_panel: Control
var _food_buttons := {}
var _reward_buttons := {}

var _panels := {}
var _battle_host: Node = null
var _reported := true


## Default starter stats for the slice (C# PlayerBaseStats). Lives with the
## panel because it is the only caller; RaiseState owns the rules. Armor starts
## at 0.10 so the TANK branch's +30% armor is a real stat move rather than
## 0.0 * 1.3.
static func default_base_stats() -> PetStats:
	return PetStats.new(100.0, 10.0, 15, 1.0, 0.5, 0.1, 0.0)


func _ready() -> void:
	name_input = get_node("NamePanel/NameInput") as LineEdit
	raise_log_text = get_node("RaisePanel/RaiseLog") as Label
	hunger_text = get_node("RaisePanel/Hunger") as Label
	energy_text = get_node("RaisePanel/Energy") as Label
	day_text = get_node("RaisePanel/Day") as Label
	food_stock_text = get_node("RaisePanel/FoodStock") as Label
	lean_text = get_node("RaisePanel/Lean") as Label
	reward_panel = get_node("RaisePanel/RewardPanel") as Control
	battle_log_text = get_node("BattlePanel/BattleLog") as Label
	form_text = get_node("BattlePanel/FormLabel") as Label
	end_text = get_node("EndPanel/End") as Label
	_battle_host = get_node("BattlePanel/BattleHost")
	for panel_name in ["NamePanel", "RaisePanel", "BattlePanel", "EndPanel"]:
		_panels[panel_name] = get_node(panel_name) as Control
	_connect("NamePanel/StartButton", _on_start_pressed)
	for food_type in _FOOD_TYPES:
		_food_buttons[food_type] = get_node("RaisePanel/" + _feed_name(food_type)) as Button
		_connect("RaisePanel/" + _feed_name(food_type), feed_food.bind(food_type))
		_reward_buttons[food_type] = get_node(REWARD_DIR + _reward_name(food_type)) as Button
		_connect(REWARD_DIR + _reward_name(food_type), _claim_reward.bind(food_type))
	_connect("RaisePanel/TrainButton", train)
	_connect("RaisePanel/BattleButton", begin_battle)
	_connect("EndPanel/RetryButton", retry)
	_show("NamePanel")


static func _food_label(food_type: DietPoints.FoodType) -> String:
	if food_type == DietPoints.FoodType.FISH:
		return "Fish"
	if food_type == DietPoints.FoodType.GRAIN:
		return "Grain"
	return "Meat"


static func _feed_name(food_type: DietPoints.FoodType) -> String:
	return "Feed%sButton" % _food_label(food_type)


static func _reward_name(food_type: DietPoints.FoodType) -> String:
	return "Reward%sButton" % _food_label(food_type)


func _connect(path: String, handler: Callable) -> void:
	var button := get_node(path) as Button
	if button != null and not button.pressed.is_connected(handler):
		button.pressed.connect(handler)


func _on_start_pressed() -> void:
	start_game(name_input.text if name_input != null else "")


## Begin a run. An empty/whitespace name falls back to "Rusty" (C# parity).
func start_game(pet_name: String = "") -> void:
	var chosen := pet_name.strip_edges() if pet_name != "" else ""
	flow = SliceFlow.new(default_base_stats(), chosen if chosen != "" else "Rusty", PLAYER_SPECIES)
	raise_log_text.text = "%s joins the arena!" % flow.raise.name
	_show("RaisePanel")
	refresh_raise()


## Feed one specific food. The diet is hidden until a single food clearly
## leads, so the player learns it by watching the lean hint appear rather than
## by reading a points table.
func feed_food(food_type: DietPoints.FoodType) -> void:
	if flow == null:
		return
	var label := _food_label(food_type)
	if not flow.raise.food_inventory.has_stock(food_type):
		raise_log_text.text = "No %s left." % label
		refresh_raise()
		return
	var ok := flow.raise.feed(food_type)
	if ok:
		raise_log_text.text = "%s eats happily (%s)." % [flow.raise.name, label]
	else:
		raise_log_text.text = "Not hungry right now."
	refresh_raise()


## Post-win restock. Picking the food is the run's only diet decision between
## rounds, which is what makes a food build a build rather than a default.
func _claim_reward(food_type: DietPoints.FoodType) -> void:
	if flow == null or not flow.can_claim_reward():
		return
	flow.claim_reward(food_type)
	var amount: int = SliceFlow.REWARD_FOOD_AMOUNT
	raise_log_text.text = "Stocked up: +%d %s." % [amount, _food_label(food_type)]
	refresh_raise()


func train() -> void:
	if flow == null:
		return
	var ok := flow.raise.train()
	if ok:
		raise_log_text.text = "Training pays off (+%d power)." % RaiseState.POWER_PER_TRAIN
	else:
		# Energy has no regeneration in the slice, so feeding cannot help here —
		# saying otherwise would send the player in circles.
		raise_log_text.text = "%s is too tired to train. Rest is coming soon." % flow.raise.name
	refresh_raise()


func refresh_raise() -> void:
	if flow == null:
		return
	hunger_text.text = "Hunger %d/%d" % [roundi(flow.raise.hunger), roundi(RaiseState.HUNGER_MAX)]
	energy_text.text = "Energy %d/%d" % [roundi(flow.raise.energy), roundi(RaiseState.ENERGY_MAX)]
	day_text.text = "Day %d — next: %s" % [flow.raise.day, flow.opponent_name]

	var stock := flow.raise.food_inventory
	var parts: Array[String] = []
	for food_type in [
		DietPoints.FoodType.MEAT, DietPoints.FoodType.FISH, DietPoints.FoodType.GRAIN
	]:
		var amount: int = stock.get_stock(food_type)
		parts.append("%s %d" % [_food_label(food_type), amount])
		var button: Button = _food_buttons[food_type]
		if button != null:
			# Disabling at zero stock is the whole stock system made legible:
			# the player can see the cost of a diet without a counter.
			button.disabled = amount <= 0
			button.text = "Feed %s (%d)" % [_food_label(food_type), amount]
	food_stock_text.text = "   ".join(parts)

	# The lean hint is deliberately vague: it tells you a direction is forming
	# without handing over the exact branch, so the evolution is still a reveal.
	if flow.raise.diet_points.has_clear_lead():
		lean_text.text = "Something is taking shape..."
	else:
		lean_text.text = ""

	if reward_panel != null:
		reward_panel.visible = flow.can_claim_reward()
		for food_type in _reward_buttons:
			var reward_button: Button = _reward_buttons[food_type]
			if reward_button != null:
				reward_button.disabled = not flow.can_claim_reward()

	if flow.raise.has_evolved() and flow.raise.evolution_name != "":
		lean_text.text = "Now a %s." % flow.raise.evolution_name


func begin_battle() -> void:
	# The ladder is finite: once every rung is won there is no next opponent, so
	# refuse here instead of letting SliceFlow.next_battle() index past its end.
	if flow == null or flow.slice_complete:
		return
	_clear_battle()
	var packed := load(BATTLE_SCENE) as PackedScene
	battle = packed.instantiate() as BattleController
	_battle_host.add_child(battle)
	var player_frames := SpriteFramesBuilder.build(PLAYER_ART)
	var opponent_dir: String = OPPONENT_ART[flow.battle_index]
	battle.setup(player_frames, SpriteFramesBuilder.build(opponent_dir), flow.next_battle())
	battle.log_label = battle_log_text
	form_text.text = _form_summary()
	_reported = false
	_show("BattlePanel")


## Name and the three stats a diet branch can move. The fight announces the form
## the player actually raised, so a heavy-meat run reads differently on screen
## from a fast-fish one even though the sprite is the same.
func _form_summary() -> String:
	var stats: PetStats = flow.raise.effective_stats()
	var form_name: String = flow.raise.name
	if flow.raise.has_evolved() and flow.raise.evolution_name != "":
		form_name = flow.raise.evolution_name
	var hp: int = roundi(stats.max_hp)
	var atk: int = roundi(stats.attack_damage)
	return "%s · HP %d · ATK %d · SPD %.2f" % [form_name, hp, atk, stats.move_speed]


func _process(delta: float) -> void:
	tick(delta)


## Advance the battle replay; reports the outcome once the replay finishes.
func tick(delta: float) -> void:
	if flow == null or battle == null or battle.finished or _reported:
		return
	battle.advance(minf(delta, MAX_STEP_SECONDS))
	if not battle.finished:
		return
	_reported = true
	if battle.winner == null:
		# The sim times out into a draw; calling it a defeat would contradict
		# the "Draw!" line already on screen.
		end_text.text = "%s's bout ended in a draw. Try the next opponent." % flow.raise.name
		_show("EndPanel")
		return
	var won := flow.report_result(battle.winner)
	if flow.slice_complete:
		end_text.text = "Slice complete! %s is champion of the ladder." % flow.raise.name
		_show("EndPanel")
	elif won:
		raise_log_text.text = "Victory! Next opponent: %s." % flow.opponent_name
		_show("RaisePanel")
		refresh_raise()
	else:
		end_text.text = "Defeat. Feed and train, then try again!"
		_show("EndPanel")


func retry() -> void:
	end_text.text = ""
	if flow != null and flow.slice_complete:
		# The ladder is won — a retry means a brand-new run, not another rung.
		start_game(flow.raise.name)
		return
	_show("RaisePanel")
	refresh_raise()


## Headless playthrough used by the batch smoke test.
func run_headless_playthrough() -> String:
	start_game("Rusty")
	while flow.raise.train():
		pass
	for battle_number in SliceFlow.ladder.size():
		begin_battle()
		var guard := 0
		while not battle.finished and guard < 10000:
			battle.advance(1.0 / 30.0)
			guard += 1
		if not battle.finished:
			return "FAIL: battle did not finish"
		var advanced := flow.report_result(battle.winner)
		if not advanced and not flow.slice_complete:
			return "FAIL: lost ladder battle %d" % battle_number
		if not flow.slice_complete:
			_show("RaisePanel")
	if flow.slice_complete:
		end_text.text = "Slice complete! %s is champion of the ladder." % flow.raise.name
		_show("EndPanel")
		return "OK: playthrough complete, player=%s" % flow.raise.name
	return "FAIL: slice not complete after ladder"


## Visible panel name, e.g. "raise" — used by tests and the batch smoke test.
func current_panel() -> String:
	for panel_name in _panels:
		if _panels[panel_name].visible:
			return String(panel_name).replace("Panel", "").to_lower()
	return ""


func _show(panel_name: String) -> void:
	for other in _panels:
		_panels[other].visible = other == panel_name


func _clear_battle() -> void:
	if battle != null:
		# Detach first: queue_free() is deferred to end of frame, so the old
		# sprites would keep drawing under the new battle for the rest of it.
		_battle_host.remove_child(battle)
		battle.queue_free()
		battle = null
