#requires -Version 5.1

<#
.SYNOPSIS
Konvertiert mehrere PNG-Dateien mit einer gemeinsamen GIANTS-GIM-Vorlage
in DDS-Dateien.

.DESCRIPTION
Für jede PNG-Datei wird ein temporäres Arbeitsverzeichnis erstellt.
Die angegebene GIM-Vorlage wird dort unter demselben Basisnamen wie die
PNG-Datei abgelegt.

Beispiel:
    mapIcon_buyingStation.png
    mapIcon_buyingStation.gim

Anschließend wird das GIANTS Texture Tool mit der temporären GIM-Datei
aufgerufen. Die erzeugte DDS-Datei wird in den Ausgabeordner verschoben.

Relative Unterordner des Quellordners bleiben erhalten.

Das Skript ist mit Windows PowerShell 5.1 kompatibel und verwendet daher
nicht System.IO.Path.GetRelativePath().
#>

[CmdletBinding()]
param
(
  [Parameter(Mandatory = $true)]
  [ValidateNotNullOrEmpty()]
  [string] $SourceFolderPath,

  [Parameter(Mandatory = $true)]
  [ValidateNotNullOrEmpty()]
  [string] $GimFilePath,

  [Parameter(Mandatory = $true)]
  [ValidateNotNullOrEmpty()]
  [string] $OutputFolderPath,

  [Parameter(Mandatory = $true)]
  [ValidateNotNullOrEmpty()]
  [string] $TextureToolPath,

  [Parameter()]
  [switch] $Recurse,

  [Parameter()]
  [switch] $Force
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-RelativeFilePath {
  [CmdletBinding()]
  param
  (
    [Parameter(Mandatory = $true)]
    [string] $BaseFolderPath,

    [Parameter(Mandatory = $true)]
    [string] $FilePath
  )

  $baseFullPath = [System.IO.Path]::GetFullPath($BaseFolderPath)
  $fileFullPath = [System.IO.Path]::GetFullPath($FilePath)

  $directorySeparator = [System.IO.Path]::DirectorySeparatorChar

  if (-not $baseFullPath.EndsWith([string] $directorySeparator)) {
    $baseFullPath += $directorySeparator
  }

  $baseUri = [System.Uri]::new($baseFullPath)
  $fileUri = [System.Uri]::new($fileFullPath)

  $relativeUri = $baseUri.MakeRelativeUri($fileUri)

  return [System.Uri]::UnescapeDataString(
    $relativeUri.ToString()
  ).Replace('/', $directorySeparator)
}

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

$sourceFolderFullPath = Resolve-ExistingFolder `
  -Path $SourceFolderPath `
  -Description 'Quellordner'

$gimFileFullPath = Resolve-ExistingFile `
  -Path $GimFilePath `
  -Description 'GIM-Datei'

$textureToolFullPath = Resolve-ExistingFile `
  -Path $TextureToolPath `
  -Description 'GIANTS Texture Tool'

if (-not (Test-Path -LiteralPath $OutputFolderPath -PathType Container)) {
  $null = New-Item `
    -Path $OutputFolderPath `
    -ItemType Directory `
    -Force
}

$outputFolderFullPath = (Resolve-Path -LiteralPath $OutputFolderPath).Path

$searchParameters = @{
  LiteralPath = $sourceFolderFullPath
  Filter      = '*.png'
  File        = $true
}

if ($Recurse) {
  $searchParameters.Recurse = $true
}

$sourceFiles = @(
  Get-ChildItem @searchParameters |
  Sort-Object -Property FullName
)

if ($sourceFiles.Count -eq 0) {
  Write-Warning "Im Quellordner wurden keine PNG-Dateien gefunden: $sourceFolderFullPath"
  return
}

$temporaryRootPath = Join-Path `
  -Path ([System.IO.Path]::GetTempPath()) `
  -ChildPath ('FS25TextureTool_{0}' -f [System.Guid]::NewGuid().ToString('N'))

$null = New-Item `
  -Path $temporaryRootPath `
  -ItemType Directory

$results = [System.Collections.Generic.List[object]]::new()

try {
  foreach ($sourceFile in $sourceFiles) {
    $relativeSourcePath = Get-RelativeFilePath `
      -BaseFolderPath $sourceFolderFullPath `
      -FilePath $sourceFile.FullName

    $relativeDirectoryPath = Split-Path `
      -Path $relativeSourcePath `
      -Parent

    $baseName = [System.IO.Path]::GetFileNameWithoutExtension(
      $sourceFile.Name
    )

    if ([string]::IsNullOrWhiteSpace($relativeDirectoryPath)) {
      $targetFolderPath = $outputFolderFullPath
    }
    else {
      $targetFolderPath = Join-Path `
        -Path $outputFolderFullPath `
        -ChildPath $relativeDirectoryPath
    }

    $targetDdsPath = Join-Path `
      -Path $targetFolderPath `
      -ChildPath ($baseName + '.dds')

    if ((Test-Path -LiteralPath $targetDdsPath -PathType Leaf) -and
      -not $Force) {
      Write-Warning "Zieldatei existiert bereits und wird übersprungen: $targetDdsPath"

      $results.Add(
        [pscustomobject] @{
          Source = $sourceFile.FullName
          Target = $targetDdsPath
          Status = 'Skipped'
        }
      )

      continue
    }

    $workingFolderPath = Join-Path `
      -Path $temporaryRootPath `
      -ChildPath ([System.Guid]::NewGuid().ToString('N'))

    $null = New-Item `
      -Path $workingFolderPath `
      -ItemType Directory

    $workingPngPath = Join-Path `
      -Path $workingFolderPath `
      -ChildPath $sourceFile.Name

    $workingGimPath = Join-Path `
      -Path $workingFolderPath `
      -ChildPath ($baseName + '.gim')

    $workingDdsPath = Join-Path `
      -Path $workingFolderPath `
      -ChildPath ($baseName + '.dds')

    try {
      Copy-Item `
        -LiteralPath $sourceFile.FullName `
        -Destination $workingPngPath

      Copy-Item `
        -LiteralPath $gimFileFullPath `
        -Destination $workingGimPath

      Write-Host "Konvertiere: $relativeSourcePath"

      & $textureToolFullPath `
        -silent `
        -abortOnError `
        -inputs $workingGimPath

      $exitCode = $LASTEXITCODE

      if ($exitCode -ne 0) {
        throw "Texture Tool wurde mit Exitcode $exitCode beendet."
      }

      if (-not (Test-Path -LiteralPath $workingDdsPath -PathType Leaf)) {
        throw "Das Texture Tool hat keine DDS-Datei erzeugt: $workingDdsPath"
      }

      if (-not (Test-Path -LiteralPath $targetFolderPath -PathType Container)) {
        $null = New-Item `
          -Path $targetFolderPath `
          -ItemType Directory `
          -Force
      }

      Move-Item `
        -LiteralPath $workingDdsPath `
        -Destination $targetDdsPath `
        -Force

      $results.Add(
        [pscustomobject] @{
          Source = $sourceFile.FullName
          Target = $targetDdsPath
          Status = 'Converted'
        }
      )
    }
    catch {
      Write-Error "Fehler beim Konvertieren von '$($sourceFile.FullName)': $($_.Exception.Message)"

      $results.Add(
        [pscustomobject] @{
          Source = $sourceFile.FullName
          Target = $targetDdsPath
          Status = 'Failed'
        }
      )
    }
    finally {
      if (Test-Path -LiteralPath $workingFolderPath) {
        Remove-Item `
          -LiteralPath $workingFolderPath `
          -Recurse `
          -Force
      }
    }
  }
}
finally {
  if (Test-Path -LiteralPath $temporaryRootPath) {
    Remove-Item `
      -LiteralPath $temporaryRootPath `
      -Recurse `
      -Force
  }
}

$convertedCount = @(
  $results | Where-Object Status -EQ 'Converted'
).Count

$skippedCount = @(
  $results | Where-Object Status -EQ 'Skipped'
).Count

$failedCount = @(
  $results | Where-Object Status -EQ 'Failed'
).Count

Write-Host ''
Write-Host 'Konvertierung abgeschlossen:'
Write-Host "  Erfolgreich: $convertedCount"
Write-Host "  Übersprungen: $skippedCount"
Write-Host "  Fehlgeschlagen: $failedCount"

$results
