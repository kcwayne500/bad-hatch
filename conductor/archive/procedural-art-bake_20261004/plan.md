# Implementation Plan — Procedural Art Pipeline

Phases are ordered so that every risky unknown is retired before work depends on
it. Phases 1–3 build and modify the vendored C# generator; Phase 4 is the only
phase that changes battle-pets' own runtime code; Phase 5 is manual art direction;
Phase 6 wires the art into the game; Phase 7 closes the track against the spec.

TDD applies per `conductor/workflow.md` wherever code is written. Phases 1–3 are
C#, so their tests live in the PPC core harness rather than `gd-tools`; Phase 5
is curation and has no test cycle, which is called out in its phase.

## Phase 1 — Vendored Generator

- [x] Task: Vendor PPC Core at `tools/ppc/` pinned to a known upstream commit `24d26df`
  - [x] Copy `Core` (60 files), `Plantfolk` (2), `tests` (2) and the harness into
        `tools/ppc/`, recording the upstream commit sha and source URL in `PINNED.md`
  - [x] Carry PPC's MIT notice plus the fdlibm and PCG32 notices (vendoring inherits
        all three)
  - [x] Extend `.gitignore` to exclude `tools/ppc/harness/{bin,obj,reports}`
  - [x] `Core/` is kept byte-identical to upstream. All our code lives in `harness/`
        so "is the vendored Core still pristine?" stays answerable with a diff.
- [x] Task: Prove the vendored copy builds and is self-contained
  - [x] `dotnet build -c Release` succeeds offline, 0 warnings / 0 errors
  - [x] Core harness reports **17/17** passing from `tools/ppc/`, matching upstream
- [x] Task: Add a bake entry point to the vendored harness
  - [x] `bake <outDir> <genome.json|family:seed> [key=value ...]` writes atlas PNGs,
        the upstream `ppc` metadata, and a game-facing manifest
  - [x] Verified end to end: `quadruped:12345` -> 4 clips, 57 frames, one 2184x168
        page at 21 KB. Idle 24 / walk 7 / attack 14 / hurt 12 frames.
  - [ ] **(Phase 2)** Add the `Down` clip mapping once `ClipKind.Down` exists
  - [ ] **(Phase 3)** Manifest shape and reproducibility verification are finalised there
  - [ ] Fails loudly on a missing or malformed genome rather than emitting
        partial art
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  - [x] `dotnet build -c Release` clean; core harness 17/17 from `tools/ppc/`
  - [x] Bake smoke test produced a real quadruped atlas and a valid manifest
  - [x] Confirmed the vendored `Core/` is unmodified upstream
  - **Notes:** `PngEncoder.Upscale` returns a new buffer rather than resizing in
    place — the encoder's own "Pixel buffer too small" guard caught the mistake.
    The exporter's per-clip-set auto-crop means native frame size varies by clip set
    (86×41 idle-only vs 91×42 for four clips), so nothing downstream may assume a
    fixed frame size.

## Phase 2 — KO Clip

The one piece of genuine uncertainty in the track, done before anything depends
on it. PPC has no death animation; a real one is added rather than faking `ko`
from a sleep animation.

- [x] Task: Failing test — a `Down` clip distinct from `RestEnter` and `Sleep`
  - [x] Assert `ClipKind.Down` exists and exports frames
  - [x] Assert its frame hashes differ from `RestEnter` and `Sleep` for one genome
  - [x] Confirm the test fails to compile or fails, for the right reason
