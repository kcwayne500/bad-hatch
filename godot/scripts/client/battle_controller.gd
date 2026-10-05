class_name BattleController
extends Node
## Slice battle presentation, ported from BattleController.cs. Runs the sim
## to completion at begin(), maps the event stream to ViewCommands via
## BattleDirector.map(), then replays those commands at 30 ticks/sec into the
## registered views (AnimatedSprite2D per pet, HP bar per pet, one log label).
## Loop semantics come from each species manifest.json: loopers (idle/walk/
## attack) dedupe, one-shots (hurt/ko) return to idle — except ko, which is
## terminal.

const TICKS_PER_SECOND := 30.0
const KO_ANIM := "ko"

# Sim cap for the presentation layer. Far above any slice battle, but still a
# cap: an unresolved fight becomes a draw rather than replaying forever.
const SIM_TICK_LIMIT := 1000

# Screen mapping for the bird's-eye arena (spec FR7/AC9): sim-space spans the
# whole painted floor, sim-space y reads as depth (smaller y = closer to
# camera). Left/right keep ~120px margins so wall-retreating sprites stay
# fully visible; the depth band stops just under the framed log box so even
# far-edge pets keep their heads on screen.
const SCREEN_LEFT := 120.0
const SCREEN_RIGHT := 1032.0
const SCREEN_FRONT := 635.0
const SCREEN_BACK := 185.0
## Team ring colors under each combatant (Digimon-style team identification).
const RING_TEAM_A := Color(0.35, 0.65, 1.0, 0.85)
const RING_TEAM_B := Color(1.0, 0.42, 0.32, 0.85)
## Presentation-only minimum on-screen gap between combatant sprites. The sim
## lets melee pets stop at attack_range (well under a sprite width), so the
## view must push sprites apart or engaged pets render as one blob. The floor
## applies to tiny sprites; normal combatants are separated by their actual
## idle-frame widths. The sim never sees this — it only affects drawing.
const MIN_VISUAL_GAP := 96.0
const VISUAL_MARGIN := 10.0

var log_label: Label = null
var finished := false
var winner = null
## The per-combatant HUD (name + HP rows + round indicator); null for the
## legacy fixed-side path.
var hud: BattleHud = null
var _backdrop: ArenaBackdrop = null

var _events: Array = []
var _commands: Array = []
var _playhead := 0.0
var _cursor := 0
var _sides := {}
var _combatants: Array = []  # [{id, sprite, ring, world_pos, raise, ring_color}]
var _bounds: ArenaBounds = null


## Run the deterministic sim to completion and prepare the replay.
func begin(config: BattleConfig) -> void:
	var sim := Simulator.new(config)
	var result := sim.run_to_completion(SIM_TICK_LIMIT)
	_events = sim.events
	_commands = BattleDirector.map(_events)
	_playhead = 0.0
	_cursor = 0
	_sides = {}
	finished = false
	winner = result.winner


## Map pet ids from SpawnedEvents (team A first) to view widgets, mirroring
## the Unity registration of player/enemy sides.
func register_sides_from_spawns(
	player_anim: AnimatedSprite2D, player_hp: Range, enemy_anim: AnimatedSprite2D, enemy_hp: Range
) -> void:
	var views := [[player_anim, player_hp], [enemy_anim, enemy_hp]]
	var index := 0
	for event in _events:
		if event is BattleEvents.SpawnedEvent:
			_sides[event.pet.id] = views[index]
			index += 1


## Season path (spec FR7/AC8): one sprite + HUD row per spawned combatant
## (team A first, matching world.gd placement), a round indicator, and
## sprite travel driven by MoveCommands — the deterministic sim is a
## free-movement arena, so the view must show pets actually moving.
func setup_team(
	frames_list: Array, config: BattleConfig, round_index: int, round_count: int
) -> void:
	hud = get_node_or_null("Hud") as BattleHud
	log_label = get_node_or_null("LogPanel/Log") as Label
	if hud != null:
		_hide_legacy_side_ui()
	begin(config)
	_bounds = config.bounds
	var backdrop := arena_backdrop()
	if backdrop != null:
		backdrop.apply_stage(ArenaBackdrop.stage_for_round(round_index))
	var frames_index := 0
	var descriptors := []
	for event in _events:
		var spawned := event as BattleEvents.SpawnedEvent
		if spawned == null:
			continue
		var pet := spawned.pet
		var ring_color := RING_TEAM_A if pet.team == BattleEnums.Team.A else RING_TEAM_B
		var ring := Sprite2D.new()
		ring.texture = _ring_texture(ring_color)
		add_child(ring)
		var sprite := AnimatedSprite2D.new()
		sprite.name = "Combatant%d" % pet.id
		if frames_index < frames_list.size():
			sprite.sprite_frames = frames_list[frames_index]
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Creature art faces right by default; team B turns to face team A.
		sprite.flip_h = pet.team == BattleEnums.Team.B
		add_child(sprite)
		(
			_combatants
			. append(
				{
					"id": pet.id,
					"sprite": sprite,
					"ring": ring,
					"ring_color": ring_color,
					"world_pos": pet.position,
					"raise": 0.0,
				}
			)
		)
		_place_combatant(_combatants.back())
		(
			descriptors
			. append(
				{
					"id": pet.id,
					"name": pet.config.name,
					"team": pet.team,
					"max_hp": pet.config.stats.max_hp,
				}
			)
		)
		frames_index += 1
	if hud != null:
		hud.set_combatants(descriptors)
		hud.set_round(round_index, round_count)


