<#
.SYNOPSIS
Lays out already-baked creatures in a labelled grid, largest-per-row.

.DESCRIPTION
roster_sheet.ps1 answers "which seed do I want". This answers the harder
question for the evolution roster: does a branch still read as the same animal as
its juvenile, and are the three branches distinguishable from each other.

That has to be judged in one image. Seen one at a time, every creature looks
fine; the failure mode is four plausible creatures that nobody could tell apart
in the arena. So the grid keeps a species on one row, juvenile first, and scales
each specimen to a common height so a bulkier branch cannot flatter itself by
simply filling more of its box.

.EXAMPLE
./compare_sheet.ps1 -Row "Fox=D:\...\Fox,D:\...\FoxFeral,D:\...\FoxSwiftpaw,D:\...\FoxBristlecoat" -Out branches.png
#>
param(
    [Parameter(Mandatory = $true)][string[]]$Row,
    [string]$Out = "compare.png",
    [int]$CellH = 150,
    [int]$LabelH = 18,
    # 1 = one specimen per row (default). >1 lays the tiles out as a grid so two
    # species can be compared at the same evolution stage.
    [int]$Cols = 1
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$tiles = @()
foreach ($r in $Row) {
    foreach ($pair in $r.Split(',')) {
        # Split on the LAST '=', so a label may itself contain one. "B saturation=0.05=DIR"
        # previously split into three parts and resolved the directory to "0.05".
        $i = $pair.LastIndexOf('=')
        $label = $pair.Substring(0, $i)
        $dir = $pair.Substring($i + 1)
        $manifest = Get-Content (Join-Path $dir 'manifest.json') -Raw | ConvertFrom-Json
        $first = $manifest.clips[0].frames[0]
        $tiles += [pscustomobject]@{
            Label = $label
            Path  = (Get-ChildItem -LiteralPath $dir -Filter '*_0.png' | Select-Object -First 1).FullName
            X     = [int]$first.x
            Y     = [int]$first.y
            W     = [int]$manifest.frameWidth
            H     = [int]$manifest.frameHeight
        }
    }
}

# Common height across the whole sheet so bulk is judged by shape, not by area.
# Every specimen is scaled to this height regardless of its native size: these
# sprites are 44-72px tall, which is unreadable at 1:1. Equalising height is also
# what the game will do -- each creature gets its own integer scale chosen to land
# near 640px on screen -- so this is the in-game framing, not a convenience.
$targetH = $CellH
$widths = @($tiles | ForEach-Object { [int]($_.W * ($targetH / $_.H)) })

# With -Cols the tiles are laid out in a grid, which is how you compare species
# against each other at the SAME evolution stage. Column widths are sized per
# column rather than uniformly, so a tall narrow species does not force a wide gap.
$colW = @()
for ($c = 0; $c -lt $Cols; $c++) {
    $inCol = @(for ($i = $c; $i -lt $tiles.Count; $i += $Cols) { $widths[$i] })
    $colW += [int](($inCol | Measure-Object -Maximum).Maximum) + 12
}
$sheetW = 0
foreach ($w in $colW) { $sheetW += $w }
$rows = [int][Math]::Ceiling($tiles.Count / $Cols)
$sheetH = [int]($targetH * $rows + $LabelH * $rows)

$sheet = [System.Drawing.Bitmap]::new($sheetW, $sheetH)
$g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::FromArgb(255, 24, 22, 30))
$g.InterpolationMode = 'NearestNeighbor'
$g.PixelOffsetMode = 'Half'
$font = [System.Drawing.Font]::new("Consolas", 10)
$brush = [System.Drawing.Brushes]::Gainsboro

for ($i = 0; $i -lt $tiles.Count; $i++) {
    $t = $tiles[$i]
    $img = [System.Drawing.Image]::FromFile($t.Path)
    # PowerShell variable names are case-insensitive, so these must NOT be $row or
    # $col: both would alias the $Row parameter holding the label list, and the loop
    # arithmetic would silently multiply against eight strings.
    $gridCol = $i % $Cols
    # Floor, NOT an [int] cast. The cast rounds half away from zero, so with an odd
    # element count it put two specimens in one cell and left another cell empty --
    # it looked like a garbled label rather than a layout fault, which is what
    # made it easy to miss.
    $gridRow = [int][Math]::Floor($i / $Cols)
    $x = 0
    for ($k = 0; $k -lt $gridCol; $k++) { $x += $colW[$k] }
    $y = $gridRow * ($targetH + $LabelH)
    $g.DrawImage($img, [System.Drawing.Rectangle]::new($x, $y, [int]($widths[$i]), $targetH),
        $t.X, $t.Y, $t.W, $t.H, [System.Drawing.GraphicsUnit]::Pixel)
    $g.DrawString("$($t.Label)  ($($t.W)x$($t.H))", $font, $brush, [float]($x + 4), [float]($y + $targetH + 2))
    $img.Dispose()
}

$g.Dispose()
$sheet.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$sheet.Dispose()
Write-Output "$Out  ${sheetW}x${sheetH}  $($tiles.Count) specimens at common height $targetH"