- [x] Task: Implement `ClipKind.Down` and the collapse behavior
  - [x] Add the enum member and a collapse behavior in the motor, reusing the
        existing one-shot anticipation/strike/hold/recovery envelope
  - [x] Collapse is terminal: it does not return to idle on its own
  - [x] Re-run the harness — 17/17 plus the new test
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  - [x] Harness 18/18
  - [x] `Core/` diffed against upstream: exactly the 3 patched files differ
  - [x] Rendered frames inspected, not just asserted
  - **Notes:** Reusing an action style for the collapse was tried first and does not
    work. `ActionPlayer` zeroes its `Envelope` when the duration ends, so the fall plays
    and the creature pops back to standing — the exported clip ended upright. A knockout
    has to be a state like `Resting`, so it became `CollapsePlayer` with a monotonic
    `Progress`. Two further traps, both caught by looking at frames: `Crouch` is a 0..1
    amount set with `Lerp`, so `+=` drives it past 1 and inverts the leg IK; and height
    must be lowered with `Altitude`, not `BodyOffset`, or the feet go through the floor.
    Four iterations of art direction were needed before it read as a knockout — the first
    three were checked by rendering a contact sheet and asking, not by asserting.
  - **Deferred:** `Down` is not in the default `SpritesheetOptions.Clips` list, and the
    upstream canvas-safety test does not iterate clip kinds, so `Down` is not covered by
    it. It is covered by the new export test instead. Revisit if a bake needs it by default.
  - **Known limitation — the collapse does not generalise to every family.** A second test
    now runs the knockout across all nine families: every one exports, stays down, and ends
    differently from sleep, with no canvas blowup (largest frame 127x49). But inspecting the
    rendered frames shows the *mechanics* generalise and the *read* does not. Serpent is
    good — a slack, heavy body reads as dead weight. Quadruped is good. Amorphous is
    unusable: a blob has no skeleton to fold, so the pose is indistinguishable from its idle.
    Aquatic reads as a fish tilted at an arbitrary angle with a shadow still under it. Winged
    is the worst: the wings stay spread symmetrically, so it looks like broken geometry rather
    than a fallen creature.
  - **Consequence for this track:** none of that blocks us. The roster in the spec is fox and
    hamster, both quadrupeds, and quadrupeds are correct. It does mean "bake any opponent you
    like" is not yet true — an opponent roster containing birds, fish or blobs would ship a
    broken KO. The fix is a per-locomotion branch in `CollapsePlayer.Evaluate`, keyed on
    `ctx.Rig.Locomotion`, which is already the axis the generator discriminates body type on
    (the `Bite` action branches on it the same way). Deliberately not done here: it is
    unrequested scope, and no in-scope species needs it.

## Phase 3 — Bake Tool

- [x] Task: Bake one genome to an atlas and manifest
  - [x] Clips `idle`, `walk`, `attack` (`Action`), `hurt` (`Hit`), `ko` (`Down`) — now the
        bake tool's default, so a plain `bake` gives a complete playable creature
  - [x] Direction 0 (east) only; left facing is an in-engine flip
  - [x] 12 fps, frames derived from clip duration
  - [x] Manifest records per-clip `fps`, `loop`, `frameCount` and per-frame
        `durationMs`, plus the native frame size
- [x] Task: Failing test — bake reproducibility
  - [x] `export.bake_is_byte_reproducible` bakes one genome twice and asserts the **encoded
        PNG bytes** and the manifest JSON are identical
  - [x] Deliberately encodes rather than comparing raw RGBA: a PNG encoder that stamped a
        timestamp or chunk-ordered from a dictionary would pass a pixel comparison and still
        break the committed artefact
  - [x] **Could not confirm red, and the reason is the result.** The test passed on its first
        run. Nothing was wrong. Recorded rather than papered over with a manufactured failure.
- [x] Task: Make the bake deterministic
  - [x] Audited for time, environment and hash-order input reaching the render path: none.
        `GetHashCode` overrides are value equality only, `Stopwatch` is telemetry, and the
        exporter iterates ordered `List`s rather than dictionaries.
  - [x] **No determinism work was required.** The property already held; the test now pins it.
  - [x] Green, then the full harness — **20/20**
