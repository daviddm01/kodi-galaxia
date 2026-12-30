#requires -Version 5.1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Get-AddonVersion([System.Xml.XmlElement]$addon, [string]$id) {
    if ($null -eq $addon -or $addon.LocalName -cne 'addon' -or $addon.GetAttribute('id') -cne $id) {
        throw "El identificador de addon.xml debe coincidir con la carpeta de ${id}."
    }
    $version = $addon.GetAttribute('version')
    if ($version -notmatch '^[0-9]+\.[0-9]+\.[0-9]+\z') {
        throw "Version no valida para ${id}: $version. Usa tres numeros separados por puntos."
    }
    return [version]::Parse($version)
}

function Write-Checksum([string]$path) {
    $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
    [System.IO.File]::WriteAllText("$path.sha256", $hash, [System.Text.Encoding]::ASCII)
}

function Test-SameZipContent($previous, $current) {
    if ($previous.Entries.Count -ne $current.Entries.Count) { return $false }
    $comparer = [System.Collections.StructuralComparisons]::StructuralEqualityComparer
    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($oldEntry in $previous.Entries) {
        $newEntry = $current.GetEntry($oldEntry.FullName)
        if (-not $seen.Add($oldEntry.FullName) -or $null -eq $newEntry -or
            $oldEntry.Length -ne $newEntry.Length) {
            return $false
        }

        $oldReader = [System.IO.BinaryReader]::new($oldEntry.Open())
        try {
            $newReader = [System.IO.BinaryReader]::new($newEntry.Open())
            try {
                do {
                    $oldBytes = $oldReader.ReadBytes(65536)
                    $newBytes = $newReader.ReadBytes(65536)
                    if (-not $comparer.Equals($oldBytes, $newBytes)) { return $false }
                } while ($oldBytes.Length -gt 0)
            } finally {
                $newReader.Dispose()
            }
        } finally {
            $oldReader.Dispose()
        }
    }
    return $true
}

