# Spec: Playable Vertical Slice — "Raise & Arena" (MVP)

*Track ID: `playable-slice_20261002` · Type: MVP slice*

## Overview

The first playable build of Battle Pets: raise a fox through a minimal care
loop, then climb a 3-battle arena ladder. This track connects the two proven
foundations — the deterministic sim engine (archived `arena-sim-proto`) and the
$0 art pipeline (archived `art-pipeline-m0`) — into one experience a stranger
can pick up and finish in ~10 minutes.

## Functional Requirements

1. **Raise phase** — Fox pet with hunger/energy meters; **Feed** restores
   hunger; **Train** boosts a battle stat but costs energy; a **day/phase
   indicator** advances as actions are taken. Pet visually reacts (squash-idle
   always; state feedback on actions).
2. **Arena ladder** — 3 escalating battles: **hamster → fox variant → champion
   fox variant**. Battles are driven entirely by `BattlePets.Sim`
   (deterministic engine); Unity is presentation only — it consumes sim
   state/events and plays the matching animation loops (walk/attack/hurt/KO)
   with blob shadows.
3. **UI (readable-min)** — Health bars both sides, battle log line,
   feed/train buttons, day indicator, victory & defeat screens. Defeat →
   retry battle. Ladder complete → slice-complete screen.
4. **Art integration** — Fox + hamster frame sequences from the committed
   pipeline assets played as Unity sprite animation; fox variants generated as
   free hue-shift recolors via the pipeline scripts. No new AI generation
   spend.
5. **Start state** — Player names the fox (default: "Rusty"), stats start
   baseline, determinism seed shown on the battle screen.

## Non-Functional Requirements

- Same seed + same inputs = identical battle replayed in Unity (determinism
  preserved through presentation).
- No battle logic in Unity scripts — all outcomes from `BattlePets.Sim`.
- Zero art cost: existing committed assets + scripted recolors only.

## Acceptance Criteria

1. From a fresh scene, a player completes raise → 3-battle ladder using only
   on-screen UI, no debug tools.
2. Two runs with the same seed produce identical battle transcripts.
3. Fox plays idle/walk/attack/hurt/KO in-scene during battles; hamster does
   the same for opponent 1.
4. Feed/train visibly change pet state and the battle start stats.
5. Win → slice-complete screen; loss → retry works.

## Out of Scope

Temperament/diet systems, save/load, remaining 7 animations, other species,
shed & legacy meta, audio, menus beyond a name screen, tournament brackets,
evolution variants.