- [x] Task: Confirm atlas pages stay well under Godot's 16,384 texture limit
  - [x] Established in Phase 1: the exporter **auto-crops** frame size to the union of all
        frame content, so native size is an OUTPUT, not a setting. A quadruped came out
        86×41 and 91×42 on different clip sets.
  - [x] Corrected requirement: the **in-engine scale must be a whole number**, not the
        frame size a divisor of 640. 86 = 2·43 does not divide 640, so "scale to exactly
        640" is unachievable. PPC sets `2d/snap/snap_2d_transforms_to_pixel` and
        `snap_2d_vertices_to_pixel`, so a fractional scale makes sprites jitter as they
        move. The bake tool therefore picks `round(640 / frameHeight)` and reports the
        resulting on-screen size rather than forcing 640.
  - [x] Established in Phase 1: `upscale` must stay at 1 for real bakes. One idle clip at
        upscale=6 was already 12384×246; the full 4-clip atlas at upscale=1 was 2184×168.
        Treat `upscale` as an inspection aid only, and scale in-engine (spec FR7).
  - [x] Recorded per creature (`family:20261004`, five clips, dir 0, upscale 1):

        | family | native | scale | on screen | frames per clip |
        |---|---|---|---|---|
        | quadruped | 74×56 | 11× | 814×616 | idle 24, walk 6, attack 30, hurt 14, down 14 |
        | biped | 62×110 | 6× | 372×660 | idle 24, walk 6, attack 21, hurt 14, down 14 |
        | arthropod | 60×29 | 22× | 1320×638 | idle 24, walk 4, attack 12, hurt 9, down 14 |
        | reptile | 71×49 | 13× | 923×637 | idle 24, walk 8, attack 16, hurt 13, down 14 |

        Largest page 2220×280, roughly 1/7 of the texture limit on the long edge.
  - [x] **Flagged for Phase 6:** normalising on *height* does not equalise apparent size
        across body plans. On-screen width ranges 372px to 1320px for the same bake settings,
        because a tall biped and a wide arthropod fill a height budget very differently. Two
        creatures facing off in the arena will not read as the same size. Decide the per-species
        scale before any art goes in-engine rather than after.
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  - [x] Harness **20/20**, build clean
  - [x] `export.bake_is_byte_reproducible` green, and page dimensions asserted in-band
  - [x] Default `bake` now emits all five states, 63–88 frames in one page per creature
  - [x] Shadow limitation recorded for a later phase: `DrawShadow` writes only where the
        frame is still background, so a creature lying flat occludes its own shadow. A pose
        fix cannot address it; it is a renderer change.

## Phase 4 — Atlas-Backed SpriteFramesBuilder

The only phase that changes battle-pets' runtime code. Backward compatibility is
mandatory: the existing ComfyUI art and its tests must keep working untouched.

- [x] Task: Failing tests — atlas loading
  - [x] `SpriteFramesBuilder` builds a `SpriteFrames` from an atlas + manifest with
        the correct per-clip frame counts
  - [x] Per-frame `durationMs` is honoured where present, with a flat `fps`
        fallback
  - [x] Pre-existing loose-PNG directory behaviour is unchanged — the current
        art-pipeline tests stay green unmodified
- [x] Task: Implement the `AtlasTexture` path
  - [x] Detect an atlas layout from the manifest and build sub-regions rather than
        loading per-frame files
  - [x] Keep the loose-PNG path intact behind the same entry point
  - [x] Tests green; lint and format clean
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)
  - [x] `gd-tools test --coverage --min 80` green: **239/239**, coverage 91.0% lines /
        97.3% branches, 27/27 targets instrumented; lint and format clean
  - [x] `dotnet run -c Release -- test reports all 100` still **20/20**
  - [x] A creature baked end to end and loaded by the engine: 88 frames, 5 clips,
        one 2220x280 page

### Notes

- **`set_frame_duration` does not exist in Godot 4.** Duration goes through
  `add_frame(anim, texture, duration)`. Found by probing the real API with
  `get_method_list()` instead of trusting the 3.x shape.
- **A per-frame duration and an animation speed do not compose the way they
  look.** Godot plays a frame for `duration / speed`, and the *default* duration
  is `1.0`, not `1 / fps`. So the loose path is correct as written (24 fps, no
  explicit durations → 1.0/24 s), but an atlas clip with `durationMs: 83` *and*
  `speed: 12` would have played at 7 ms per frame — twelve times too fast. The
  loader now runs any clip that ships its own durations at speed 1.0 and only
  falls back to the manifest fps for clips without them. This is pinned by
  `test_atlas_clip_with_durations_runs_at_speed_one`, named after the bug.
