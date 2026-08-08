#requires -Version 5.1

<#
.SYNOPSIS
Entpackt eine FS25-Map und ihre Mod-Abhängigkeiten.

.DESCRIPTION
Das Skript liest die Abhängigkeiten aus der modDesc.xml einer Map-ZIP-Datei
und sucht die gleichnamigen ZIP-Dateien im angegebenen Abhängigkeitsordner.
Abhängigkeiten der gefundenen Mods werden rekursiv ebenfalls berücksichtigt.

Die Map und alle aufgelösten Mod-Archive werden in separate, nach dem
ZIP-Dateinamen benannte Unterordner des Zielordners entpackt. Vorhandene
Zielordner werden erst ersetzt, nachdem alle Archive erfolgreich in einen
temporären Ordner entpackt wurden.

Fehlende oder mehrdeutige Abhängigkeiten beenden den Lauf vor Änderungen am
Zielordner. Unzulässige Pfade in einem ZIP werden abgewiesen.

.EXAMPLE
.\PowerShell\Helpers\Expand-FS25MapWithDependencies.ps1 `
  -MapZipFilePath 'D:\FS25\mods\FS25_MyMap.zip' `
  -DependencyFolderPath 'D:\FS25\mods' `
  -OutputFolderPath 'D:\FS25\modsExtracted'

.EXAMPLE
.\PowerShell\Helpers\Expand-FS25MapWithDependencies.ps1 `
  -MapZipFilePath 'D:\FS25\mods\FS25_MyMap.zip' `
  -DependencyFolderPath 'D:\FS25\mods' `
  -OutputFolderPath 'D:\FS25\modsExtracted' `
  -WhatIf
#>

[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param
(
  [Parameter(Mandatory = $true)]
  [ValidateNotNullOrEmpty()]
  [string] $MapZipFilePath,

  [Parameter(Mandatory = $true)]
  [ValidateNotNullOrEmpty()]
  [string] $DependencyFolderPath,

  [Parameter(Mandatory = $true)]
  [ValidateNotNullOrEmpty()]
  [string] $OutputFolderPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Resolve-ExistingFile {
  [CmdletBinding()]
  param
  (
    [Parameter(Mandatory = $true)]
    [string] $Path,

    [Parameter(Mandatory = $true)]
    [string] $Description
  )

  if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    throw "$Description wurde nicht gefunden: $Path"
  }

  return (Resolve-Path -LiteralPath $Path).Path
}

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

function Get-ModArchiveInfo {
  [CmdletBinding()]
  param
  (
    [Parameter(Mandatory = $true)]
    [string] $ArchiveFilePath
  )

  $archive = $null

  try {
    $archive = [System.IO.Compression.ZipFile]::OpenRead($ArchiveFilePath)
    $entryLookup = Get-ArchiveEntryLookup -Archive $archive

    if (-not $entryLookup.ContainsKey('modDesc.xml')) {
      throw "Das Archiv enthält keine modDesc.xml im Stammverzeichnis."
    }

    $modDesc = Read-ArchiveXml -Entry $entryLookup['modDesc.xml']
    $dependencies = [System.Collections.Generic.List[string]]::new()
    $seenDependencies = @{}

    foreach ($dependencyNode in @(
        $modDesc.SelectNodes('/modDesc/dependencies/dependency')
      )) {
      $dependencyName = $dependencyNode.InnerText.Trim()

      if ([string]::IsNullOrWhiteSpace($dependencyName) -or
        $seenDependencies.ContainsKey($dependencyName)) {
        continue
      }

      $seenDependencies[$dependencyName] = $true
      $dependencies.Add($dependencyName)
    }

    return [pscustomobject] @{
      IsMap        = $null -ne $modDesc.SelectSingleNode('/modDesc/maps/map')
      Dependencies = @($dependencies)
    }
  }
  catch {
    throw "Archiv '$ArchiveFilePath' konnte nicht gelesen werden: $($_.Exception.Message)"
  }
  finally {
    if ($null -ne $archive) {
      $archive.Dispose()
    }
  }
}

function Expand-ZipArchiveSafely {
  [CmdletBinding()]
  param
  (
    [Parameter(Mandatory = $true)]
    [string] $ArchiveFilePath,

    [Parameter(Mandatory = $true)]
    [string] $DestinationFolderPath
  )

  $archive = $null

  try {
    $archive = [System.IO.Compression.ZipFile]::OpenRead($ArchiveFilePath)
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

    foreach ($entry in $archive.Entries) {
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
  finally {
    if ($null -ne $archive) {
      $archive.Dispose()
    }
  }
}

$mapZipFullPath = Resolve-ExistingFile `
  -Path $MapZipFilePath `
  -Description 'Map-ZIP-Datei'

if ([System.IO.Path]::GetExtension($mapZipFullPath) -ine '.zip') {
  throw "Die Map-Datei muss eine ZIP-Datei sein: $mapZipFullPath"
}

$dependencyFolderFullPath = Resolve-ExistingFolder `
  -Path $DependencyFolderPath `
  -Description 'Abhängigkeitsordner'

if (Test-Path -LiteralPath $OutputFolderPath -PathType Container) {
  $outputFolderFullPath = (Resolve-Path -LiteralPath $OutputFolderPath).Path
}
else {
  $outputFolderFullPath = [System.IO.Path]::GetFullPath($OutputFolderPath)
}

$dependencyArchiveLookup = @{}

foreach ($dependencyArchive in @(
    Get-ChildItem `
      -LiteralPath $dependencyFolderFullPath `
      -Filter '*.zip' `
      -File |
    Sort-Object -Property Name
  )) {
  if ($dependencyArchiveLookup.ContainsKey($dependencyArchive.BaseName)) {
    throw "Mehrere ZIP-Dateien passen zur Mod-ID '$($dependencyArchive.BaseName)'."
  }

  $dependencyArchiveLookup[$dependencyArchive.BaseName] = $dependencyArchive.FullName
}

