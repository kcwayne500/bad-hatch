# Spec: Diet-Based Evolution System

*Track ID: `diet-evolution_20261003` · Type: Feature*

## Overview

The diet-based evolution system is the **core differentiator** of Battle Pets — the
first of the three interlocking raising systems described in the product doc. It adds
meaningful build identity to the raising phase: the player's feeding choices during
raising determine which evolution branch their pet takes at the juvenile→prime
transition, and that branch applies a distinct stat identity that shapes how the
pet fights in the arena.

This track implements the full system for **fox and hamster** (the two species with
committed art), proving the framework end-to-end before scaling to the remaining
six species.

## Functional Requirements

### 1. Diet Groups & Points

- **Three diet groups:** Meat (→Power), Fish (→Speed), Grain (→Tank)
- **Per-feed accumulation:** Each Feed action adds **+10 diet points** to the
  chosen food group's track
- **Hidden points, visible lean:** Exact point totals are hidden from the player.
  The UI shows a subtle lean indicator (e.g., "He seems drawn to the water…")
  when one diet group has a clear lead (>50% of total points)
- **Starting stock:** The player begins with **3 of each food type** (9 total)
- **No passive decay:** Diet points never decrease; they only accumulate

### 2. Food Inventory

- **Inventory-based feeding:** The player selects a food type from their inventory
  to feed. Feeding consumes one unit of that food type.
- **Empty stock = no feed:** If the player runs out of a food type, they cannot
  feed that type until they acquire more.
- **Round rewards:** After each tournament round win, the player picks 1 of 3
  reward options (per the product doc's draft-pick system). One reward type is
  **food stock** (+2 of a chosen food type).
- **No purchase economy:** Food cannot be bought with currency; it comes from
  starting stock and round rewards only.

### 3. Evolution Branches

- **Trigger:** Evolution happens once, at the **juvenile→prime** life-stage
  transition (after the 3rd raising interval)
- **Branch determination:** The diet group with the **most accumulated points**
  determines the branch. Ties break toward the species' natural temperament lean.
- **Three branches per species:**

  | Species | Power Branch | Speed Branch | Tank Branch |
  |---------|-------------|-------------|-------------|
  | Fox | Feral Fox | Swiftpaw | Bristlecoat |
  | Hamster | Brawler Hamster | Zoomer Hamster | Armored-Ball Hamster |

- **Branch visuals:** Each branch gets a distinct name and a stat modifier.
  Visuals use the existing species art with a subtle tint or accessory indicator
  (no new AI art generation in this track).

### 4. Stat Identities

Each branch applies a **±30% primary / −10% secondary** stat modifier to the
pet's effective stats:

| Branch | Primary Bonus | Secondary Penalty |
|--------|--------------|-------------------|
| Power | +30% Attack Damage | −10% Move Speed |
| Speed | +30% Move Speed | −10% Max HP |
| Tank | +30% Max HP & Armor | −10% Attack Damage |

- Modifiers apply **after** training bonuses (evolution is the final layer)
- The modified stats feed into `RaiseState.effective_stats()` → `PetConfig` → battle

### 5. Raising Phase Integration

- **3 raising intervals**, each with **3 action slots** (9 total actions)
- **Action types:** Feed (choose food type), Train, and (future) Play/Rest/Scout
- **Feeding advances the day:** Each successful Feed action advances the day
  counter (matching existing behavior)
- **Evolution at interval 3:** After the 3rd interval's actions are complete,
  the pet evolves to its prime form based on accumulated diet points
- **Post-evolution:** The pet continues to the tournament ladder with its
  evolved stats

### 6. UI Requirements

- **Food inventory display:** Show current stock of each food type (meat/fish/grain)
- **Feed action:** Three feed buttons (one per food type), disabled when out of stock
- **Lean indicator:** Subtle text hint when one diet group is dominant
- **Evolution reveal:** A transition moment at juvenile→prime showing the new
  branch name and stat changes
- **Battle screen:** Show the evolved form's name and stats

## Non-Functional Requirements

- **Deterministic:** Diet point accumulation and branch determination must be
  fully deterministic (no RNG)
- **Testable headlessly:** All diet-evolution logic must live in
  engine-independent GDScript classes (no scene-tree dependencies) so it's
  unit-testable via `gd-tools test`
- **No new art generation:** This track uses existing committed assets only
- **Backward compatible:** Existing save data (if any) must not break; diet
  points default to 0 for legacy data

## Acceptance Criteria

1. **Diet accumulation:** Feeding meat 3 times, fish 2 times, grain 1 time
   results in the Power branch at evolution (meat has most points)
2. **Branch determination:** The dominant diet group always wins; ties break
   toward the species' natural lean
3. **Stat application:** A Feral Fox has +30% attack and −10% speed compared
   to a base fox with the same training
4. **Inventory consumption:** Feeding consumes food stock; feeding with 0 stock
   of that type is a no-op
5. **Evolution timing:** Evolution happens exactly once, after the 3rd raising
   interval
6. **Determinism:** Two runs with the same feeding choices produce the same
   evolved stats
7. **UI feedback:** The lean indicator appears when one diet group has >50%
   of total points
8. **No new art:** The track ships with zero new AI-generated assets

## Out of Scope

- Evolution for the remaining 6 species (badger, cat, owl, songbird, frog, axolotl)
- Play/Rest/Scout actions (future track: Personality & Temperament Raising)
- Life stages beyond prime (senior, retirement — future track: Aging & Stakes)
- Visual part recombination or skeletal animation for evolved forms
- Food types beyond meat/fish/grain
- Food purchase economy
- Diet point decay or reset mechanics
- Save/load persistence (future track: Save/Load & Persistence)