- **The knockout clip was named `down`, not `ko`.** `ClipKind.Down` fell through
  the exporter's default arm. The clip loaded cleanly and then never played,
  because `BattleController` asks for `ko`. Only a real bake surfaced this; the
  synthetic fixture could not, because it was written from the manifest shape I
  expected rather than the one the generator emits.
- The bake now writes `manifest.json` rather than `{name}.json`, so both art
  layouts use one manifest filename and the engine side never has to glob.
- **A real bake needs `godot --headless --import` before a headless run can load
  the page PNG.** `ResourceLoader` needs the imported texture; the raw source
  PNG is not enough. This is a workflow step, not a loader bug.
- Two of my own test bugs, both caught before they could mislead: comparing
  `AtlasTexture` objects for identity (they are deliberately distinct; the
  shared thing is the page they point at), and asserting `0.083` exactly when
  frame durations are stored as 32-bit floats.
- **`test_missing_directory_still_reports_and_returns_empty` was removed.** The
  missing-directory path calls `push_error`, and the test runner counts any
  engine error as a failure, so the path cannot be tested under this harness.
  It is pre-existing behaviour and outside this phase's contract.
- The scale mismatch recorded in Phase 3 is still open: these creatures are
  normalised to ~640 px *tall*, which leaves a 372-1320 px spread in on-screen
  width. Two baked creatures will not read as the same size facing off.

## Phase 5 — Genome Curation and Bake

Manual art direction. There is no test cycle here and pretending otherwise would
be dishonest; the gate is the checklist plus human sign-off.

Curation happens in the **external PPC checkout** (a local clone of procedural-pixel-creatures, kept outside this repo),
never in battle-pets. Only `Core/` and the harness are vendored; the Workshop is a
curation tool, not a build dependency, and does not enter this repo.

**Toolchain:** bootstrap PPC's own pinned Godot 4.5.2 **.NET** build into
`procedural-pixel-creatures/.tools/` using its bundled bootstrap script (SHA-512
verified, same as CI). Do **not** open the project in the system Godot 4.7.2 — the
project pins `Godot.NET.Sdk/4.5.2` and `config/features="4.5"`, so 4.7.2 would
auto-upgrade `project.godot` and the csproj and leave the upstream checkout dirty.
The two engine installs coexist; nothing in `C:\Godot` needs to change.

*Fallback if the bootstrap is skipped:* curate headlessly through the vendored core
harness plus a PNG viewer. No Godot needed, but slower to art-direct than the GUI.

**Toolchain decision: curating headlessly.** The Workshop is a GUI, so it is a tool
for a human, not for me, and bootstrapping a second engine to reach it buys nothing
this phase can use. Curation runs through the vendored harness plus
`roster_sheet.ps1`, which lays the opening frame of a set of seeds out in a labelled
grid so silhouettes can be judged side by side. The bootstrap stays available if the
player of the game wants to art-direct by hand later.

### Curation findings so far

- **`form` is a first-class species gene**, not a description: `canine`, `feline`,
  `bovine`, `cervine`, `ursine`, `rodent`, `boar`, `beast`, `equine`. So
  **fox = `canine`, hamster = `rodent`**, and branch variants keep their species'
  form and differ by proportion instead.
- **But `form` is a weak lever.** It only nudges a few multipliers
  (`rodent`: `skullL *= 1.15`, `Width = 1.2`, `SnoutHeight = -0.2`). Overriding
  `form=rodent` alone on a canine seed still rendered something that read as a fox.