$mapArchiveName = [System.IO.Path]::GetFileNameWithoutExtension($mapZipFullPath)
$mapInfo = Get-ModArchiveInfo -ArchiveFilePath $mapZipFullPath

if (-not $mapInfo.IsMap) {
  throw "Die angegebene ZIP-Datei ist laut modDesc.xml keine Map: $mapZipFullPath"
}

$archivesToProcess = [System.Collections.Generic.List[object]]::new()
$archivesToProcess.Add(
  [pscustomobject] @{
    ModName     = $mapArchiveName
    ArchivePath = $mapZipFullPath
    Kind        = 'Map'
  }
)

$resolvedModNames = @{}
$resolvedModNames[$mapArchiveName] = $true
$pendingDependencies = [System.Collections.Generic.Queue[string]]::new()

foreach ($dependencyName in $mapInfo.Dependencies) {
  $pendingDependencies.Enqueue($dependencyName)
}

$missingDependencies = [System.Collections.Generic.List[string]]::new()

while ($pendingDependencies.Count -gt 0) {
  $dependencyName = $pendingDependencies.Dequeue()

  if ($resolvedModNames.ContainsKey($dependencyName)) {
    continue
  }

  $resolvedModNames[$dependencyName] = $true

  if (-not $dependencyArchiveLookup.ContainsKey($dependencyName)) {
    $missingDependencies.Add($dependencyName)
    continue
  }

  $dependencyArchivePath = $dependencyArchiveLookup[$dependencyName]
  $dependencyInfo = Get-ModArchiveInfo -ArchiveFilePath $dependencyArchivePath

  $archivesToProcess.Add(
    [pscustomobject] @{
      ModName     = $dependencyName
      ArchivePath = $dependencyArchivePath
      Kind        = 'Dependency'
    }
  )

  foreach ($nestedDependencyName in $dependencyInfo.Dependencies) {
    $pendingDependencies.Enqueue($nestedDependencyName)
  }
}

if ($missingDependencies.Count -gt 0) {
  $missingList = (@($missingDependencies | Sort-Object -Unique) -join ', ')
  throw "Folgende Abhängigkeits-ZIPs fehlen in '$dependencyFolderFullPath': $missingList"
}

