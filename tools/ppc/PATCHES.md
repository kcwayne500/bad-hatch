# Patches applied to the vendored generator

`Core/` and `Plantfolk/` are upstream Procedural Pixel Creatures at the commit pinned in
[`PINNED.md`](./PINNED.md), **with three exceptions**. Everything not listed here is
byte-identical to upstream: 57 of the 60 upstream Core files are untouched.

The exceptions exist because upstream ships no knockout animation and Battle Pets needs
one — a battle has to end with the loser going down. Reusing an existing clip does not
work, and the reason is worth recording, because it is the kind of thing that looks like a
shortcut until you look at the frames: **every rest clip in the generator is a composed,
voluntary pose.** A creature that lowers itself, settles and breathes reads on screen as
alive. A knockout is the absence of all of that.

## The change in one paragraph

The obvious implementation is a new `ActionStyle`. That does not work, and the reason is
structural rather than cosmetic. `ActionPlayer.Step` zeroes its `Envelope` when the
duration ends, so *any* action is a transient overlay — a collapse built as an action
plays the fall and then pops straight back to standing. The first attempt did exactly
that, and the last six frames of the exported clip were an upright creature. A knockout
has to be a **state**, in the same way `Resting` is: something the creature is in, not
something that happens to it. Hence `CollapsePlayer`, whose `Progress` is monotonic and
never returns to zero.

## `Core/Export/SpritesheetExporter.cs`

- **`ClipKind.Down`** — appended as the *last* enum member so the ordinals of the eight
  upstream members are unchanged and any persisted value still means what it meant.
  `ClipName` maps it to `down`.
- **`CaptureClip`, case `ClipKind.Down`** — calls `motor.KnockDown()`, captures until
  `CollapseProgress` reaches 1, then holds briefly on the settled pose. The hold is short
  (3 frames at 12 fps) because the pose stops changing once collapsed, so every extra held
  frame is an identical still.

## `Core/Motion/Behaviors.cs`

- **`CollapsePlayer`** — a new class, sibling to `RestPlayer`, not an action style. Its
  `Evaluate` is shaped with `SmoothStep` rather than the `Curves.Window` pulses the action
  styles use, because a window falls back to zero after its last keyframe and this pose has
  to hold its value forever.

## `Core/Motion/CreatureMotor.cs`

- **`KnockDown()`, `Downed`, `CollapseProgress`**, and the player stepped and evaluated
  alongside `_rest`. `ctx.RestWeight` folds in the collapse progress, because a creature
  that is down is as immobile as one that is resting and locomotion has to see that.

## `Core/Motion/MotorContext.cs`

- **`CollapseWeight`** — how far gone a knocked-out creature is. Added because collapsing
  and resting need *different* legs, which is the trap below.

## `Core/Motion/LeggedLocomotion.cs`

- The leg IK target blends toward the hip as `CollapseWeight` rises, and `FrontReach` /
  `FrontLift` are suppressed while it does.

### The traps worth reading before touching the legs

Three separate things had to be right, and each one failed on its own first.

**1. A tucked foot rests on the floor, and for a knockout that is wrong.** `TuckTarget`
puts the foot on the ground. That is correct for a resting creature — legs folded under the
body, feet still planted — and the whole `RestStyle` set depends on it. But solved to the
ground from a hip still above it, the leg comes out fully extended, and a fully extended leg
reads on screen as *the creature is still standing on that leg*. A collapsed leg has to fold
**up toward the body**, which is why this needed its own weight rather than reusing
`RestWeight`: the rest pose and the collapse pose agree about a folded leg and disagree
completely about where the foot goes.

**2. The target has to be authored along the body's own axis, not a world one.** The hip is
already rolled by the time the limbs are solved (`ApplyBody` runs before `ApplyLimbs`), so a
world-down offset points the legs sideways — or, as it did on the first attempt, straight up,
because `BodyRoll` rotates local down to sideways and local `-Z` to world up. The offset is
now rotated by the actual `p.BodyRoll`, so the legs follow the body onto its flank.

**3. `FrontReach` and `FrontLift` re-extend the front legs afterwards.** Both apply only to
`leg.Pair == 0` and both run *after* the collapse blend, so they undid the fold for exactly
one pair of legs. This is the least obvious of the three, because the symptom — one front leg
propping the torso up while the hind legs read fine — looks like a pose problem rather than
an ordering one. Locomotion intent is meaningless once the creature is down.

Two details that are easy to get wrong, and were:

- `Crouch` is a 0..1 *amount of folding*, set with `DMath.Lerp(p.Crouch, 1.0, w)`. The
  action styles use `+=` on it, which is fine for a transient peak but drives it past 1
  here and inverts the leg IK — the creature renders turned inside out.
- Height is lowered with `Altitude`, not `BodyOffset`. Translating the body downward drags
  the feet through the floor, because the legs are still IK'd to the ground they are
  standing on.

`BodyRoll` is what makes this a knockout rather than a deep crouch: it is the one thing no
`RestStyle` ever does, since every rest pose folds in place.

## `Core/Anatomy/MotionRig.cs`

Unchanged. An earlier attempt added an `ActionStyle.Collapse` here and it was removed; the
enum is back to upstream.

## Verifying that nothing else drifted

Compare against a clean checkout of the pinned commit. Exactly five files should differ:

```
Export/SpritesheetExporter.cs
Motion/Behaviors.cs
Motion/CreatureMotor.cs
Motion/LeggedLocomotion.cs
Motion/MotorContext.cs
```

A fourth appearing means an upstream update was copied in without re-reading this file.
