# Bake the eight battle-pets creature atlases.
#
# Two species, each with a juvenile and the three diet-evolution branches that
# EvolutionBranch can award: POWER, SPEED and TANK. See
# godot/scripts/sim/evolution_branch.gd for the branch names and the stat
# identity each one is supposed to read as.
#
# Two rules govern every genome here:
#
#   1. A branch genome is the JUVENILE genome with only its own genes
#      overridden. The body the player raised survives into every branch, which
#      is the whole point of the evolution-as-accession idea.
#   2. A branch keeps its juvenile's colour. color.hue, color.saturation and
#      color.value are never overridden by a branch. What changes is the
#      markings, which render in a secondary colour steered independently via
#      color.secondaryShift, plus additive accessories (back.feature,
#      surface.material, head.teeth, color.accent) and proportion.
#
# Earlier drafts gave each branch its own hue. That worked visually but meant the
# player's pet changed colour on evolution, which throws away the one thing that
# makes it recognisably theirs.
#
# Baked with the generator's own nearest-neighbour path (upscale=1, smooth unset).
# Magnifying smoothly was tried and is worse: the renderer does binary per-pixel
# coverage with no anti-aliasing anywhere, so interpolation only blurs. See the
# plan for the measured comparison. Scale is applied in-engine from the manifest.
#
# Usage:  ./bake_roster.ps1 [-Out <dir>] [-Clips Idle,Walk,Action,Hit,Down]
param(
    [string] $Out = (Join-Path $PSScriptRoot '..\..\godot\art\procedural'),
    [string] $Clips = 'Idle,Walk,Action,Hit,Down'
)

$ErrorActionPreference = 'Stop'
$harness = Join-Path $PSScriptRoot 'harness'

# --- Genomes -----------------------------------------------------------------
#
# form=canine for the fox, form=rodent for the hamster: these are first-class
# archetype genes, not descriptions. Note head.size is LOW for the hamster. The
# skull is built as baseL * Lerp(0.27, 0.42, head.size) * Lerp(1.08, 0.9,
# head.round) and form=rodent then multiplies it by a further 1.15, so a high
# head.size fights the rodent multiplier and produces a long-snouted predator
# that reads as a fox.

$foxJuvenile = 'form=canine' +
    ',size=0.42,head.size=0.42,head.round=0.35,head.earSize=0.8,head.teeth=fangs' +
    ',torso.length=0.55,torso.width=0.4,torso.chest=0.5,neck.length=0.42' +
    ',legs.length=0.6,legs.thickness=0.38,tail.length=0.78,tail.tip=fluffy' +
    ',mass=0.38,surface.material=fur' +
    ',color.hue=40,color.saturation=0.35,color.value=0.5,color.accent=dark' +
    ',pattern.type=none'

# POWER: bulk and a spine ridge, because TANK owns armour and POWER owns attack.
$foxPower = 'mass=0.72,size=0.55,torso.chest=0.88,torso.width=0.68,legs.thickness=0.62' +
    ',head.jaw=0.85,head.earSize=0.5,head.teeth=sabre' +
    ',back.feature=spikes,back.size=0.5,pattern.type=dorsal,pattern.density=0.9' +
    ',pattern.dark=0.85,pattern.size=0.5,color.secondaryShift=0.5'

# SPEED: expressed by proportion only. No accessory reads as "fast". Built as a
# RACER -- long-legged, deep-chested, held high. The hamster's SPEED branch is the
# mirror image: flat, wide and low. Both are "lean", but a tall lean and a flat lean
# do not read as the same animal at arena distance, which is the problem the first
# pass had when both branches came out long-legged and low.
$foxSpeed = 'mass=0.22,size=0.36,torso.length=0.32,torso.width=0.28,torso.chest=0.62' +
    ',legs.length=0.95,legs.thickness=0.26,tail.length=0.95,tail.tip=tuft,head.size=0.5' +
    ',pattern.type=stripes,pattern.density=0.7,pattern.dark=0.6,pattern.size=0.35' +
    ',color.secondaryShift=0.6'

