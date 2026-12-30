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

$width = 16
$height = 240
$fadeStart = 130
$topVeil = [System.Drawing.Bitmap]::new($width, $height)
try {
    for ($y = 0; $y -lt $height; $y++) {
        $t = [Math]::Max(0.0, ($y - $fadeStart) / ($height - 1 - $fadeStart))
        $alpha = [int](217 * (1 - $t * $t * (3 - 2 * $t)))
        $color = [System.Drawing.Color]::FromArgb($alpha, 0, 0, 0)
        for ($x = 0; $x -lt $width; $x++) {
            $topVeil.SetPixel($x, $y, $color)
        }
    }
    $topVeil.Save((Join-Path $media 'velo-alto.png'), [System.Drawing.Imaging.ImageFormat]::Png)
} finally {
    $topVeil.Dispose()
}

function Write-Icon($name, [scriptblock]$draw) {
    Write-Png (Join-Path $media "ico-$name.png") 96 96 {
        param($graphics)
        $pen = [System.Drawing.Pen]::new([System.Drawing.Color]::White, 7)
        $pen.StartCap = 'Round'
        $pen.EndCap = 'Round'
        $pen.LineJoin = 'Round'
        try { & $draw $graphics $pen }
        finally { $pen.Dispose() }
    }
}

Write-Icon 'peliculas' {
    param($graphics, $pen)
    $graphics.DrawRectangle($pen, 10, 39, 76, 46)
    $graphics.DrawLine($pen, 10, 54, 86, 54)
    $graphics.DrawPolygon($pen, [System.Drawing.Point[]]@(
        [System.Drawing.Point]::new(10, 39)
        [System.Drawing.Point]::new(85, 23)
        [System.Drawing.Point]::new(82, 9)
        [System.Drawing.Point]::new(7, 25)
    ))
    $graphics.DrawLine($pen, 28, 21, 39, 33)
    $graphics.DrawLine($pen, 53, 15, 64, 27)
}

Write-Icon 'series' {
    param($graphics, $pen)
    $screen = New-RoundedPath 9 13 78 53 9
    try { $graphics.DrawPath($pen, $screen) }
    finally { $screen.Dispose() }
    $graphics.DrawLine($pen, 48, 66, 48, 83)
    $graphics.DrawLine($pen, 26, 83, 70, 83)
}

Write-Icon 'seguir' {
    param($graphics, $pen)
    $graphics.DrawEllipse($pen, 9, 9, 78, 78)
    $graphics.DrawPolygon($pen, [System.Drawing.Point[]]@(
        [System.Drawing.Point]::new(40, 31)
        [System.Drawing.Point]::new(64, 48)
        [System.Drawing.Point]::new(40, 65)
    ))
}

Write-Icon 'medias' {
    param($graphics, $pen)
    $graphics.DrawEllipse($pen, 9, 9, 78, 78)
    $graphics.DrawLines($pen, [System.Drawing.Point[]]@(
        [System.Drawing.Point]::new(48, 25)
        [System.Drawing.Point]::new(48, 48)
        [System.Drawing.Point]::new(64, 56)
    ))
}

Write-Icon 'telenovelas' {
    param($graphics, $pen)
    $heart = [System.Drawing.Drawing2D.GraphicsPath]::new()
    try {
        $heart.AddBezier(48, 83, 39, 75, 9, 55, 9, 35)
        $heart.AddBezier(9, 35, 9, 12, 35, 7, 48, 26)
        $heart.AddBezier(48, 26, 61, 7, 87, 12, 87, 35)
        $heart.AddBezier(87, 35, 87, 55, 57, 75, 48, 83)
        $heart.CloseFigure()
        $graphics.DrawPath($pen, $heart)
    } finally {
        $heart.Dispose()
    }
}

Write-Icon 'mas' {
    param($graphics, $pen)
    foreach ($y in 9, 54) {
        foreach ($x in 9, 54) {
            $square = New-RoundedPath $x $y 33 33 6
            try { $graphics.DrawPath($pen, $square) }
            finally { $square.Dispose() }
        }
    }
}