## Pixel-art dressing for one combatant (see dress()): nearest filtering, the
## species' integer scale, and a vertical raise so its feet sit on the mapped
## ground point instead of the sprite centre.
func dress_combatant(index: int, dir: String, scale: int) -> void:
	if index >= _combatants.size():
		return
	var entry: Dictionary = _combatants[index]
	var sprite: AnimatedSprite2D = entry["sprite"]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(scale, scale)
	entry["raise"] = PetArt.GROUND_Y - PetArt.ground_offset(dir, scale)
	_place_combatant(entry)


func _place_combatant(_entry: Dictionary) -> void:
	_layout_sprites()


## Screen-space layout: every world position maps onto the fighting strip,
## then a presentation-only pass pushes overlapping sprites apart along x so
## engaged pets read as two creatures. Sim positions stay authoritative — the
## separation never feeds back into the sim.
func _layout_sprites() -> void:
	var positions: Array = []
	var half_widths: Array = []
	for entry in _combatants:
		positions.append(_world_to_screen(entry["world_pos"]))
		half_widths.append(_sprite_half_width(entry))
	for i in positions.size():
		for j in range(i + 1, positions.size()):
			var needed: float = maxf(
				MIN_VISUAL_GAP, half_widths[i] + half_widths[j] + VISUAL_MARGIN
			)
			var gap: float = needed - absf(positions[j].x - positions[i].x)
			if gap > 0.0:
				var dir := 1.0 if positions[j].x >= positions[i].x else -1.0
				positions[i].x -= dir * gap / 2.0
				positions[j].x += dir * gap / 2.0
	# The push itself can carry sprites past the fighting strip's side
	# margins; clamp afterwards so retreating pets never leave the floor.
	for position in positions:
		position.x = clampf(position.x, SCREEN_LEFT, SCREEN_RIGHT)
	for i in _combatants.size():
		var entry: Dictionary = _combatants[i]
		var sprite: AnimatedSprite2D = entry["sprite"]
		sprite.position = Vector2(positions[i].x, positions[i].y - entry["raise"])
		sprite.z_index = 100 - roundi(entry["world_pos"].y * 10.0)
		# The team ring marks the pet's feet on the floor: an ellipse squashed
		# for perspective, one depth step behind its sprite so the pet reads as
		# standing ON the ring.
		var ring: Sprite2D = entry["ring"]
		var diameter: float = half_widths[i] * 2.5
		ring.scale = Vector2(diameter, diameter * 0.4) / 128.0
		ring.position = positions[i]
		ring.z_index = 99 - roundi(entry["world_pos"].y * 10.0)


## A soft radial ring used for team identification under each combatant.
static func _ring_texture(color: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.6, 0.82, 1.0])
	gradient.colors = PackedColorArray(
		[
			Color(color, 0.0),
			Color(color, 0.25),
			Color(color, 0.9),
			Color(color, 0.0),
		]
	)
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 128
	tex.height = 128
	return tex


## Half the on-screen width of a combatant's idle frame (sprites are centred
## on their position), so separation accounts for how wide the creature is.
func _sprite_half_width(entry: Dictionary) -> float:
	var sprite: AnimatedSprite2D = entry["sprite"]
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation("idle"):
		return MIN_VISUAL_GAP / 2.0
	var tex := sprite.sprite_frames.get_frame_texture("idle", 0)
	return tex.get_width() * sprite.scale.x / 2.0


func _world_to_screen(pos: Vector2) -> Vector2:
	var clamped := pos.clamp(Vector2.ZERO, Vector2(_bounds.width, _bounds.height))
	return Vector2(
		remap(clamped.x, 0.0, _bounds.width, SCREEN_LEFT, SCREEN_RIGHT),
		remap(clamped.y, 0.0, _bounds.height, SCREEN_FRONT, SCREEN_BACK)
	)


## Test/inspection surface: number of spawned combatant sprites.
func combatant_count() -> int:
	return _combatants.size()


## Test/inspection surface: whether the sprite at `index` is flipped to face
## left (team B) or keeps the art's right-facing default (team A).
func combatant_facing(index: int) -> bool:
	var sprite: AnimatedSprite2D = _combatants[index]["sprite"]
	return sprite.flip_h


