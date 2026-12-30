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

Write-Png (Join-Path $media 'card.png') 64 64 {
    param($graphics)
    $card = New-RoundedPath 0 0 64 64 16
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
Write-Png (Join-Path $media 'marco.png') 64 64 {
    param($graphics)
    $ring = New-RoundedPath 2 2 60 60 18
    $pen = [System.Drawing.Pen]::new([System.Drawing.Color]::White, 4)
    try { $graphics.DrawPath($pen, $ring) }
    finally {
        $pen.Dispose()
        $ring.Dispose()
    }
}

function Write-Mask($name, $width, $height) {
    Write-Png (Join-Path $media $name) $width $height {
        param($graphics)
        $shape = New-RoundedPath 0 0 $width $height 16
        try { $graphics.FillPath([System.Drawing.Brushes]::White, $shape) }
        finally { $shape.Dispose() }
    }
}

Write-Mask 'mascara-cartel.png' 200 300
Write-Mask 'mascara-episodio.png' 380 214

$width = 480
$height = 270
$veil = [System.Drawing.Bitmap]::new($width, $height)
try {
    $horizontal = for ($x = 0; $x -lt $width; $x++) {
        $t = [Math]::Min(1.0, $x / (0.55 * ($width - 1)))
        $t * $t * (3 - 2 * $t)
    }
    for ($y = 0; $y -lt $height; $y++) {
        $t = [Math]::Min(1.0, ($height - 1 - $y) / (0.35 * ($height - 1)))
        $vertical = $t * $t * (3 - 2 * $t)
        for ($x = 0; $x -lt $width; $x++) {
            $alpha = [int](255 * $horizontal[$x] * $vertical)
            $veil.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($alpha, 255, 255, 255))
        }
    }
    $veil.Save((Join-Path $media 'velo.png'), [System.Drawing.Imaging.ImageFormat]::Png)
} finally {
    $veil.Dispose()
}
