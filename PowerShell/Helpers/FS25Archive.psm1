#requires -Version 5.1

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

Import-Module (Join-Path $PSScriptRoot 'FS25Paths.psm1') -ErrorAction Stop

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
    throw "Die Datei '$normalizedFilePath' liegt nicht innerhalb des Basisordners '$normalizedBasePath'."
  }

  $relativePath = $normalizedFilePath.Substring($normalizedBasePath.Length)
  return $relativePath.Replace('\', '/')
}

function Invoke-FS25WindowsPackage {
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)]
    [string] $ScriptPath,

    [Parameter(Mandatory)]
    [System.Collections.IDictionary] $Parameters
  )

  $windowsPowerShell = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
  if (-not (Test-Path -LiteralPath $windowsPowerShell -PathType Leaf)) {
    throw 'Zum Paketieren wird Windows PowerShell 5.1 benötigt.'
  }

  # Pass paths as literal arguments. Windows PowerShell -File cannot bind explicit switch values.
  $arguments = @()
  foreach ($name in 'ModFolderPath', 'OutputFolderPath', 'ToolkitPath', 'OutputPath') {
    if ($Parameters.ContainsKey($name)) {
      $arguments += @("-$name", $Parameters[$name])
    }
  }
  foreach ($name in 'Force', 'CreateChecksum', 'RequireTerrainCacheReference', 'UpdateTerrainCacheReference') {
    if ($Parameters[$name]) { $arguments += "-$name" }
  }

  & $windowsPowerShell -NoLogo -NoProfile -NonInteractive -File $ScriptPath @arguments |
    ForEach-Object { Write-Host $_ }
  if ($LASTEXITCODE -ne 0) {
    throw "Paketierung mit Windows PowerShell 5.1 fehlgeschlagen (Exitcode $LASTEXITCODE)."
  }
}

function Write-FS25ZipArchive {
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)]
    [string] $Path,

    [Parameter(Mandatory)]
    [object[]] $Entries
  )

  $fileStream = $null
  $archive = $null

  try {
    $fileStream = [System.IO.File]::Open(
      $Path,
      [System.IO.FileMode]::CreateNew,
      [System.IO.FileAccess]::ReadWrite,
      [System.IO.FileShare]::None
    )

    $archive = [System.IO.Compression.ZipArchive]::new(
      $fileStream,
      [System.IO.Compression.ZipArchiveMode]::Create,
      $false
    )

    # ZIP stores wall-clock time. Never copy filesystem timestamps or locale-specific ordering.
    $timestamp = [DateTimeOffset]::new(2000, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
    $sources = [System.Collections.Generic.SortedDictionary[string,string]]::new([StringComparer]::Ordinal)
    foreach ($entry in $Entries) {
      $sources.Add($entry.Key, $entry.Value.FullName)
    }
    foreach ($source in $sources.GetEnumerator()) {
      $item = $archive.CreateEntry($source.Key, [System.IO.Compression.CompressionLevel]::Optimal)
      $item.LastWriteTime = $timestamp
      $inputStream = [System.IO.File]::OpenRead($source.Value)
      try {
        $outputStream = $item.Open()
        try { $inputStream.CopyTo($outputStream) }
        finally { $outputStream.Dispose() }
      }
      finally { $inputStream.Dispose() }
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
}

function Get-FS25GiantsHash {
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)]
    [string] $ArchivePath,

    [Parameter()]
    [string] $ArchiveName = [System.IO.Path]::GetFileName($ArchivePath)
  )

  # GIANTS appends the final basename to the ZIP bytes, even when we build in a temporary file.
  $baseName = [System.IO.Path]::GetFileNameWithoutExtension($ArchiveName)
  $suffix = [System.Text.Encoding]::UTF8.GetBytes($baseName)
  $file = Get-Item -LiteralPath $ArchivePath -ErrorAction Stop
  $md5 = [System.Security.Cryptography.MD5]::Create()
  try {
    $stream = $file.OpenRead()
    try {
      $buffer = New-Object byte[] 65536
      while (($count = $stream.Read($buffer, 0, $buffer.Length)) -gt 0) {
        $null = $md5.TransformBlock($buffer, 0, $count, $buffer, 0)
      }
      $null = $md5.TransformFinalBlock($suffix, 0, $suffix.Length)
      return [System.BitConverter]::ToString($md5.Hash).Replace('-', '').ToLowerInvariant()
    }
    finally {
      $stream.Dispose()
    }
  }
  finally {
    $md5.Dispose()
  }
}

function Write-FS25ArchiveChecksum {
  [CmdletBinding()]
  param(
    [Parameter(Mandatory)]
    [string] $ArchivePath,

    [Parameter(Mandatory)]
    [string] $ArchiveName,

    [Parameter(Mandatory)]
    [string] $ChecksumPath
  )

  $hash = Get-FileHash -LiteralPath $ArchivePath -Algorithm SHA256
  $checksumContent = '{0} *{1}' -f $hash.Hash.ToLowerInvariant(), $ArchiveName
  Set-Content -LiteralPath $ChecksumPath -Value $checksumContent -Encoding ascii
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

Export-ModuleMember -Function @(
  'Resolve-ExistingFolder',
  'Get-NormalizedArchivePath',
  'Get-ArchiveEntryLookup',
  'Read-ArchiveXml',
  'Expand-ZipArchiveSafely',
  'Resolve-FullPath',
  'Get-RelativeArchivePath',
  'Install-FileAtomically',
  'Invoke-FS25WindowsPackage',
  'Write-FS25ZipArchive',
  'Get-FS25GiantsHash',
  'Write-FS25ArchiveChecksum'
)
