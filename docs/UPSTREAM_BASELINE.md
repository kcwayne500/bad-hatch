# Upstream baseline and verification

The source fork is [kcwayne500/bad-hatch](https://github.com/kcwayne500/bad-hatch). Its parent is [mansyar/battle-pets](https://github.com/mansyar/battle-pets). On 2026-12-02 the upstream advertised one branch, `master`, at `7caa199f9e2da1c91d5e872eadb5e9f0d9fc40db`, with 269 reachable commits and no tag refs. Its tip merges the tournament season work. Earlier history covers the Unity-to-Godot migration, deterministic combat, diet evolution and the switch to offline procedural creature art.

`upstream-baseline-2026-12-02` in the fork points directly at that unmodified commit. `phase-1` marks the packaged evaluation release. To inspect or play the original separately from ongoing work:

```sh
git fetch origin --tags
git worktree add --detach ../battle-pets-original upstream-baseline-2026-12-02
~/.cache/bad-hatch/godot --headless --path ../battle-pets-original/godot --import
~/.cache/bad-hatch/godot --path ../battle-pets-original/godot
```

## Changes required for distribution

- Added Web, Linux x86_64 and Android export presets. All include runtime atlas manifests, imported textures and license notices. Builds omit the test addons, suites and loose-frame fixtures.
- Replaced the unresolved upstream `res://icon.svg` reference with an icon derived from the first idle frame of the existing juvenile hamster. Enabled the texture import option required by Android. The game title, scenes, sim scripts, sprites and two arenas retain their original content.
- Isolated the pinned Godot editor, templates, .NET SDK and Python tooling. Supplied temporary Android editor settings for the SDK and JDK. Added build, test, localhost preview and Pages deployment scripts.
- The original gd-tools 0.6.0 native suite passed **355/355**. Its coverage command exited 2 after instrumenting 32 of 35 targets. It reported 68.0% across the full plan. The three missed targets were `season_hub_panel.gd`, `opponent_generator.gd` and `season_cli.gd`. Upgrading the development-only addons and CLI to 0.10.0 allowed the original tests to run with full instrumentation and the existing 80% threshold. See the release checks below.

## Release checks

| Check | Observed result |
| --- | --- |
| Game tests | 355 passed, 0 failed, 0 skipped. With gd-tools 0.10.0, 90.2% line coverage and 90.6% branch coverage. The suite covers all diet branches, deterministic replays, roster assembly, 2v2 fights and season transitions. |
| Creature generator | .NET 8 harness, all 20 tests passed, including sampling 100 seeds per family, goldens, mutation, crossover, knockout rendering and byte-reproducible bakes. A separate `quadruped:42` bake emitted a genome, one PNG atlas and a manifest for 79 frames in 5 clips. |
| Battle and season CLIs | Sample melee-vs-ranged battle, seed 42, Team A won in 121 ticks. Season seed 20261006 won rounds 1 and 2 and ended in round 3 after spending both stocks. The CLI printed ObjectDB/resource retention diagnostics on shutdown. |
| Browser gameplay | Chromium with WebGL 2 on the public HTTPS URL displayed the title and hub. Training raised attack from 10 to 15 in the local build. Feeding spent inventory. On the published game, nine actions evolved Rusty into a Brawler Hamster. The meadow fight rendered both creatures and ended in a three-option victory draft. Claiming a reward opened round 2. Refresh returned to the title. |
| Linux | Exported an executable with an embedded pack, launched it under X11/Xvfb with Mesa software rendering and exercised the normal main scene. |
| Android package | Debug APK with launcher entry, API 24 minimum, arm64-v8a and x86_64 libraries, embedded notices and verified APK Signature Schemes v2 and v3. A fresh Android 30 x86_64 emulator reached ADB, but its package service did not become ready in 10 minutes of software CPU emulation. Gameplay on Android remains unverified. |
| Web serving | Pages serves the HTML, JavaScript, Wasm, pack and license file with HTTP 200 and the expected content types. The release runs single-threaded. |

## Known limits

There is no saved pet or resume operation in this revision. Leaving the game discards the run. The UI seed and starter species are fixed. The arena uses desktop-oriented coordinates, and dedicated narrow-screen and touch design remains future work. No Windows, macOS, iOS or store release was qualified. Model provenance and terms for artwork are recorded in the [license audit](LICENSE_AUDIT.md).