# TANK: plating and a scaled hide. Scales rather than metal because metal is not
# a reachable surface.material; the vocabulary is fur/hide/scales/chitin/stone/
# slime/feather/bark/leaf. The first pass only read as "bulkier than POWER", which
# is the wrong argument: +30% armor should look like armour AND like something that
# has surrendered its height. Short legs, a wide low body and a set-down neck put it
# on the ground. torso.width is already pinned at its maximum of 1.0, so the width
# ratio is at the gene ceiling and the only remaining lever is overall size -- which
# is why this branch is noticeably larger than its juvenile and why the game has to
# scale per SPECIES rather than per creature, or a bigger frame looks identical to a
# smaller one. surface.texture is the plating's own microtexture and was unused
# until this pass.
$foxTank = 'mass=0.8,size=0.62,torso.length=0.42,torso.width=1.0,torso.chest=0.7,torso.belly=0.85' +
    ',legs.length=0.4,legs.thickness=0.75,neck.length=0.34,head.brow=0.8' +
    ',head.earSize=0.35,back.feature=plates,back.size=1.0,surface.material=scales' +
    ',surface.texture=1.0,pattern.type=mottled,pattern.density=0.85,pattern.dark=0.8' +
    ',pattern.size=0.45,color.secondaryShift=-0.5'

$hamsterJuvenile = 'form=rodent' +
    ',size=0.28,head.size=0.06,head.round=0.95,head.cheeks=0.85,head.earSize=0.05' +
    ',head.eyeSize=0.55,torso.length=0.35,torso.width=0.8,torso.belly=0.75' +
    ',neck.length=0.25,legs.length=0.2,legs.thickness=0.45' +
    ',tail.length=0.03,tail.thickness=0.5,mass=0.5' +
    ',color.hue=55,color.saturation=0.17,color.value=0.5,color.accent=bone' +
    ',pattern.type=none'

$hamsterPower = 'mass=0.8,size=0.42,torso.length=0.52,torso.width=0.62,torso.chest=0.8' +
    ',legs.thickness=0.75,head.jaw=0.85,head.size=0.34,head.teeth=sabre' +
    ',back.feature=quills,back.size=0.8,color.accent=dark' +
    ',pattern.type=dorsal,pattern.density=0.9,pattern.dark=0.85,pattern.size=0.5'

# The mirror of Swiftpaw: a sprinter. Flat, wide and low with a big head, where the
# fox's SPEED branch is tall, deep-chested and narrow.
$hamsterSpeed = 'mass=0.22,size=0.26,torso.length=0.2,torso.width=0.78,torso.belly=0.8' +
    ',legs.length=0.4,legs.thickness=0.35,head.earSize=0.4,head.size=0.05' +
    ',tail.length=0.25,pattern.type=stripes,pattern.density=0.7,pattern.dark=0.6' +
    ',pattern.size=0.35,pattern.socks=0.8,color.secondaryShift=0.6'

# A rolled-up armoured ball: plating and microtexture at their maximum, the shortest
# legs and the lowest neck in the roster, so it reads as a creature that has given up
# its height rather than simply a fatter one. See the fox TANK note on size.
$hamsterTank = 'mass=0.95,size=0.5,torso.width=1.0,torso.belly=0.95,torso.length=0.26' +
    ',legs.length=0.08,legs.thickness=0.55,neck.length=0.18,head.brow=0.8,head.earSize=0.03' +
    ',back.feature=plates,back.size=1.0,surface.material=chitin,surface.texture=1.0' +
    ',pattern.type=blotches,pattern.density=0.85,pattern.dark=0.75,pattern.size=0.4' +
    ',color.secondaryShift=-0.5'

# --- Ladder opponents --------------------------------------------------------
#
# The three fixed opponents from SliceFlow.ladder. Unlike the player's roster
# these are standalone creatures with their own identities: no juvenile to
# inherit from and no branch to express. Colour is free here, because an
# opponent's job is to be told apart from the player's pet at a glance --
# which matters most for Nibbles, since it is the same SPECIES as the default
# player pet and a hue apart is the only thing separating them.

# Round 1. Weakest thing in the game: small, soft, unarmoured, no markings.
$nibbles = 'form=rodent' +
    ',size=0.24,head.size=0.08,head.round=0.95,head.cheeks=0.8,head.earSize=0.06' +
    ',head.eyeSize=0.6,torso.length=0.33,torso.width=0.78,torso.belly=0.72' +
    ',neck.length=0.25,legs.length=0.2,legs.thickness=0.42,tail.length=0.04' +
    ',tail.thickness=0.5,mass=0.45' +
    ',color.hue=25,color.saturation=0.2,color.value=0.48,color.accent=bone' +
    ',pattern.type=none'