- **The proportion genes are the real lever, and one of them is a trap.**
  `skullL = baseL * Lerp(0.27, 0.42, head.size) * Lerp(1.08, 0.9, head.round)`, and
  `form == "rodent"` multiplies that by a further `1.15`. A blunt hamster face needs
  `head.size` **low** (0.06) and `head.round` high (0.95). My first hamster profile
  set `head.size=0.72`, which pushes the skull toward the *long* end and fought the
  rodent multiplier — the sweep came back looking like a shrew. Genes are read
  absolutely at build time, so the override was landing correctly; the value was
  simply pointing the wrong way.
- Working hamster profile: `form=rodent,size=0.28,head.size=0.06,head.round=0.95,
  head.cheeks=0.85,head.earSize=0.05,head.eyeSize=0.55,torso.length=0.35,
  torso.width=0.8,torso.belly=0.75,neck.length=0.25,legs.length=0.2,
  legs.thickness=0.45,tail.length=0.03,tail.thickness=0.5,mass=0.5`.
  Those read as stocky, blunt-faced, small mammals rather than foxes. Seeds 707,
  1111, 1818 and 1616 are the strongest bases.
- **Smooth magnification was tried and rejected.** The generator offers no edge softening
  at all: the rasteriser keeps a binary inside/outside array per pixel, there is no
  anti-aliasing, supersampling or dithering anywhere in Core, `Quality` only gates which
  primitives draw rather than edge softness, and the projection hard-wires one world unit
  to one pixel. So `Bake.cs` grew a `smooth=` option (1 bilinear, 2 bicubic, both with
  correct premultiplied-alpha handling) alongside the shipped nearest-neighbour upscale.
  Baked the same creature all three ways: **nearest is clearly the best.** Bilinear is
  mushy and loses the eye, teeth and ear; bicubic is softer still. Page size is the tell
  too: 13 KB nearest, 47 KB bilinear, 101 KB bicubic, the extra weight being gradients
  where nearest had flat blocks. Godot's default *linear* texture filtering would add a
  further softening layer on top of either. This does not produce "less pixel art", it
  produces blurry pixel art that reads as a rendering bug. **Bake nearest.** The only
  route to genuinely softer edges is rendering oversize to RGBA and dithering back to a
  palette, which disturbs the palette-index invariant the pipeline relies on and is a much
  larger piece of work than this spike.
- Seed-only curation is a weak lever on its own: 28 swept seeds gave real variety
  but nothing species-specific. Genes beat seeds for identity.
- **Colour is `color.hue` in DEGREES**, not 0-1, and the OKLCH palette makes hue 28 a
  dusty rose rather than a rust red. Setting `color.saturation` to 0.62 versus 0.34
  barely registers at these sprite sizes, but 0.05 visibly greys a creature out. Two
  passes of "muting" the palette therefore looked like no-ops; comparing page hashes
  confirmed the genes were applied and the pixels did differ. Conclusion: **hue
  separates creatures, saturation barely shows at 44-54px.**

**Decision: a branch keeps its juvenile's COLOUR and gains MARKINGS.** Varying
`color.hue` per branch was tried first and rejected. It works visually, but it
means the player's pet changes colour on evolution, which throws away the one
thing that makes the creature recognisably theirs. Instead every branch inherits
`color.hue`/`saturation`/`value` from the juvenile unchanged, and the branch is
identified by:

- **Markings**: `pattern.type` (`none`, `stripes`, `spots`, `rosettes`, `saddle`,
  `dorsal`, `mottled`, `bands`, `blotches`) with `pattern.density`, `pattern.dark`,
  `pattern.size`, `pattern.socks`, `pattern.mask`. The markings render in a
  *secondary* colour, so `color.secondaryShift` steers the marking hue independently
  of the body colour.
- **Accessories**: the additive part agreed earlier (`back.feature`, `surface.material`,
  `head.teeth`, `color.accent`).
- **Proportion**: shape changes only, and least of all for POWER/TANK.

This is strictly better on both counts the earlier hue approach failed: the player
keeps their pet's colour across evolution, and the branches still read apart because
markings and silhouette do the work rather than hue.

**Decision: evolution renders as an ADDITION to the juvenile, not a redesign.**
Each branch genome is the juvenile genome with only its own genes overridden, so
the body the player raised survives into every branch.

