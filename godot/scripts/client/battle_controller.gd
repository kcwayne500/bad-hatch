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

var log_label: Label = null
var finished := false
var winner = null

var _events: Array = []
var _commands: Array = []
var _playhead := 0.0
var _cursor := 0
var _sides := {}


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


## Convenience wiring for the battle scene: look up the named view nodes,
## assign sprite frames and start the replay in one call.
func setup(player_frames: SpriteFrames, enemy_frames: SpriteFrames, config: BattleConfig) -> void:
	var player := get_node("Player") as AnimatedSprite2D
	var enemy := get_node("Enemy") as AnimatedSprite2D
	if player == null or enemy == null:
		return
	player.sprite_frames = player_frames
	enemy.sprite_frames = enemy_frames
	log_label = get_node("Log") as Label
	begin(config)
	register_sides_from_spawns(
		player, get_node("PlayerHp") as Range, enemy, get_node("EnemyHp") as Range
	)


## Pixel-art presentation for one side: nearest filtering (Godot's default is
## linear, which blurs small upscaled art into mush), the species' integer
## scale, and the sprite raised so its feet sit on the shared ground line. Safe
## to call any time after setup; nothing renders until advance().
func dress(side: String, dir: String, scale: int) -> void:
	var sprite := get_node(side) as AnimatedSprite2D
	if sprite == null:
		return
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(scale, scale)
	sprite.position.y = PetArt.ground_offset(dir, scale)


func _apply(command) -> void:
	if command is BattleDirector.PlayAnimCommand:
		_play_anim(command.pet, command.anim)
	elif command is BattleDirector.HpCommand:
		var side: Array = _sides.get(command.pet, [])
		if side.size() > 0 and command.max_hp > 0.0:
			side[1].max_value = command.max_hp
			side[1].value = command.hp
	elif command is BattleDirector.LogCommand:
		if log_label != null:
			log_label.text = command.message
	elif command is BattleDirector.BattleEndCommand:
		winner = command.winner
		finished = true


func _play_anim(pet_id: int, anim: String) -> void:
	var side: Array = _sides.get(pet_id, [])
	if side.size() == 0:
		return
	var sprite: AnimatedSprite2D = side[0]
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
