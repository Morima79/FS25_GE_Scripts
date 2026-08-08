#requires -Version 5.1

<#
.SYNOPSIS
Entpackt FS25-Mod-ZIP-Dateien in gleichnamige Zielordner.

.DESCRIPTION
Das Skript verarbeitet alle ZIP-Dateien direkt im Quellordner. Für jedes
Archiv wird im Zielordner ein Unterordner mit dem ZIP-Dateinamen ohne
Erweiterung erstellt. Ein bereits vorhandener Unterordner wird ersetzt.

Der Mod-Typ wird anhand der modDesc.xml und der dort referenzierten
Store-Item-XML-Dateien als Map, Vehicle, Placeable, Mixed oder Unknown
bestimmt. Mit -ExcludeVehicleMods werden reine Fahrzeug-Mods übersprungen.

Die Archive werden zuerst in einen temporären Ordner entpackt. Der bestehende
Zielordner wird erst ersetzt, nachdem das Archiv vollständig und ohne
unzulässige Pfade entpackt wurde.

.EXAMPLE
.\PowerShell\Helpers\Expand-FS25ModArchives.ps1 `
  -SourceFolderPath 'D:\FS25\mods' `
  -OutputFolderPath 'D:\FS25\modsExtracted'

.EXAMPLE
.\PowerShell\Helpers\Expand-FS25ModArchives.ps1 `
  -SourceFolderPath 'D:\FS25\mods' `
  -OutputFolderPath 'D:\FS25\modsExtracted' `
  -ExcludeVehicleMods
#>

[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param
(
  [Parameter(Mandatory = $true)]
  [ValidateNotNullOrEmpty()]
  [string] $SourceFolderPath,

  [Parameter(Mandatory = $true)]
  [ValidateNotNullOrEmpty()]
  [string] $OutputFolderPath,

  [Parameter()]
  [switch] $ExcludeVehicleMods
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Resolve-ExistingFolder {
  [CmdletBinding()]
  param
  (
    [Parameter(Mandatory = $true)]
    [string] $Path,

    [Parameter(Mandatory = $true)]
    [string] $Description
  )

  if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
    throw "$Description wurde nicht gefunden: $Path"
  }

  return (Resolve-Path -LiteralPath $Path).Path
}

function Get-NormalizedArchivePath {
  [CmdletBinding()]
  param
  (
    [Parameter(Mandatory = $true)]
    [string] $Path
  )

  return $Path.Replace('\', '/').TrimStart('/')
}

function Get-ArchiveEntryLookup {
  [CmdletBinding()]
  param
  (
    [Parameter(Mandatory = $true)]
    [System.IO.Compression.ZipArchive] $Archive
  )

  $lookup = @{}

  foreach ($entry in $Archive.Entries) {
    if ([string]::IsNullOrEmpty($entry.Name)) {
      continue
    }

    $normalizedPath = Get-NormalizedArchivePath -Path $entry.FullName

    if (-not $lookup.ContainsKey($normalizedPath)) {
      $lookup[$normalizedPath] = $entry
    }
  }

  return $lookup
}

function Read-ArchiveXml {
  [CmdletBinding()]
  param
  (
    [Parameter(Mandatory = $true)]
    [System.IO.Compression.ZipArchiveEntry] $Entry
  )

  $stream = $null
  $reader = $null
  $xmlReader = $null

  try {
    $stream = $Entry.Open()
    $reader = [System.IO.StreamReader]::new(
      $stream,
      [System.Text.Encoding]::UTF8,
      $true
    )

    $settings = [System.Xml.XmlReaderSettings]::new()
    $settings.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
    $settings.XmlResolver = $null

    $xmlReader = [System.Xml.XmlReader]::Create($reader, $settings)
    $document = [System.Xml.XmlDocument]::new()
    $document.XmlResolver = $null
    $document.Load($xmlReader)

    return $document
  }
  finally {
    if ($null -ne $xmlReader) {
      $xmlReader.Dispose()
    }

    if ($null -ne $reader) {
      $reader.Dispose()
    }
    elseif ($null -ne $stream) {
      $stream.Dispose()
    }
  }
}

function Get-FS25ModType {
  [CmdletBinding()]
  param
  (
    [Parameter(Mandatory = $true)]
    [System.IO.Compression.ZipArchive] $Archive
  )

  $entryLookup = Get-ArchiveEntryLookup -Archive $Archive

  if (-not $entryLookup.ContainsKey('modDesc.xml')) {
    return 'Unknown'
  }

  $modDesc = Read-ArchiveXml -Entry $entryLookup['modDesc.xml']

  if ($null -ne $modDesc.SelectSingleNode('/modDesc/maps/map')) {
    return 'Map'
  }

  $hasVehicle = $false
  $hasPlaceable = $false
  $storeItems = @($modDesc.SelectNodes('/modDesc/storeItems/storeItem'))

  foreach ($storeItem in $storeItems) {
    $rootNode = $storeItem.GetAttribute('rootNode')

    if ($rootNode -ieq 'vehicle') {
      $hasVehicle = $true
      continue
    }

    if ($rootNode -ieq 'placeable') {
      $hasPlaceable = $true
      continue
    }

    $xmlFilename = $storeItem.GetAttribute('xmlFilename')

    if ([string]::IsNullOrWhiteSpace($xmlFilename) -or
      $xmlFilename.StartsWith('$')) {
      continue
    }

    $entryPath = Get-NormalizedArchivePath -Path $xmlFilename

    if (-not $entryLookup.ContainsKey($entryPath)) {
      continue
    }

    $storeItemDocument = Read-ArchiveXml -Entry $entryLookup[$entryPath]
    $documentElement = $storeItemDocument.DocumentElement

    if ($null -eq $documentElement) {
      continue
    }

    if ($documentElement.LocalName -ieq 'vehicle') {
      $hasVehicle = $true
    }
    elseif ($documentElement.LocalName -ieq 'placeable') {
      $hasPlaceable = $true
    }
  }

  if ($hasVehicle -and $hasPlaceable) {
    return 'Mixed'
  }

  if ($hasVehicle) {
    return 'Vehicle'
  }

  if ($hasPlaceable) {
    return 'Placeable'
  }

  return 'Unknown'
}

function Expand-ZipArchiveSafely {
  [CmdletBinding()]
  param
  (
    [Parameter(Mandatory = $true)]
    [System.IO.Compression.ZipArchive] $Archive,

    [Parameter(Mandatory = $true)]
    [string] $DestinationFolderPath
  )

  $destinationRoot = [System.IO.Path]::GetFullPath(
    $DestinationFolderPath
  )

  if (-not $destinationRoot.EndsWith(
      [System.IO.Path]::DirectorySeparatorChar.ToString(),
      [System.StringComparison]::Ordinal
    )) {
    $destinationRoot += [System.IO.Path]::DirectorySeparatorChar
  }

  [System.IO.Directory]::CreateDirectory($destinationRoot) | Out-Null

  foreach ($entry in $Archive.Entries) {
    $relativePath = $entry.FullName.Replace(
      '/',
      [System.IO.Path]::DirectorySeparatorChar
    )

    $targetPath = [System.IO.Path]::GetFullPath(
      [System.IO.Path]::Combine($destinationRoot, $relativePath)
    )

    if (-not $targetPath.StartsWith(
        $destinationRoot,
        [System.StringComparison]::OrdinalIgnoreCase
      )) {
      throw "Das Archiv enthält einen unzulässigen Pfad: $($entry.FullName)"
    }

    if ([string]::IsNullOrEmpty($entry.Name)) {
      [System.IO.Directory]::CreateDirectory($targetPath) | Out-Null
      continue
    }

    $targetDirectory = [System.IO.Path]::GetDirectoryName($targetPath)
    [System.IO.Directory]::CreateDirectory($targetDirectory) | Out-Null

    $sourceStream = $null
    $targetStream = $null

    try {
      $sourceStream = $entry.Open()
      $targetStream = [System.IO.File]::Open(
        $targetPath,
        [System.IO.FileMode]::Create,
        [System.IO.FileAccess]::Write,
        [System.IO.FileShare]::None
      )

      $sourceStream.CopyTo($targetStream)
    }
    finally {
      if ($null -ne $targetStream) {
        $targetStream.Dispose()
      }

      if ($null -ne $sourceStream) {
        $sourceStream.Dispose()
      }
    }
  }
}

$sourceFolderFullPath = Resolve-ExistingFolder `
  -Path $SourceFolderPath `
  -Description 'Quellordner'

if (Test-Path -LiteralPath $OutputFolderPath -PathType Container) {
  $outputFolderFullPath = (Resolve-Path -LiteralPath $OutputFolderPath).Path
}
else {
  $outputFolderFullPath = [System.IO.Path]::GetFullPath($OutputFolderPath)
}

$archives = @(
  Get-ChildItem `
    -LiteralPath $sourceFolderFullPath `
    -Filter '*.zip' `
    -File |
  Sort-Object -Property Name
)