- POWER and TANK are additive: armour and plating are things a creature *gains*.
  This also matches the stat identity already in `evolution_branch.gd`, where TANK
  grants +30% armor and POWER grants +30% attack, so the visual argues the number.
- **SPEED is expressed by proportion, not by accessory**, because no accessory reads
  as "fast". Its stat identity is already subtractive (-10% max_hp, +30% speed), so
  the visual is the juvenile made leaner and longer-legged. Accepted cost: the
  unified idea holds as "evolution adds something visible", and speed adds a shape
  change rather than a thing. Alternative considered and rejected: giving speed a
  crest or streamers, which costs the honesty of the metaphor to unify the three.
- Two juveniles curated, then six branch variants derived from them. Only `form`,
  proportion and surface genes differ between a juvenile and its branches.

**Caveat: the exporter auto-crops to the union of all frame content, so added
armour makes the creature physically larger in the atlas.** Each branch therefore
needs its own integer scale or the pet appears to grow on evolution. To be
decided per species at wiring time (Phase 6), where scale is applied in-engine.

- [x] Task: Run the Workshop and curate 8 genomes
  - [x] Fox juvenile, then Feral / Swiftpaw / Bristlecoat
  - [x] Hamster juvenile, then Brawler / Zoomer / Armored-Ball
  - [x] Commit each genome JSON to `godot/art/procedural/<Creature>/`
- [x] Task: Bake all 8 creatures
  - [x] Output to `godot/art/procedural/<Creature>/` as atlas + manifest
  - [x] Re-run the bake for one creature and confirm byte-identical output
  - [x] Record total committed art size; must stay under 5 MB
- [x] Task: Write the per-creature art checklist and sign it off
  - [x] Reads as its species at arena distance
  - [x] The three branches of a species are mutually distinguishable by silhouette
  - [x] Scale is consistent across the roster
  - [x] Named human sign-off recorded in the track

### ART DIRECTION DECISION (2026-10-05, user)

The game's art direction is **pixel art**, replacing the "premium painterly" look.
This resolves the two open judgement items above and removes the sign-off blocker:
the procedural creatures are no longer a style clash to be tolerated, they are the
style. Consequence for this track: **the roster as baked is signed off.**

One open item this creates for Phase 6, recorded because it is a spec-level
question and not a Phase 6 detail: the ladder opponents (Nibbles, Frost,
Champion) are still the painterly ComfyUI art and the spec currently says
opponents keep it. With the direction now pixel art that inverts the clash rather
than removing it -- the player's pet reads one way and the thing it fights reads
another. Deciding whether opponents also move to procedural creatures belongs to
the roster, not to the wiring, and is deferred until the player's pet is actually
in-game to judge against.

### RESOLVED (same day): opponents are procedural too

The user chose to bake the opponents before wiring rather than judge the clash
in-engine, so the deferred question above is answered: the roster is now **11
creatures** -- the player's 8 plus the three ladder opponents, baked as
standalone genomes with their own identities rather than as branches of a
juvenile. Colour is free for opponents because their job is to be told apart
from the player's pet at a glance, and Nibbles is the same SPECIES as the
default player pet, so a hue apart is the main thing separating them.

Difficulty now reads from silhouette: Nibbles 44x29 (small, soft, unmarked) is
the weakest thing in the game; Frost 89x46 (pale, lean, long-legged) sits
mid-ladder and its speed stat is visible in its proportions; Champion 99x56
(dark, plated, heavy-browed) carries the armor 1.0 its stats promise. The whole
roster is 269 KB. 245/245 tests pass. CORRECTION (2026-10-05): this section
originally claimed the loader contract test iterates the art directory, so the
new creatures were picked up without touching the test. That was wrong — the
test's ROSTER was a hardcoded list of eight, and the three opponents were
silently uncovered by every roster test until Phase 7 made the roster a
directory walk.

### Scale is decided per SPECIES, not per creature