## Test/inspection surface: half the on-screen width of the sprite at `index`.
func combatant_half_width(index: int) -> float:
	return _sprite_half_width(_combatants[index])


## Test/inspection surface: the team ring color of the combatant at `index`.
func combatant_ring_color(index: int) -> Color:
	return _combatants[index]["ring_color"]


## Test/inspection surface: current floor position of each team ring, in
## spawn order.
func combatant_ring_positions() -> Array:
	var positions: Array = []
	for entry in _combatants:
		positions.append((entry["ring"] as Sprite2D).position)
	return positions


## Test/inspection surface: current screen position of every combatant sprite,
## in spawn order.
func combatant_positions() -> Array:
	var positions := []
	for entry in _combatants:
		positions.append((entry["sprite"] as AnimatedSprite2D).position)
	return positions


## Test/inspection surface: the round indicator text ("" when no HUD).
func round_text() -> String:
	return hud.round_text() if hud != null else ""


## The painted bird's-eye floor (spec FR7/AC9), or null when the battle scene
## ships without one.
func arena_backdrop() -> ArenaBackdrop:
	if _backdrop == null:
		_backdrop = get_node_or_null("ArenaBackdrop") as ArenaBackdrop
	return _backdrop


## Advance playback by the given wall-clock seconds.
func advance(seconds: float) -> void:
	if finished:
		return
	_playhead += seconds * TICKS_PER_SECOND
	while _cursor < _commands.size() and _commands[_cursor].tick <= _playhead:
		_apply(_commands[_cursor])
		_cursor += 1
	if _cursor >= _commands.size():
		finished = true


## The fixed-side Player/Enemy fixtures and the top log panel are legacy
## slice-era presentation: the team path renders per-combatant sprites, its
## own HUD rows, and routes logs to the hub's bottom strip, so the stale
## nodes must not keep drawing full-HP bars over the arena (review fixes).
func _hide_legacy_side_ui() -> void:
	for legacy_name in ["Player", "PlayerHp", "Enemy", "EnemyHp", "LogPanel"]:
		var legacy := get_node_or_null(legacy_name) as Node
		if legacy != null:
			legacy.visible = false


## Convenience wiring for the battle scene: look up the named view nodes,
## assign sprite frames and start the replay in one call.
func setup(player_frames: SpriteFrames, enemy_frames: SpriteFrames, config: BattleConfig) -> void:
	var player := get_node("Player") as AnimatedSprite2D
	var enemy := get_node("Enemy") as AnimatedSprite2D
	if player == null or enemy == null:
		return
	player.sprite_frames = player_frames
	enemy.sprite_frames = enemy_frames
	log_label = get_node("LogPanel/Log") as Label
	begin(config)
	register_sides_from_spawns(
		player, get_node("PlayerHp") as Range, enemy, get_node("EnemyHp") as Range
	)


func _apply(command) -> void:
	if command is BattleDirector.PlayAnimCommand:
		_play_anim(command.pet, command.anim)
	elif command is BattleDirector.HpCommand:
		var side: Array = _sides.get(command.pet, [])
		if side.size() > 0 and command.max_hp > 0.0:
			side[1].max_value = command.max_hp
			side[1].value = command.hp
		if hud != null:
			hud.set_hp(command.pet, command.hp, command.max_hp)
	elif command is BattleDirector.MoveCommand:
		for entry in _combatants:
			if entry["id"] == command.pet:
				entry["world_pos"] = command.pos
				_place_combatant(entry)
				break
	elif command is BattleDirector.LogCommand:
		if log_label != null:
			log_label.text = command.message
	elif command is BattleDirector.BattleEndCommand:
		winner = command.winner
		finished = true


func _play_anim(pet_id: int, anim: String) -> void:
	var side: Array = _sides.get(pet_id, [])
	var sprite: AnimatedSprite2D = side[0] if side.size() > 0 else _combatant_sprite(pet_id)
	if sprite == null:
		return
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return
	# Loop semantics live in manifest.json (SpriteFramesBuilder applies them),
	# so ask the resource instead of keeping a second list in sync here.
	var loops := sprite.sprite_frames.get_animation_loop(anim)
	if loops and sprite.animation == anim and sprite.is_playing():
		return
	sprite.play(anim)
	if not loops:
		if not sprite.animation_finished.is_connected(_on_one_shot_finished):
			sprite.animation_finished.connect(_on_one_shot_finished.bind(sprite))


func _on_one_shot_finished(sprite: AnimatedSprite2D) -> void:
	# A knockout is terminal: returning the loser to idle seconds after it died
	# would erase the decisive moment of the fight.
	if sprite.animation == KO_ANIM:
		return
	sprite.play("idle")


func _combatant_sprite(pet_id: int) -> AnimatedSprite2D:
	for entry in _combatants:
		if entry["id"] == pet_id:
			return entry["sprite"]
	return null
