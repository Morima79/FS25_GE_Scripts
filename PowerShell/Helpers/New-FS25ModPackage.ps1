#requires -Version 5.1

[CmdletBinding()]
param(
  [Parameter()]
  [ValidateNotNullOrEmpty()]
  [string] $ModFolderPath,

  [Parameter()]
  [ValidateNotNullOrEmpty()]
  [string] $OutputFolderPath,

  [Parameter()]
  [switch] $Force,

  [Parameter()]
  [switch] $CreateChecksum
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$temporaryZipPath = $null
$temporaryChecksumPath = $null

try {
  Import-Module (Join-Path $PSScriptRoot 'FS25Archive.psm1') -Scope Local -DisableNameChecking
  if ($PSVersionTable.PSEdition -ne 'Desktop') {
    Invoke-FS25WindowsPackage -ScriptPath $PSCommandPath -Parameters $PSBoundParameters
    return
  }

  $scriptDirectory = Split-Path -Parent $PSCommandPath
  $powerShellDirectory = Split-Path -Parent $scriptDirectory
  $defaultProjectPath = Split-Path -Parent $powerShellDirectory

  if ([string]::IsNullOrWhiteSpace($ModFolderPath)) {
    $ModFolderPath = Join-Path -Path $defaultProjectPath -ChildPath 'mod'
  }

  $resolvedModPath = Resolve-FullPath `
    -Path $ModFolderPath `
    -BasePath $powerShellDirectory

  if (-not (Test-Path -LiteralPath $resolvedModPath -PathType Container)) {
    throw "Der Mod-Ordner wurde nicht gefunden: '$resolvedModPath'"
  }

  $modDirectory = Get-Item -LiteralPath $resolvedModPath
  $projectDirectory = $modDirectory.Parent

  if ($modDirectory.Name -ne 'mod') {
    Write-Warning "Der übergebene Ordner heißt nicht 'mod'. Als Projektname wird der Name des übergeordneten Ordners verwendet."
  }

  $modDescPath = Join-Path -Path $resolvedModPath -ChildPath 'modDesc.xml'
  if (-not (Test-Path -LiteralPath $modDescPath -PathType Leaf)) {
    throw "Im Mod-Ordner fehlt die Datei 'modDesc.xml': '$modDescPath'"
  }

  if ([string]::IsNullOrWhiteSpace($OutputFolderPath)) {
    $OutputFolderPath = Join-Path -Path $projectDirectory.FullName -ChildPath 'build\package'
  }

  $resolvedOutputPath = Resolve-FullPath `
    -Path $OutputFolderPath `
    -BasePath $powerShellDirectory
  [System.IO.Directory]::CreateDirectory($resolvedOutputPath) | Out-Null

  $packageName = $projectDirectory.Name
  $zipPath = Join-Path -Path $resolvedOutputPath -ChildPath "$packageName.zip"
  $checksumPath = "$zipPath.sha256"

  if (Test-Path -LiteralPath $zipPath -PathType Leaf) {
    if (-not $Force) {
      throw "Die ZIP-Datei existiert bereits: '$zipPath'. Verwende -Force zum Überschreiben."
    }
  }

  if ((Test-Path -LiteralPath $checksumPath -PathType Leaf) -and -not $Force) {
    throw "Die Prüfsummendatei existiert bereits: '$checksumPath'. Verwende -Force zum Überschreiben."
  }

  if (Test-Path -LiteralPath $zipPath -PathType Container) {
    throw "Der ZIP-Ausgabepfad verweist auf einen Ordner: '$zipPath'"
  }

  if (Test-Path -LiteralPath $checksumPath -PathType Container) {
    throw "Der Prüfsummenpfad verweist auf einen Ordner: '$checksumPath'"
  }

  $temporaryZipPath = Join-Path $resolvedOutputPath (
    '.{0}.{1}.tmp' -f [System.IO.Path]::GetFileName($zipPath), [guid]::NewGuid().ToString('N')
  )

  # FS25 rebuilds these two caches quickly. Keep the occluder cache for the first load.
  $files = @(Get-ChildItem -LiteralPath $resolvedModPath -File -Recurse | Where-Object {
    $_.Name -notlike '*.i3d.terrain.lod.type.cache' -and
    $_.Name -notlike '*.i3d.terrain.nmap.cache'
  })

  if ($files.Count -eq 0) {
    throw "Der Mod-Ordner enthält keine Dateien: '$resolvedModPath'"
  }

  $entries = @(foreach ($file in $files) {
    [pscustomobject] @{
      Key   = Get-RelativeArchivePath -BasePath $resolvedModPath -FilePath $file.FullName
      Value = $file
    }
  })
  Write-FS25ZipArchive -Path $temporaryZipPath -Entries $entries

  $archiveName = [System.IO.Path]::GetFileName($zipPath)
  $giantsHash = Get-FS25GiantsHash -ArchivePath $temporaryZipPath -ArchiveName $archiveName

  if ($CreateChecksum) {
    $temporaryChecksumPath = Join-Path $resolvedOutputPath (
      '.{0}.{1}.tmp' -f [System.IO.Path]::GetFileName($checksumPath), [guid]::NewGuid().ToString('N')
    )
    Write-FS25ArchiveChecksum `
      -ArchivePath $temporaryZipPath `
      -ArchiveName $archiveName `
      -ChecksumPath $temporaryChecksumPath
  }

  Install-FileAtomically -SourcePath $temporaryZipPath -DestinationPath $zipPath
  $temporaryZipPath = $null

  if ($CreateChecksum) {
    Install-FileAtomically -SourcePath $temporaryChecksumPath -DestinationPath $checksumPath
    $temporaryChecksumPath = $null
  }
  elseif (Test-Path -LiteralPath $checksumPath -PathType Leaf) {
    Remove-Item -LiteralPath $checksumPath -Force
  }

  $zipFile = Get-Item -LiteralPath $zipPath

  Write-Host ''
  Write-Host 'FS25-Modpaket erfolgreich erstellt.'
  Write-Host "Projekt:   $packageName"
  Write-Host "Quelle:    $resolvedModPath"
  Write-Host "ZIP-Datei: $zipPath"
  Write-Host ('Grösse:   {0:N2} MB' -f ($zipFile.Length / 1MB))
  Write-Host "Dateien:   $($files.Count)"
  Write-Host "GIANTS-Hash (ModHub): $giantsHash"

  if ($CreateChecksum) {
    Write-Host "SHA-256:   $checksumPath"
  }

  exit 0
}
catch {
  if ($temporaryZipPath -and (Test-Path -LiteralPath $temporaryZipPath -PathType Leaf)) {
    Remove-Item -LiteralPath $temporaryZipPath -Force -ErrorAction SilentlyContinue
  }

  if ($temporaryChecksumPath -and (Test-Path -LiteralPath $temporaryChecksumPath -PathType Leaf)) {
    Remove-Item -LiteralPath $temporaryChecksumPath -Force -ErrorAction SilentlyContinue
  }

  Write-Error $_
  exit 1
}
