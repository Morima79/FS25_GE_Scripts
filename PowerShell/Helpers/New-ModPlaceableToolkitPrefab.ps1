#requires -Version 5.1

<#
.SYNOPSIS
Erstellt ein veröffentlichungsfähiges ZIP-Paket des ModPlaceableToolkits.

.DESCRIPTION
Packt nur die für das GIANTS-Prefab benötigten Dateien. prefabDesc.xml,
Hauptskript, Prefab-Icon und MIT-Lizenz liegen direkt in der ZIP-Wurzel; die Lua-Module
behalten den relativen Unterordner MPTModules.

Entwicklungsdateien wie imgSources, README, Changelog, Tests und Szenarien
werden nicht in das Paket übernommen. Vor dem Packen werden die XML-Verweise,
die im Hauptskript geladenen Module und die vollständige Paketdateiliste
validiert. Das fertige ZIP wird anschliessend nochmals geöffnet und geprüft.

.EXAMPLE
.\PowerShell\Helpers\New-ModPlaceableToolkitPrefab.ps1

.EXAMPLE
.\PowerShell\Helpers\New-ModPlaceableToolkitPrefab.ps1 `
  -OutputPath 'D:\Releases\FS25_GEScript_ModPlaceableToolkit_prefab.zip' `
  -Force `
  -CreateChecksum
#>

[CmdletBinding()]
param(
  [Parameter()]
  [string] $ToolkitPath,

  [Parameter()]
  [string] $OutputPath,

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

    [Parameter(Mandatory)]
    [string] $BasePath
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
    throw "Die Datei '$normalizedFilePath' liegt nicht im Toolkit-Ordner '$normalizedBasePath'."
  }

  return $normalizedFilePath.Substring($normalizedBasePath.Length).Replace('\', '/')
}

function Add-ReleaseFile {
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)]
    [System.Collections.Generic.Dictionary[string, System.IO.FileInfo]] $Files,

    [Parameter(Mandatory)]
    [string] $ToolkitRoot,

    [Parameter(Mandatory)]
    [string] $RelativePath
  )

  $normalizedRelativePath = $RelativePath.Replace('/', '\').TrimStart('\')
  $fullPath = [System.IO.Path]::GetFullPath(
    [System.IO.Path]::Combine($ToolkitRoot, $normalizedRelativePath)
  )
  $archivePath = Get-RelativeArchivePath -BasePath $ToolkitRoot -FilePath $fullPath

  if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) {
    throw "Erforderliche Prefab-Datei fehlt: '$archivePath'"
  }

  if ($Files.ContainsKey($archivePath)) {
    return
  }

  $Files.Add($archivePath, (Get-Item -LiteralPath $fullPath))
}

function Get-StreamSha256 {
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)]
    [System.IO.Stream] $Stream
  )

  $sha256 = [System.Security.Cryptography.SHA256]::Create()
  try {
    return [System.BitConverter]::ToString($sha256.ComputeHash($Stream)).Replace('-', '')
  }
  finally {
    $sha256.Dispose()
  }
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

  if ([string]::IsNullOrWhiteSpace($ToolkitPath)) {
    $ToolkitPath = Join-Path $powerShellDirectory '..\Lua\ModPlaceableToolkit'
  }

  $resolvedToolkitPath = Resolve-FullPath `
    -Path $ToolkitPath `
    -BasePath $powerShellDirectory

  if (-not (Test-Path -LiteralPath $resolvedToolkitPath -PathType Container)) {
    throw "Der Toolkit-Ordner wurde nicht gefunden: '$resolvedToolkitPath'"
  }

  $prefabDescPath = Join-Path $resolvedToolkitPath 'prefabDesc.xml'
  if (-not (Test-Path -LiteralPath $prefabDescPath -PathType Leaf)) {
    throw "Die prefabDesc.xml wurde nicht gefunden: '$prefabDescPath'"
  }

  try {
    [xml] $prefabDesc = Get-Content -Raw -LiteralPath $prefabDescPath
  }
  catch {
    throw "Die prefabDesc.xml ist ungültig: $($_.Exception.Message)"
  }

  if ($prefabDesc.prefabDesc.descVersion -ne '1') {
    throw "Unerwartete prefabDesc-Version: '$($prefabDesc.prefabDesc.descVersion)'"
  }

  $version = [string] $prefabDesc.prefabDesc.version
  if ($version -notmatch '^\d+(\.\d+){2,3}$') {
    throw "Ungültige Prefab-Version: '$version'"
  }

  if ([string]::IsNullOrWhiteSpace($OutputPath)) {
    $packageFilename = 'FS25_GEScript_ModPlaceableToolkit_prefab.zip'
    $OutputPath = Join-Path $powerShellDirectory "..\build\prefab\$packageFilename"
  }

  $resolvedOutputPath = Resolve-FullPath `
    -Path $OutputPath `
    -BasePath $powerShellDirectory
  if ([System.IO.Path]::GetExtension($resolvedOutputPath) -ne '.zip') {
    throw "Der Ausgabepfad muss auf '.zip' enden: '$resolvedOutputPath'"
  }

  $prefabEntries = @($prefabDesc.prefabDesc.prefabs.prefab)
  if ($prefabEntries.Count -eq 0) {
    throw 'Die prefabDesc.xml enthält keine prefab-Einträge.'
  }

  $iconFilename = [string] $prefabDesc.prefabDesc.iconFilename
  if ([string]::IsNullOrWhiteSpace($iconFilename)) {
    throw 'In der prefabDesc.xml fehlt iconFilename.'
  }

  $releaseFiles = [System.Collections.Generic.Dictionary[string, System.IO.FileInfo]]::new(
    [System.StringComparer]::OrdinalIgnoreCase
  )

  Add-ReleaseFile -Files $releaseFiles -ToolkitRoot $resolvedToolkitPath -RelativePath 'prefabDesc.xml'
  Add-ReleaseFile -Files $releaseFiles -ToolkitRoot $resolvedToolkitPath -RelativePath $iconFilename
  Add-ReleaseFile -Files $releaseFiles -ToolkitRoot (Split-Path -Parent $powerShellDirectory) -RelativePath 'LICENSE'

  foreach ($prefabEntry in $prefabEntries) {
    $xmlFilename = [string] $prefabEntry.xmlFilename
    if ([string]::IsNullOrWhiteSpace($xmlFilename)) {
      throw 'Ein prefab-Eintrag besitzt kein xmlFilename.'
    }

    Add-ReleaseFile -Files $releaseFiles -ToolkitRoot $resolvedToolkitPath -RelativePath $xmlFilename
  }

  $mainScriptEntry = @($prefabEntries | Where-Object { $_.xmlFilename -like '*.lua' } | Select-Object -First 1)
  if ($mainScriptEntry.Count -ne 1) {
    throw 'In der prefabDesc.xml wurde kein Lua-Hauptskript gefunden.'
  }

  $mainScriptPath = Join-Path $resolvedToolkitPath ([string] $mainScriptEntry[0].xmlFilename)
  $mainScriptContent = Get-Content -Raw -LiteralPath $mainScriptPath
  $moduleMatches = [regex]::Matches(
    $mainScriptContent,
    'sourceToolkitFile\(\s*["''](?<path>MPTModules/[^"'']+\.lua)["'']\s*\)'
  )

  if ($moduleMatches.Count -eq 0) {
    throw 'Im Hauptskript wurden keine MPTModules-Referenzen gefunden.'
  }

  foreach ($moduleMatch in $moduleMatches) {
    Add-ReleaseFile `
      -Files $releaseFiles `
      -ToolkitRoot $resolvedToolkitPath `
      -RelativePath $moduleMatch.Groups['path'].Value
  }

  $moduleDirectory = Join-Path $resolvedToolkitPath 'MPTModules'
  $allModuleFiles = @(Get-ChildItem -LiteralPath $moduleDirectory -File -Filter '*.lua')
  $unreferencedModuleFiles = @($allModuleFiles | Where-Object {
      $archivePath = Get-RelativeArchivePath -BasePath $resolvedToolkitPath -FilePath $_.FullName
      -not $releaseFiles.ContainsKey($archivePath)
    })

  if ($unreferencedModuleFiles.Count -gt 0) {
    $names = ($unreferencedModuleFiles.Name | Sort-Object) -join ', '
    throw "Nicht vom Hauptskript geladene MPTModules gefunden: $names"
  }

  $orderedFiles = @($releaseFiles.GetEnumerator() | Sort-Object -Property Key)
  $outputDirectory = Split-Path -Parent $resolvedOutputPath
  [System.IO.Directory]::CreateDirectory($outputDirectory) | Out-Null
  $checksumPath = "$resolvedOutputPath.sha256"

  if (Test-Path -LiteralPath $resolvedOutputPath -PathType Leaf) {
    if (-not $Force) {
      throw "Die ZIP-Datei existiert bereits: '$resolvedOutputPath'. Verwende -Force zum Überschreiben."
    }
  }

  if (Test-Path -LiteralPath $checksumPath -PathType Leaf) {
    if (-not $Force) {
      throw "Die Prüfsummendatei existiert bereits: '$checksumPath'. Verwende -Force zum Überschreiben."
    }
  }

  if (Test-Path -LiteralPath $resolvedOutputPath -PathType Container) {
    throw "Der ZIP-Ausgabepfad verweist auf einen Ordner: '$resolvedOutputPath'"
  }

  if (Test-Path -LiteralPath $checksumPath -PathType Container) {
    throw "Der Prüfsummenpfad verweist auf einen Ordner: '$checksumPath'"
  }

  $temporaryZipPath = Join-Path $outputDirectory (
    '.{0}.{1}.tmp' -f [System.IO.Path]::GetFileName($resolvedOutputPath), [guid]::NewGuid().ToString('N')
  )

  Add-Type -AssemblyName System.IO.Compression
  Add-Type -AssemblyName System.IO.Compression.FileSystem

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

    foreach ($releaseFile in $orderedFiles) {
      [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
        $archive,
        $releaseFile.Value.FullName,
        $releaseFile.Key,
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

  $verificationArchive = [System.IO.Compression.ZipFile]::OpenRead($temporaryZipPath)
  try {
    $actualEntries = @($verificationArchive.Entries | ForEach-Object FullName | Sort-Object)
    $expectedEntries = @($orderedFiles | ForEach-Object Key | Sort-Object)

    if (($actualEntries -join "`n") -ne ($expectedEntries -join "`n")) {
      throw 'Die Dateiliste des erzeugten ZIP-Pakets stimmt nicht mit der Release-Allowlist überein.'
    }

    foreach ($entry in $verificationArchive.Entries) {
      $sourceFile = $releaseFiles[$entry.FullName]
      $sourceLength = $sourceFile.Length
      if ($entry.Length -ne $sourceLength) {
        throw "Die Dateigrösse im ZIP ist ungültig: '$($entry.FullName)'"
      }

      $entryStream = $null
      $sourceStream = $null
      try {
        $entryStream = $entry.Open()
        $sourceStream = [System.IO.File]::OpenRead($sourceFile.FullName)
        $entryHash = Get-StreamSha256 -Stream $entryStream
        $sourceHash = Get-StreamSha256 -Stream $sourceStream
      }
      finally {
        if ($null -ne $sourceStream) {
          $sourceStream.Dispose()
        }

        if ($null -ne $entryStream) {
          $entryStream.Dispose()
        }
      }

      if ($entryHash -ne $sourceHash) {
        throw "Der Dateiinhalt im ZIP stimmt nicht mit der Quelle überein: '$($entry.FullName)'"
      }
    }
  }
  finally {
    $verificationArchive.Dispose()
  }

  if ($CreateChecksum) {
    $hash = Get-FileHash -LiteralPath $temporaryZipPath -Algorithm SHA256
    $checksumContent = '{0} *{1}' -f $hash.Hash.ToLowerInvariant(), [System.IO.Path]::GetFileName($resolvedOutputPath)
    $temporaryChecksumPath = Join-Path $outputDirectory (
      '.{0}.{1}.tmp' -f [System.IO.Path]::GetFileName($checksumPath), [guid]::NewGuid().ToString('N')
    )
    Set-Content -LiteralPath $temporaryChecksumPath -Value $checksumContent -Encoding ascii
  }

  Install-FileAtomically -SourcePath $temporaryZipPath -DestinationPath $resolvedOutputPath
  $temporaryZipPath = $null

  if ($CreateChecksum) {
    Install-FileAtomically -SourcePath $temporaryChecksumPath -DestinationPath $checksumPath
    $temporaryChecksumPath = $null
  }
  elseif (Test-Path -LiteralPath $checksumPath -PathType Leaf) {
    Remove-Item -LiteralPath $checksumPath -Force
  }

  $zipFile = Get-Item -LiteralPath $resolvedOutputPath

  Write-Host ''
  Write-Host 'ModPlaceableToolkit-Prefab erfolgreich erstellt.'
  Write-Host "Version:   $version"
  Write-Host "Quelle:    $resolvedToolkitPath"
  Write-Host "ZIP-Datei: $resolvedOutputPath"
  Write-Host ('Grösse:   {0:N2} MB' -f ($zipFile.Length / 1MB))
  Write-Host "Dateien:   $($orderedFiles.Count)"

  if ($CreateChecksum) {
    Write-Host "SHA-256:   $checksumPath"
  }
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
