#requires -Version 5.1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$skin = Join-Path $PSScriptRoot 'skin.galaxia'
$media = Join-Path $skin 'media/galaxia'
[void][System.IO.Directory]::CreateDirectory($media)

function New-RoundedPath($x, $y, $width, $height, $radius) {
    $path = [System.Drawing.Drawing2D.GraphicsPath]::new()
    $diameter = 2 * $radius
    $path.AddArc($x, $y, $diameter, $diameter, 180, 90)
    $path.AddArc(($x + $width - $diameter), $y, $diameter, $diameter, 270, 90)
    $path.AddArc(($x + $width - $diameter), ($y + $height - $diameter), $diameter, $diameter, 0, 90)
    $path.AddArc($x, ($y + $height - $diameter), $diameter, $diameter, 90, 90)
    $path.CloseFigure()
    $path
}

function Write-Png($path, $width, $height, [scriptblock]$paint) {
    $bitmap = [System.Drawing.Bitmap]::new($width, $height)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    try {
        $graphics.SmoothingMode = 'AntiAlias'
        $graphics.PixelOffsetMode = 'Half'
        & $paint $graphics
        $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    } finally {
        $graphics.Dispose()
        $bitmap.Dispose()
    }
}

Write-Png (Join-Path $media 'card.png') 291 163 {
    param($graphics)
    $card = New-RoundedPath 0 0 291 163 25
    try { $graphics.FillPath([System.Drawing.Brushes]::White, $card) }
    finally { $card.Dispose() }
}
Write-Png (Join-Path $media 'circle.png') 68 68 {
    param($graphics)
    $graphics.FillEllipse([System.Drawing.Brushes]::White, 0, 0, 68, 68)
}
Write-Png (Join-Path $media 'pill.png') 80 76 {
    param($graphics)
    $pill = New-RoundedPath 0 0 80 76 38
    try { $graphics.FillPath([System.Drawing.Brushes]::White, $pill) }
    finally { $pill.Dispose() }
}
Write-Png (Join-Path $media 'halo.png') 323 195 {
    param($graphics)
    $ring = New-RoundedPath 14 14 295 167 27
    try {
        $alpha = @(3, 5, 9, 14, 23, 40)
        for ($i = 0; $i -lt $alpha.Count; $i++) {
            $pen = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb($alpha[$i], 255, 255, 255), (28 - 4 * $i))
            try { $graphics.DrawPath($pen, $ring) }
            finally { $pen.Dispose() }
        }
        $pen = [System.Drawing.Pen]::new([System.Drawing.Color]::White, 4)
        try { $graphics.DrawPath($pen, $ring) }
        finally { $pen.Dispose() }
    } finally {
        $ring.Dispose()
    }
}

$galaxyPath = Join-Path $skin 'extras/backgrounds/galaxia.jpg'
Copy-Item -LiteralPath $galaxyPath -Destination (Join-Path $skin 'resources/fanart.jpg') -Force
$galaxy = [System.Drawing.Image]::FromFile($galaxyPath)
try {
    Write-Png (Join-Path $skin 'resources/icon.png') 512 512 {
        param($graphics)
        $graphics.InterpolationMode = 'HighQualityBicubic'
        $side = [Math]::Min($galaxy.Width, $galaxy.Height)
        $destination = [System.Drawing.Rectangle]::new(0, 0, 512, 512)
        $graphics.DrawImage($galaxy, $destination, [int](($galaxy.Width - $side) / 2),
            [int](($galaxy.Height - $side) / 2), $side, $side, [System.Drawing.GraphicsUnit]::Pixel)
    }
} finally {
    $galaxy.Dispose()
}