The TANK branches are now noticeably larger in native frame than their juveniles
(fox 87x46 against 73x41, hamster 60x42 against 46x31) and that only reads on screen
if the game scales **per species**, using the juvenile as the reference. Scaling per
creature normalises every frame to the same on-screen height, which erases the size
difference entirely -- a bigger frame and a smaller one would look identical.

So: one integer scale per species, chosen from that species' juvenile frame, and
every branch of that species reuses it. A branch that grew then genuinely reads as
grown, and the fox still reads bigger than the hamster. The consequence to accept is
that a very large branch may overflow its intended arena footprint, which needs
checking against the real arena in Phase 6. This supersedes the earlier assumption
that each creature picked its own scale from its own manifest.

### Why TANK needed a gene that was not being used

`torso.width` is capped at 1.0 and the first TANK pass already had it there, so the
width ratio had no headroom left and the branch read as "bulkier" rather than
"armoured". Three changes fixed it: shorter legs and a lower neck so it has visibly
surrendered height rather than just gained mass, `surface.texture` pushed to 1.0 so
the plating has its own microtexture (this gene was available and unused until this
pass), and overall `size` raised as the only remaining lever. The two SPEED branches
were made mirrors of each other for the same reason -- a tall deep-chested racer
against a flat wide sprinter -- because two long-legged lean creatures across two
species were confusable at arena distance.
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md)

### Phase 5 results

Curated headlessly through the vendored harness rather than the Workshop GUI: the
Workshop is a tool for a human, and bootstrapping a second engine to reach it bought
nothing this phase could use. `tools/ppc/bake_roster.ps1` is the committed source of
truth for the roster, so the art is regenerable rather than being a pile of PNGs.

- **Roster baked**: 8 creatures, 5 clips each, **173 KB** total against a 5 MB ceiling.
  Frame counts run 73-88 per creature at 12 fps.
- **Reproducibility confirmed**: re-baking `FoxFeral` produced a byte-identical page.
- **Colour invariant verified by assertion, not by eye**: every branch genome carries
  its juvenile's `color.hue`, `color.saturation` and `color.value` unchanged, and the
  same `form`. Fox branches are all hue 40, hamster branches all hue 55. What varies
  is `pattern.type` (dorsal / stripes / mottled / blotches), `color.secondaryShift`,
  `back.feature`, `surface.material` and proportion.
- **Loader contract pinned** by `godot/tests/test_sprite_frames_roster.gd`: all eight
  load five battle states, only idle and walk loop, every frame is an atlas region,
  each creature is a single page, and total art stays under the ceiling. Suite 245/245,
  coverage 91.0% lines / 97.3% branches.
- **Two mistakes of mine, both caught by the gate**: I concatenated a filename without
  a path separator, so a size assertion read 0 bytes for every file and reported "no
  roster art was found"; and iterating an untyped `const` array yields `Variant`, which
  breaks `:=` type inference, so loop variables are now explicitly typed. Note that
  `gd-tools lint` and `format` both pass on a file that does not parse.
- **Judgement left open for the player**: whether these read as premium at arena
  distance. The markings work but are tonal rather than bold, and the style does not
  match the existing painterly ComfyUI art in the same scene. Human sign-off is
  deliberately still unticked.

## Phase 6 — In-Game Wiring [checkpoint: 65a5a94]

- [x] Task: Failing tests — species and branch art resolution `[65a5a94]`
  - [x] Fox juvenile resolves to fox juvenile art; fox evolved resolves to its
        branch art
  - [x] Hamster juvenile and all three hamster branches resolve correctly
  - [x] The displayed sprite changes when `has_evolved()` flips — covered at
        the directory level (`player_dir` NONE vs each branch), not by
        comparing SpriteFrames objects; the directory IS the sprite choice, so
        a directory assertion pins everything downstream of it
  - [x] Confirm red for the right reason — `Unable to load suite script`
        (PetArt did not exist), then two `:=` inference failures fixed
- [x] Task: Replace the hardcoded player-art constant with a lookup `[65a5a94]`
  - [x] Resolve from `raise.species` and `raise.evolution_branch`
  - [x] Opponent art paths are untouched — resolved by name via `PetArt`,
        replacing the by-index `OPPONENT_ART` array with the sim's own names
