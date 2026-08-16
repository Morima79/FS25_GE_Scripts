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

function Resolve-FullPath {
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)]
    [string] $Path,

    [Parameter()]
    [string] $BasePath = (Get-Location).Path
  )

  if ([System.IO.Path]::IsPathRooted($Path)) {
    return [System.IO.Path]::GetFullPath($Path)
  }

  return [System.IO.Path]::GetFullPath(
    [System.IO.Path]::Combine($BasePath, $Path)
  )
}

function Get-RelativeArchivePath {
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)]
    [string] $BasePath,

    [Parameter(Mandatory)]
    [string] $FilePath
  )

  $normalizedBasePath = [System.IO.Path]::GetFullPath($BasePath)
  $normalizedFilePath = [System.IO.Path]::GetFullPath($FilePath)

  if (-not $normalizedBasePath.EndsWith(
      [System.IO.Path]::DirectorySeparatorChar.ToString(),
      [System.StringComparison]::Ordinal
    )) {
    $normalizedBasePath += [System.IO.Path]::DirectorySeparatorChar
  }

  if (-not $normalizedFilePath.StartsWith(
      $normalizedBasePath,
      [System.StringComparison]::OrdinalIgnoreCase
    )) {
    throw "Die Datei '$normalizedFilePath' liegt nicht innerhalb des Basisordners '$normalizedBasePath'."
  }

  $relativePath = $normalizedFilePath.Substring($normalizedBasePath.Length)
  return $relativePath.Replace('\', '/')
}

function Install-FileAtomically {
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)]
    [string] $SourcePath,

    [Parameter(Mandatory)]
    [string] $DestinationPath
  )

  if (Test-Path -LiteralPath $DestinationPath -PathType Container) {
    throw "Der Ausgabepfad verweist auf einen Ordner: '$DestinationPath'"
  }

  if (Test-Path -LiteralPath $DestinationPath -PathType Leaf) {
    $replacementBackupPath = Join-Path `
      -Path ([System.IO.Path]::GetDirectoryName($DestinationPath)) `
      -ChildPath ('.{0}.{1}.bak' -f [System.IO.Path]::GetFileName($DestinationPath), [guid]::NewGuid().ToString('N'))
    try {
      [System.IO.File]::Replace($SourcePath, $DestinationPath, $replacementBackupPath, $true)
    }
    finally {
      if (Test-Path -LiteralPath $replacementBackupPath -PathType Leaf) {
        Remove-Item -LiteralPath $replacementBackupPath -Force
      }
    }
  }
  else {
    Move-Item -LiteralPath $SourcePath -Destination $DestinationPath
  }
}

$temporaryZipPath = $null
$temporaryChecksumPath = $null

try {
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

  Add-Type -AssemblyName System.IO.Compression
  Add-Type -AssemblyName System.IO.Compression.FileSystem

  $files = @(Get-ChildItem -LiteralPath $resolvedModPath -File -Recurse |
    Sort-Object -Property FullName)

  if ($files.Count -eq 0) {
    throw "Der Mod-Ordner enthält keine Dateien: '$resolvedModPath'"
  }

  $fileStream = $null
  $archive = $null

  try {
    $fileStream = [System.IO.File]::Open(
      $temporaryZipPath,
      [System.IO.FileMode]::CreateNew,
      [System.IO.FileAccess]::ReadWrite,
      [System.IO.FileShare]::None
    )

    $archive = [System.IO.Compression.ZipArchive]::new(
      $fileStream,
      [System.IO.Compression.ZipArchiveMode]::Create,
      $false
    )

    foreach ($file in $files) {
      $entryName = Get-RelativeArchivePath `
        -BasePath $resolvedModPath `
        -FilePath $file.FullName

      [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
        $archive,
        $file.FullName,
        $entryName,
        [System.IO.Compression.CompressionLevel]::Optimal
      ) | Out-Null
    }
  }
  finally {
    if ($null -ne $archive) {
      $archive.Dispose()
    }

    if ($null -ne $fileStream) {
      $fileStream.Dispose()
    }
  }

  if ($CreateChecksum) {
    $hash = Get-FileHash -LiteralPath $temporaryZipPath -Algorithm SHA256
    $checksumContent = '{0} *{1}' -f $hash.Hash.ToLowerInvariant(), [System.IO.Path]::GetFileName($zipPath)
    $temporaryChecksumPath = Join-Path $resolvedOutputPath (
      '.{0}.{1}.tmp' -f [System.IO.Path]::GetFileName($checksumPath), [guid]::NewGuid().ToString('N')
    )
    Set-Content -LiteralPath $temporaryChecksumPath -Value $checksumContent -Encoding ascii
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