# Round 2. A fox grown into its speed: pale and cold, leaner than the juvenile
# the player raises, and visibly longer in the leg.
$frost = 'form=canine' +
    ',size=0.46,head.size=0.4,head.round=0.4,head.earSize=0.75,head.teeth=fangs' +
    ',torso.length=0.5,torso.width=0.4,torso.chest=0.58,neck.length=0.42' +
    ',legs.length=0.68,legs.thickness=0.36,tail.length=0.82,tail.tip=fluffy' +
    ',mass=0.42,surface.material=fur' +
    ',color.hue=205,color.saturation=0.16,color.value=0.74,color.accent=bone' +
    ',pattern.type=none'

# Round 3. The champion: the biggest creature in the roster, dark, plated, and
# heavy-browed. Its stats carry armor 1.0 and dodge 0.05, so the plating is the
# visual argument for a number the player will feel.
$champion = 'form=canine' +
    ',size=0.7,head.size=0.45,head.round=0.35,head.earSize=0.6,head.teeth=sabre' +
    ',head.brow=0.85,torso.length=0.55,torso.width=0.78,torso.chest=0.85' +
    ',neck.length=0.4,legs.length=0.55,legs.thickness=0.6,tail.length=0.8' +
    ',tail.tip=fluffy,mass=0.85,surface.material=fur' +
    ',back.feature=plates,back.size=0.7,surface.texture=0.8' +
    ',color.hue=15,color.saturation=0.3,color.value=0.3,color.accent=dark' +
    ',pattern.type=dorsal,pattern.density=0.8,pattern.dark=0.7' +
    ',color.secondaryShift=-0.4'

# Seeds were swept for silhouette before any gene was pinned; see the plan.
$roster = @(
    @{ Name = 'FoxJuvenile';     Source = 'quadruped:1414'; Set = $foxJuvenile }
    @{ Name = 'FoxFeral';        Source = 'fox';            Set = $foxPower }
    @{ Name = 'FoxSwiftpaw';     Source = 'fox';            Set = $foxSpeed }
    @{ Name = 'FoxBristlecoat';  Source = 'fox';            Set = $foxTank }
    @{ Name = 'HamsterJuvenile'; Source = 'quadruped:1818'; Set = $hamsterJuvenile }
    @{ Name = 'HamsterBrawler';  Source = 'hamster';        Set = $hamsterPower }
    @{ Name = 'HamsterZoomer';   Source = 'hamster';        Set = $hamsterSpeed }
    @{ Name = 'HamsterArmoredBall'; Source = 'hamster';     Set = $hamsterTank }
    @{ Name = 'Nibbles';         Source = 'quadruped:707';  Set = $nibbles }
    @{ Name = 'Frost';           Source = 'quadruped:1010'; Set = $frost }
    @{ Name = 'Champion';        Source = 'quadruped:1414'; Set = $champion }
)

# --- Bake --------------------------------------------------------------------

$ErrorActionPreference = 'Stop'
dotnet build $harness -c Release -v quiet | Out-Null
if ($LASTEXITCODE -ne 0) { throw "harness build failed; refusing to bake with a stale binary" }

foreach ($r in $roster) {
    # A branch reads its own juvenile's genome so the inheritance is literal, not
    # a matter of keeping two gene lists in sync by hand.
    $source = $r.Source
    if ($source -eq 'fox') { $source = Join-Path $Out 'FoxJuvenile\FoxJuvenile.genome.json' }
    if ($source -eq 'hamster') { $source = Join-Path $Out 'HamsterJuvenile\HamsterJuvenile.genome.json' }

    $dir = Join-Path $Out $r.Name
    Write-Host "baking $($r.Name)"
    & dotnet run --project $harness -c Release --no-build -- bake $dir $source `
        "name=$($r.Name)" "clips=$Clips" "set=$($r.Set)" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "bake failed for $($r.Name)" }
}

$total = 0
Get-ChildItem -Path $Out -Recurse -Include *.png | ForEach-Object {
    $total += $_.Length
    "{0,-22} {1,7} KB" -f $_.Directory.Name, [int]($_.Length / 1024)
}
"{0,-22} {1,7} KB  (spec ceiling is 5 MB)" -f 'TOTAL', [int]($total / 1024)