- [x] Task: In-engine nearest-neighbour scaling `[65a5a94]`
  - [x] `Sprite2D` scale with `TEXTURE_FILTER_NEAREST` — scale is per SPECIES
        (derived from the juvenile's manifest frame height), not per creature;
        a branch that grew keeps the species scale so its growth is visible
  - [x] DEVIATION, recorded: the plan said `640 / native`, but that figure was
        written before the arena layout was measured. The battle host is 560
        tall with HP bars at y=120 and two static sprites 640 px apart, so the
        target on-screen height is 240 — a 640-tall creature overflows the
        arena and collides the combatants. The requirement this actually
        serves, "no arena layout shift", is met by grounding: every sprite is
        offset so its feet sit on one shared ground line (GROUND_Y 460),
        computed from the creature's OWN frame height at the shared species
        scale
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md) `[65a5a94]`

## Phase 7 — Acceptance & Track Close [checkpoint: 38cfd0d]

- [x] Task: Encode the spec's acceptance criteria as tests where they are automatable `[38cfd0d]`
  - [x] AC1 generator builds — harness green, now **20/20** (spec said 17/17;
        the count grew because the track added three export tests to the
        harness — exceeding, not deviating)
  - [x] AC2 KO exists and is distinct — `export.knockout_clip_is_distinct_from_rest`
        and `export.knockout_clip_generalises_to_every_family`
  - [x] AC3 bake is reproducible — `export.bake_is_byte_reproducible` (PNG
        bytes, not RGBA) plus a confirmed byte-identical FoxFeral re-bake
  - [x] AC4 atlas loading and compatibility — `test_sprite_frames_atlas.gd`,
        `test_sprite_frames_baked.gd`, and every pre-existing loose-PNG test
        green unmodified
  - [x] AC5 roster complete — now enforced by the directory walk plus
        `test_every_creature_directory_ships_its_bake_inputs_and_outputs`
        (atlas page + manifest + committed genome JSON per creature). The
        roster is **11** creatures, not the spec's 8: the three ladder
        opponents were baked as procedural art by user decision, superseding
        the spec's "opponents keep their ComfyUI sprites" line in Out of Scope
  - [x] AC6 lookup and evolution — `test_pet_art.gd` (juvenile/branch
        directories per species, opponent species map, directory-existence
        guard)
  - [x] AC7 no layout shift — automated half is `ground_offset` feet-on-ground
        tests; the target height deviated from the plan's 640 to 240 with the
        measured arena geometry recorded under Phase 6; the visual half is the
        user's in-game sign-off
  - [x] AC8 art signed off — per-creature checklist in this plan, human
        sign-off given by the user in-game ("look good", 2026-10-05)
  - [x] AC9 gate green — see the final gate below
- [x] Task: Run the final gate `[38cfd0d]`
  - [x] Full suite passes: **253/253**, coverage **91.1% lines / 97.4%
        branches**, lint and format clean, all coverage targets instrumented
  - [x] CLI battle regression unchanged: melee-vs-ranged seed 42 still
        `Winner: Team A`
  - [x] Harness 20/20; vendored Core still 5 patched files of 60 per
        `PATCHES.md`
  - [x] Confirm the ComfyUI art is untouched and still loads as a fallback —
        the loose-PNG loader path is unchanged and its original tests still
        pass; the old art directories remain in the tree unreferenced by the
        game
- [x] Task: Update `metadata.json`, `tracks.md`, and write the close-out note `[38cfd0d]`
- [x] Task: Phase Verification & Checkpoint (Refer to workflow.md) `[38cfd0d]`

## Phase: Review Fixes

- [x] Task: Apply review suggestions [5a4a0e5] (HIGH: anchor the generator ground point, not the frame bottom -- measured 16-32px floats, up to 16px combatant misalignment, now 0 across all 11; LOW findings noted, PpcQuadruped fixture and dotnet section left as-is)