if ($archives.Count -eq 0) {
  Write-Warning "Im Quellordner wurden keine ZIP-Dateien gefunden: $sourceFolderFullPath"
  return
}

$results = [System.Collections.Generic.List[object]]::new()

foreach ($archiveFile in $archives) {
  $archive = $null
  $temporaryFolderPath = $null
  $modType = 'Unknown'
  $targetFolderPath = Join-Path `
    -Path $outputFolderFullPath `
    -ChildPath $archiveFile.BaseName

  try {
    $archive = [System.IO.Compression.ZipFile]::OpenRead(
      $archiveFile.FullName
    )

    $modType = Get-FS25ModType -Archive $archive

    if ($ExcludeVehicleMods -and $modType -eq 'Vehicle') {
      Write-Host "Übersprungen (Vehicle): $($archiveFile.Name)"

      $results.Add(
        [pscustomobject] @{
          Archive = $archiveFile.FullName
          Target  = $targetFolderPath
          Type    = $modType
          Status  = 'Skipped'
        }
      )

      continue
    }

    if ($modType -eq 'Unknown') {
      Write-Warning "Mod-Typ konnte nicht bestimmt werden: $($archiveFile.Name)"
    }

    if (-not $PSCmdlet.ShouldProcess(
        $targetFolderPath,
        "Archiv '$($archiveFile.Name)' als Typ '$modType' entpacken"
      )) {
      $results.Add(
        [pscustomobject] @{
          Archive = $archiveFile.FullName
          Target  = $targetFolderPath
          Type    = $modType
          Status  = 'WhatIf'
        }
      )

      continue
    }

    $temporaryFolderPath = Join-Path `
      -Path $outputFolderFullPath `
      -ChildPath ('.FS25Extract_{0}' -f [System.Guid]::NewGuid().ToString('N'))

    [System.IO.Directory]::CreateDirectory($outputFolderFullPath) | Out-Null

    Expand-ZipArchiveSafely `
      -Archive $archive `
      -DestinationFolderPath $temporaryFolderPath

    $archive.Dispose()
    $archive = $null

    if (Test-Path -LiteralPath $targetFolderPath) {
      Remove-Item `
        -LiteralPath $targetFolderPath `
        -Recurse `
        -Force
    }

    Move-Item `
      -LiteralPath $temporaryFolderPath `
      -Destination $targetFolderPath

    $temporaryFolderPath = $null

    Write-Host "Entpackt ($modType): $($archiveFile.Name)"

    $results.Add(
      [pscustomobject] @{
        Archive = $archiveFile.FullName
        Target  = $targetFolderPath
        Type    = $modType
        Status  = 'Extracted'
      }
    )
  }
  catch {
    Write-Error `
      -Message "Fehler bei '$($archiveFile.FullName)': $($_.Exception.Message)" `
      -ErrorAction Continue

    $results.Add(
      [pscustomobject] @{
        Archive = $archiveFile.FullName
        Target  = $targetFolderPath
        Type    = $modType
        Status  = 'Failed'
      }
    )
  }
  finally {
    if ($null -ne $archive) {
      $archive.Dispose()
    }

    if ($null -ne $temporaryFolderPath -and
      (Test-Path -LiteralPath $temporaryFolderPath)) {
      Remove-Item `
        -LiteralPath $temporaryFolderPath `
        -Recurse `
        -Force `
        -ErrorAction SilentlyContinue
    }
  }
}

$extractedCount = @(
  $results | Where-Object Status -EQ 'Extracted'
).Count

$skippedCount = @(
  $results | Where-Object Status -EQ 'Skipped'
).Count

$failedCount = @(
  $results | Where-Object Status -EQ 'Failed'
).Count

Write-Host ''
Write-Host 'Entpacken abgeschlossen:'
Write-Host "  Erfolgreich: $extractedCount"
Write-Host "  Übersprungen: $skippedCount"
Write-Host "  Fehlgeschlagen: $failedCount"

$results
