<#
.SYNOPSIS
Renders a grid of specimen frames so a roster can be judged by eye.

.DESCRIPTION
Curation is the one part of this pipeline with no test cycle: a genome is either a
readable fox or it is not, and only looking at it settles that. This bakes a set of
seeds for one family, takes the opening frame of each, and lays them out in a
labelled grid with a common cell size.

Judging silhouettes side by side matters more than judging them one at a time. The
roster has to hold eight distinct creatures that a player tells apart at a glance in
the arena, and "each looks fine alone" is exactly how that fails.

.EXAMPLE
./roster_sheet.ps1 -Family quadruped -Seeds 1,2,3,4,5,6,7,8,9,10,11,12 -Cols 4 -Out roster.png
#>
param(
    [Parameter(Mandatory = $true)][string]$Family,
    [Parameter(Mandatory = $true)][int[]]$Seeds,
    [string]$Out = "roster.png",
    [int]$Cols = 4,
    [int]$Upscale = 3,
    [string]$Clip = "Idle",
    [string]$Set = "",
    [int]$CellW = 190,
    [int]$CellH = 190
)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$work = Join-Path $here ".roster"
if (Test-Path $work) { Remove-Item -Recurse -Force $work }
New-Item -ItemType Directory -Force -Path $work | Out-Null

Add-Type -AssemblyName System.Drawing

$tiles = @()
foreach ($seed in $Seeds) {
    $dir = Join-Path $work "s$seed"
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    # No spaces around '=' : PowerShell would pass "name", "=", "s101" as three
    # arguments instead of the single "name=s101" the CLI expects.
    $bakeArgs = @($dir, "$Family`:$seed", "name=s$seed", "clips=$Clip", "upscale=$Upscale")
    if ($Set) { $bakeArgs += "set=$Set" }
    $bakeOutput = & dotnet run --project $here -c Release --no-build -- bake @bakeArgs 2>&1
    if ($LASTEXITCODE -ne 0) { throw "bake failed for seed ${seed}: $bakeOutput" }
    $page = Get-ChildItem -LiteralPath $dir -Filter "s${seed}_0.png" | Select-Object -First 1
    if (-not $page) { throw "no page written for seed $seed" }
    # The page holds every frame of every clip side by side, so drawing the whole
    # page would squeeze a 24-frame strip into one cell and read as a sliver.
    # Crop the opening frame using the geometry the manifest already records.
    # Manifest frameWidth/frameHeight are the BAKED dimensions, matching the page.
    $manifest = Get-Content (Join-Path $dir "manifest.json") -Raw | ConvertFrom-Json
    $first = $manifest.clips[0].frames[0]
    $tiles += [pscustomobject]@{
        Seed = $seed
        Path = $page.FullName
        X    = [int]$first.x
        Y    = [int]$first.y
        W    = [int]$manifest.frameWidth
        H    = [int]$manifest.frameHeight
    }
}

$cols = [Math]::Min($Cols, $tiles.Count)
$rows = [int][Math]::Ceiling($tiles.Count / $cols)
$labelH = 18
$sheet = [System.Drawing.Bitmap]::new([int]($cols * $CellW), [int]($rows * ($CellH + $labelH)))
$g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::FromArgb(255, 24, 22, 30))
$g.InterpolationMode = 'NearestNeighbor'
$g.PixelOffsetMode = 'Half'
$font = [System.Drawing.Font]::new("Consolas", 10)
$brush = [System.Drawing.Brushes]::Gainsboro

for ($i = 0; $i -lt $tiles.Count; $i++) {
    $img = [System.Drawing.Image]::FromFile($tiles[$i].Path)
    $cx = ($i % $cols) * $CellW
    $cy = [int]([Math]::Floor($i / $cols) * ($CellH + $labelH))
    # Fit inside the cell without upscaling past 1:1, then centre, so a big specimen
    # does not read as a more impressive creature purely by filling more of its box.
    $s = [Math]::Min($CellW / $tiles[$i].W, $CellH / $tiles[$i].H)
    $s = [Math]::Min($s, 1.0)
    $w = [int]($tiles[$i].W * $s)
    $h = [int]($tiles[$i].H * $s)
    $dest = [System.Drawing.Rectangle]::new([int]($cx + ($CellW - $w) / 2), [int]($cy + ($CellH - $h) / 2), $w, $h)
    $g.DrawImage($img, $dest, $tiles[$i].X, $tiles[$i].Y, $tiles[$i].W, $tiles[$i].H, [System.Drawing.GraphicsUnit]::Pixel)
    $g.DrawString("seed $($tiles[$i].Seed)  $($tiles[$i].W)x$($tiles[$i].H)", $font, $brush, [float]($cx + 4), [float]($cy + $CellH + 2))
    $img.Dispose()
}

$g.Dispose()
$sheet.Save((Join-Path $here $Out), [System.Drawing.Imaging.ImageFormat]::Png)
$sheet.Dispose()
Write-Output "$Out  $($cols * $CellW)x$($rows * ($CellH + $labelH))  $($tiles.Count) specimens  ($Family)"