function New-AddonPackage([string]$id, [string]$staging, [string]$published, $oldIndex) {
    $source = Join-Path $PSScriptRoot $id
    $sourceManifest = [System.Xml.XmlDocument]::new()
    $sourceManifest.Load((Join-Path $source 'addon.xml'))
    $version = Get-AddonVersion $sourceManifest.DocumentElement $id
    $versionText = $sourceManifest.DocumentElement.GetAttribute('version')
    $previousZip = $null
    if ($null -ne $oldIndex) {
        $previousAddons = $oldIndex.SelectNodes("/addons/addon[@id='$id']")
        if ($previousAddons.Count -ne 1) { throw "El indice publicado debe incluir un unico $id." }
        $oldVersion = Get-AddonVersion $previousAddons[0] $id
        $oldVersionText = $previousAddons[0].GetAttribute('version')
        $previousZip = Join-Path $published "$id/$id-$oldVersionText.zip"
        if (-not [System.IO.File]::Exists($previousZip)) { throw "Falta el ZIP publicado $id-$oldVersionText.zip." }
        if ($version -lt $oldVersion) {
            throw "La version de $id baja de $oldVersionText a $versionText."
        }
    }

    $destination = Join-Path $staging $id
    [void][System.IO.Directory]::CreateDirectory($destination)
    $zip = Join-Path $destination "$id-$versionText.zip"
    $files = @(Get-ChildItem -LiteralPath $source -Recurse -File -Force)
    [string[]]$paths = @($files | ForEach-Object { $_.FullName.Substring($source.Length + 1).Replace('\', '/') })
    [Array]::Sort($paths, [StringComparer]::Ordinal)
    $archive = [System.IO.Compression.ZipFile]::Open($zip, 'Create')
    try {
        foreach ($relative in $paths) {
            $entry = $archive.CreateEntry("$id/$relative", 'Optimal')
            $entry.LastWriteTime = [DateTimeOffset]::new(2000, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
            $inputStream = [System.IO.File]::OpenRead((Join-Path $source $relative))
            try {
                $entryStream = $entry.Open()
                try { $inputStream.CopyTo($entryStream) }
                finally { $entryStream.Dispose() }
            } finally {
                $inputStream.Dispose()
            }
        }
    } finally {
        $archive.Dispose()
    }

    $archive = [System.IO.Compression.ZipFile]::OpenRead($zip)
    try {
        if ($archive.Entries.Count -ne $files.Count -or
            $null -eq $archive.GetEntry("$id/addon.xml") -or
            ($archive.Entries | Where-Object { -not $_.FullName.StartsWith("$id/", [StringComparison]::Ordinal) -or
                                             $_.FullName.Contains('\') })) {
            throw "El ZIP de $id no tiene las rutas esperadas."
        }

        $manifest = $null
        foreach ($entry in $archive.Entries) {
            if ([System.IO.Path]::GetExtension($entry.FullName) -notin '.xml', '.xsp') { continue }
            $document = [System.Xml.XmlDocument]::new()
            $stream = $entry.Open()
            try { $document.Load($stream) }
            catch { throw "XML incorrecto en $($entry.FullName). $($_.Exception.Message)" }
            finally { $stream.Dispose() }
            if ($entry.FullName -ceq "$id/addon.xml") { $manifest = $document.DocumentElement }
        }
        [void](Get-AddonVersion $manifest $id)
        if ($manifest.GetAttribute('version') -cne $versionText) {
            throw "La version de $id cambio durante el empaquetado. Vuelve a ejecutar el script."
        }

        if ($null -ne $previousZip -and $version -eq $oldVersion) {
            $previous = [System.IO.Compression.ZipFile]::OpenRead($previousZip)
            try {
                if ($versionText -cne $oldVersionText -or -not (Test-SameZipContent $previous $archive)) {
                    throw "El contenido de $id cambio sin subir la version $oldVersionText."
                }
            } finally {
                $previous.Dispose()
            }
        }

        foreach ($asset in $manifest.SelectNodes("extension[@point='xbmc.addon.metadata']/assets/*")) {
            $relative = $asset.InnerText
            if ($relative -match '(^/|\\|:|(^|/)\.{1,2}(/|$))' -or [string]::IsNullOrWhiteSpace($relative)) {
                throw "Ruta de recurso no valida en ${id}: $relative."
            }
            $entry = $archive.GetEntry("$id/$relative")
            if ($null -eq $entry) { throw "Falta el recurso $relative declarado en $id." }
            $target = Join-Path $destination $relative
            [void][System.IO.Directory]::CreateDirectory([System.IO.Path]::GetDirectoryName($target))
            [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target)
        }
    } finally {
        $archive.Dispose()
    }

    Write-Checksum $zip
    return $manifest
}

$repo = Join-Path $PSScriptRoot 'repo'
$staging = Join-Path $PSScriptRoot ("{0}.tmp" -f [Guid]::NewGuid())
$backup = Join-Path $PSScriptRoot ("{0}.tmp" -f [Guid]::NewGuid())

# Lock before reading repo so a second run cannot compare against an older publication.
$mutex = [System.Threading.Mutex]::new($false, 'Local\KodiGalaxiaPackaging')
$locked = $false
$installed = $false
try {
    try { $locked = $mutex.WaitOne() }
    catch [System.Threading.AbandonedMutexException] { $locked = $true }

    $oldIndex = $null
    if (Test-Path -LiteralPath $repo) {
        $publishedIndex = Join-Path $repo 'addons.xml'
        if (-not [System.IO.File]::Exists($publishedIndex)) { throw 'Falta repo/addons.xml.' }
        $oldIndex = [System.Xml.XmlDocument]::new()
        $oldIndex.Load($publishedIndex)
        if ($oldIndex.DocumentElement.LocalName -cne 'addons') { throw 'El indice publicado debe tener raiz addons.' }
    }

    [void][System.IO.Directory]::CreateDirectory($staging)
    $index = [System.Xml.XmlDocument]::new()
    [void]$index.AppendChild($index.CreateXmlDeclaration('1.0', 'UTF-8', $null))
    $root = $index.AppendChild($index.CreateElement('addons'))
    foreach ($id in 'repository.galaxia', 'skin.galaxia') {
        $addon = New-AddonPackage $id $staging $repo $oldIndex
        [void]$root.AppendChild($index.ImportNode($addon, $true))
    }

    $indexPath = Join-Path $staging 'addons.xml'
    $settings = [System.Xml.XmlWriterSettings]::new()
    $settings.Encoding = [System.Text.UTF8Encoding]::new($false)
    $settings.Indent = $true
    $settings.NewLineChars = "`n"
    $writer = [System.Xml.XmlWriter]::Create($indexPath, $settings)
    try { $index.Save($writer) }
    finally { $writer.Dispose() }

    # XmlWriter spells the encoding name in lowercase. Keep the requested index declaration.
    $indexText = [System.IO.File]::ReadAllText($indexPath)
    $declaration = $indexText.IndexOf('?>', [StringComparison]::Ordinal)
    $declarationText = $indexText.Substring(0, $declaration).Replace('encoding="utf-8"', 'encoding="UTF-8"')
    [System.IO.File]::WriteAllText($indexPath, $declarationText + $indexText.Substring($declaration), $settings.Encoding)
    Write-Checksum $indexPath

    if ($null -ne $oldIndex) { [System.IO.Directory]::Move($repo, $backup) }
    try {
        [System.IO.Directory]::Move($staging, $repo)
        $installed = $true
    } catch {
        if ([System.IO.Directory]::Exists($backup)) {
            try { [System.IO.Directory]::Move($backup, $repo) }
            catch { throw "No se pudo restaurar repo/. La version anterior sigue en $backup. $($_.Exception.Message)" }
        }
        throw
    }
    Write-Output 'repo/ generado y validado.'
} finally {
    try {
        if ([System.IO.Directory]::Exists($staging)) { [System.IO.Directory]::Delete($staging, $true) }
        if ($installed -and [System.IO.Directory]::Exists($backup)) { [System.IO.Directory]::Delete($backup, $true) }
    } finally {
        if ($locked) { $mutex.ReleaseMutex() }
        $mutex.Dispose()
    }
}
