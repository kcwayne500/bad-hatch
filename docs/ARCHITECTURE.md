# Battle Pets architecture

The entry point is `godot/project.godot` → `scenes/season.tscn` → `scripts/client/season_hub_panel.gd`. Godot 4.7.2 standard runs the entire client and game logic in GDScript with the GL Compatibility renderer. The assembly name in the project settings is historical. There is no managed runtime dependency in the game.

| Area | Implementation | Behavior available to reuse |
| --- | --- | --- |
| Raising | `raise_state.gd`, `food_inventory.gd`, `diet_points.gd` | A feed consumes one unit of stock, restores hunger and adds to diet. Training uses energy and increases attack. Successful actions advance the day. |
| Evolution | `raise_state.gd`, `evolution_branch.gd`, `pet_art.gd` | Three actions close an interval. At the third interval, the dominant diet selects Power, Speed or Tank once. Species breaks ties. The branch selects a name, stat modifiers and baked art. |
| Season | `season_flow.gd`, `season_config.gd`, `opponent_generator.gd`, `reward_draft.gd` | Seven rounds, two stocks. Early rounds are solo, rounds 5–7 add a stablemate. Stat budgets derive from juvenile base stats. Seeds vary by round and attempt. Wins lead to a food draft, retries consume a stock, and a championship loss ends the run. |
| Battles | `battle_director.gd`, `simulator.gd`, `world.gd`, `battle_events.gd`, `seeded_rng.gd` | SplitMix64 supplies deterministic battle rolls. Fixed ticks update targeting, movement, collision separation, attacks, projectiles and knockouts. Events feed both replay and reports. |
| Presentation | `season_hub_panel.gd`, `battle_controller.gd`, `battle_hud.gd`, `arena_backdrop.gd`, `season_theme.gd` | One root switches among naming, raising, battle playback, draft and summary panels. The controller renders event playback at 30 ticks per second, maps sim positions to a painted arena and selects frames and team rings. |
| Headless tooling | `scripts/cli/*`, `godot/samples/` | A single battle or an AI-played season uses the same sim. Seeds and batch reports support balance checks and repeatable regressions. |

## Creature and environment art

The player starts with a hamster. The UI uses a fixed season seed. Runtime generation builds opponent stats and chooses from committed appearances. Offline generation makes the pixels. The vendored C# generator in `tools/ppc/` samples a genome for a family and seed, builds anatomy, poses and rasterizes it, then emits atlas pages, genome JSON and clip manifests. `tools/ppc/bake_roster.ps1` defines the roster. `PetArt` maps species, branch and opponent slot to a directory. `SpriteFramesBuilder` reads the manifest and builds Godot animations from atlas regions. Integer scale and ground origin keep sprites aligned. The game has 11 baked roster directories, including two juveniles and six adult forms.

The meadow and hall are committed 1152×648 floor textures. Their ComfyUI pipeline and optional Python art scripts live under top-level `art/`. Rendering in the game requires neither model weights nor an image-generation service. The loose-frame Fox fixture and the sample quadruped exercise the import pipeline in tests.

## State lifetime and constraints

The season, inventory, diet and fight state live in memory. Starting a season constructs a fresh `RaiseState` and `SeasonFlow`. The CLI reads configuration and can write reports. There is no player save file, autosave, load scene, backend or offline clock. Closing or reloading loses progress. The local-JSON save described in older conductor documents is a proposal.

The sim, seed discipline, stat/food data, branch rules, replay events and atlas pipeline are useful foundations. The hub embeds a fixed species, player seed, panel paths and pixel-oriented arena placement. Dedicated mobile layouts, rest/energy recovery design, long-lived creature identity, persistence and migration need design work. Headless CLI runs emit resource-leak diagnostics at shutdown. See the baseline for test evidence. Original planning documents under `conductor/` record the earlier Unity migration and art experiments as well as shipped features.