$approvedArchives = [System.Collections.Generic.List[object]]::new()
$results = [System.Collections.Generic.List[object]]::new()

foreach ($archiveItem in $archivesToProcess) {
  $targetFolderPath = Join-Path `
    -Path $outputFolderFullPath `
    -ChildPath $archiveItem.ModName

  $archiveFullPathWithSeparator = $archiveItem.ArchivePath + `
    [System.IO.Path]::DirectorySeparatorChar
  $targetFullPathWithSeparator = [System.IO.Path]::GetFullPath(
    $targetFolderPath
  ) + [System.IO.Path]::DirectorySeparatorChar

  if ($archiveFullPathWithSeparator.StartsWith(
      $targetFullPathWithSeparator,
      [System.StringComparison]::OrdinalIgnoreCase
    )) {
    throw "Das Quellarchiv liegt im zu ersetzenden Zielordner: $($archiveItem.ArchivePath)"
  }

  if ($PSCmdlet.ShouldProcess(
      $targetFolderPath,
      "Archiv '$([System.IO.Path]::GetFileName($archiveItem.ArchivePath))' entpacken"
    )) {
    $approvedArchives.Add($archiveItem)
  }
  else {
    $results.Add(
      [pscustomobject] @{
        ModName = $archiveItem.ModName
        Archive = $archiveItem.ArchivePath
        Target  = $targetFolderPath
        Kind    = $archiveItem.Kind
        Status  = 'WhatIf'
      }
    )
  }
}

$temporaryRootPath = $null

try {
  if ($approvedArchives.Count -gt 0) {
    [System.IO.Directory]::CreateDirectory($outputFolderFullPath) | Out-Null
    $temporaryRootPath = Join-Path `
      -Path $outputFolderFullPath `
      -ChildPath ('.FS25MapExtract_{0}' -f [System.Guid]::NewGuid().ToString('N'))

    [System.IO.Directory]::CreateDirectory($temporaryRootPath) | Out-Null

    foreach ($archiveItem in $approvedArchives) {
      $temporaryModFolderPath = Join-Path `
        -Path $temporaryRootPath `
        -ChildPath $archiveItem.ModName

      Expand-ZipArchiveSafely `
        -ArchiveFilePath $archiveItem.ArchivePath `
        -DestinationFolderPath $temporaryModFolderPath
    }

    foreach ($archiveItem in $approvedArchives) {
      $temporaryModFolderPath = Join-Path `
        -Path $temporaryRootPath `
        -ChildPath $archiveItem.ModName
      $targetFolderPath = Join-Path `
        -Path $outputFolderFullPath `
        -ChildPath $archiveItem.ModName

      if (Test-Path -LiteralPath $targetFolderPath) {
        Remove-Item `
          -LiteralPath $targetFolderPath `
          -Recurse `
          -Force
      }

      Move-Item `
        -LiteralPath $temporaryModFolderPath `
        -Destination $targetFolderPath

      Write-Host "Entpackt ($($archiveItem.Kind)): $($archiveItem.ModName)"

      $results.Add(
        [pscustomobject] @{
          ModName = $archiveItem.ModName
          Archive = $archiveItem.ArchivePath
          Target  = $targetFolderPath
          Kind    = $archiveItem.Kind
          Status  = 'Extracted'
        }
      )
    }
  }
}
finally {
  if ($null -ne $temporaryRootPath -and
    (Test-Path -LiteralPath $temporaryRootPath)) {
    Remove-Item `
      -LiteralPath $temporaryRootPath `
      -Recurse `
      -Force `
      -ErrorAction SilentlyContinue
  }
}

$extractedCount = @(
  $results | Where-Object Status -EQ 'Extracted'
).Count

$whatIfCount = @(
  $results | Where-Object Status -EQ 'WhatIf'
).Count

Write-Host ''
Write-Host 'Entpacken abgeschlossen:'
Write-Host "  Erfolgreich: $extractedCount"
Write-Host "  WhatIf/abgelehnt: $whatIfCount"

$results
