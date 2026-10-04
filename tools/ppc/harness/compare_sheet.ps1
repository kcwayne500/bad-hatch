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
    [int]$LabelH = 18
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
# sprites are 44-72px tall, which is unreadable at 1:1.
$targetH = $CellH
$widths = @($tiles | ForEach-Object { [int]($_.W * ($targetH / $_.H)) })
$sheetW = [int](($widths | Measure-Object -Maximum).Maximum)
$sheetH = [int]($targetH * $tiles.Count + $LabelH * $tiles.Count)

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
    $w = [int]($t.W * ($targetH / $t.H))
    $g.DrawImage($img, [System.Drawing.Rectangle]::new(0, [int]($i * ($targetH + $LabelH)), $w, $targetH),
        $t.X, $t.Y, $t.W, $t.H, [System.Drawing.GraphicsUnit]::Pixel)
    $g.DrawString("$($t.Label)  ($($t.W)x$($t.H))", $font, $brush, [float]4, [float]($i * ($targetH + $LabelH) + $targetH + 2))
    $img.Dispose()
}

$g.Dispose()
$sheet.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$sheet.Dispose()
Write-Output "$Out  ${sheetW}x${sheetH}  $($tiles.Count) specimens at common height $targetH"