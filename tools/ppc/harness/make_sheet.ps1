# Builds a contact sheet from a baked spritesheet, so a pose sequence can actually be
# looked at. Parsing a 2184-wide atlas strip in your head does not work, and a green test
# suite says nothing about whether a frame reads correctly.
#
#   .\make_sheet.ps1 -Dir <bake-dir> -Name <basename> [-Indices 0,4,8] [-Families a,b,c]
#
# Without -Families it lays out the sampled frames of a single clip vertically. With
# -Families it lays out each family's FINAL frame vertically, which is how you compare
# how a pose reads across body types.
param(
    [Parameter(Mandatory = $true)][string]$Dir,
    [Parameter(Mandatory = $true)][string]$Name,
    [int[]]$Indices,
    [string[]]$Families,
    [string]$Out = "sheet.png"
)

Add-Type -AssemblyName System.Drawing

$tiles = @()
if ($Families) {
    foreach ($f in $Families) {
        $m = Get-Content "$Dir/$Name`_$f.json" -Raw | ConvertFrom-Json
        $im = [System.Drawing.Image]::FromFile("$Dir/$Name`_${f}_0.png")
        $frames = $m.clips[0].frames
        $last = $frames[$frames.Count - 1]
        $tiles += , @($im, [int]$last.x, [int]$last.y, [int]$m.frameWidth, [int]$m.frameHeight)
    }
} else {
    # One manifest filename for both art layouts: the bake writes manifest.json.
    if (-not $Indices) {
        $m = Get-Content "$Dir/manifest.json" -Raw | ConvertFrom-Json
        $n = $m.clips[0].frames.Count
        $Indices = @(0, 2, 4, 6, 7, 9, 11, 13) | Where-Object { $_ -lt $n }
    }
    $m = Get-Content "$Dir/manifest.json" -Raw | ConvertFrom-Json
    $im = [System.Drawing.Image]::FromFile("$Dir/${Name}_0.png")
    foreach ($i in $Indices) {
        $f = $m.clips[0].frames[$i]
        $tiles += , @($im, [int]$f.x, [int]$f.y, [int]$m.frameWidth, [int]$m.frameHeight)
    }
}

# Measure-Object yields a double, and the Bitmap constructor rejects non-integer sizes.
$maxW = [int](($tiles | ForEach-Object { $_[3] } | Measure-Object -Maximum).Maximum)
$maxH = [int](($tiles | ForEach-Object { $_[4] } | Measure-Object -Maximum).Maximum)
$sheet = [System.Drawing.Bitmap]::new($maxW, [int]($maxH * $tiles.Count))

$g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::FromArgb(255, 25, 25, 32))
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

for ($k = 0; $k -lt $tiles.Count; $k++) {
    $t = $tiles[$k]
    $src = [System.Drawing.Rectangle]::new($t[1], $t[2], $t[3], $t[4])
    $dst = [System.Drawing.Rectangle]::new(0, [int]($k * $maxH), $t[3], $t[4])
    $g.DrawImage($t[0], $dst, $src, [System.Drawing.GraphicsUnit]::Pixel)
}

$g.Dispose()
# An absolute -Out wins; otherwise the sheet lands beside the bake it came from.
$outPath = if ([System.IO.Path]::IsPathRooted($Out)) { $Out } else { "$Dir/$Out" }
$sheet.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
$sheet.Dispose()
# Only dispose images we opened ourselves; the single-clip case shares one across tiles.
if (-not $Families) { $im.Dispose() } else { $tiles | ForEach-Object { $_[0].Dispose() } }

Write-Output "$Dir/$Out  ${maxW}x$([int]($maxH * $tiles.Count))  $($tiles.Count) tiles"
