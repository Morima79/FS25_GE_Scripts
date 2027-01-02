#requires -Version 5.1
# Called in a separate script scope by New-FS25ModPackage.ps1.
param(
  [Parameter(Mandatory)] [string] $ModRoot,
  [Parameter(Mandatory)] [string] $ReferencePath,
  [switch] $Update
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$inputs = @{}

function Get-BytesHash([byte[]] $Bytes) {
  $stream = [IO.MemoryStream]::new($Bytes, $false)
  try { return (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash.ToLowerInvariant() }
  finally { $stream.Dispose() }
}

function Read-MapFile([string] $RelativePath) {
  $path = $ModRoot
  foreach ($part in $RelativePath.Split('/')) {
    if (!$part -or $part -match '[:\\]|[. ]$') { throw "Invalid terrain path: $RelativePath" }
    $path = Join-Path $path $part
    $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
    if (!$item -or $item.Name -cne $part -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
      throw "Missing, misnamed or linked terrain input: $RelativePath. Save the map in GIANTS Editor first."
    }
  }
  $bytes = [IO.File]::ReadAllBytes($path)
  if (!$bytes.Length -or [Text.Encoding]::ASCII.GetString($bytes, 0, [Math]::Min(64, $bytes.Length)).StartsWith('version https://git-lfs')) {
    throw "Empty file or unresolved Git LFS pointer: $RelativePath"
  }
  $inputs[$RelativePath] = Get-BytesHash $bytes
  return ,$bytes
}

function Read-MapXml([string] $Path) {
  $stream = [IO.MemoryStream]::new((Read-MapFile $Path), $false)
  try {
    $settings = [Xml.XmlReaderSettings]::new()
    $settings.DtdProcessing = 'Prohibit'
    $settings.XmlResolver = $null
    $reader = [Xml.XmlReader]::Create($stream, $settings)
    try {
      $xml = [xml]::new()
      $xml.XmlResolver = $null
      $xml.Load($reader)
      return $xml
    }
    finally { $reader.Dispose() }
  }
  finally { $stream.Dispose() }
}

function Get-SingleNode($Xml, [string] $XPath) {
  $nodes = $Xml.SelectNodes($XPath)
  if ($nodes.Count -ne 1) { throw "Expected exactly one node at $XPath." }
  return $nodes[0]
}

function Get-HeightHash([byte[]] $Data) {
  Add-Type -AssemblyName PresentationCore
  $stream = [IO.MemoryStream]::new($Data, $false)
  try {
    $decoder = [Windows.Media.Imaging.PngBitmapDecoder]::new(
      $stream, [Windows.Media.Imaging.BitmapCreateOptions]::PreservePixelFormat,
      [Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
    $frame = $decoder.Frames[0]
    if ($frame.Format -ne [Windows.Media.PixelFormats]::Gray16) {
      throw 'Expected a 16-bit grayscale PNG height map.'
    }
    # Little-endian uint32 width and height, followed by unpadded Gray16 rows.
    $stride = 2 * $frame.PixelWidth
    $pixels = [byte[]]::new(8 + $stride * $frame.PixelHeight)
    [BitConverter]::GetBytes($frame.PixelWidth).CopyTo($pixels, 0)
    [BitConverter]::GetBytes($frame.PixelHeight).CopyTo($pixels, 4)
    $frame.CopyPixels($pixels, $stride, 8)
    return Get-BytesHash $pixels
  }
  finally { $stream.Dispose() }
}

function Get-SettingsHash($Terrain) {
  # Ignore file IDs, unrelated nodes, XML whitespace and attribute order.
  $lines = foreach ($node in @($Terrain) + @($Terrain.SelectNodes('OccluderLods/OccluderLod'))) {
    $node.LocalName
    $names = [string[]]@($node.Attributes | ForEach-Object { $_.Name })
    [Array]::Sort($names, [StringComparer]::Ordinal)
    foreach ($name in $names) {
      if ($node -ne $Terrain -or $name -like 'occ*' -or $name -in @(
        'patchSize', 'heightScale', 'unitsPerPixel', 'translation', 'rotation', 'scale',
        'maxLODDistance', 'lodTextureSize', 'lodBlendStart', 'lodBlendEnd',
        'lodBlendStartDynamic', 'lodBlendEndDynamic', 'detailLodBlendDelta'
      )) {
        "$name=$($node.GetAttribute($name).Trim())"
      }
    }
  }
  return Get-BytesHash ([Text.Encoding]::UTF8.GetBytes(($lines -join [char]10)))
}

$map = Get-SingleNode (Read-MapXml 'modDesc.xml') '/modDesc/maps/map'
$config = Read-MapXml $map.GetAttribute('configFilename')
$scene = (Get-SingleNode $config '/map/filename').InnerText.Trim()
$i3d = Read-MapXml $scene
$terrain = Get-SingleNode $i3d '/i3D/Scene/TerrainTransformGroup'
$id = $terrain.GetAttribute('heightMapId')
if ($id -notmatch '^[0-9]+$') { throw 'Invalid terrain heightMapId.' }
$file = Get-SingleNode $i3d "/i3D/Files/File[@fileId='$id']"
$heightMap = $scene.Substring(0, $scene.LastIndexOf('/') + 1) + $file.GetAttribute('filename')
$cache = "$scene.terrain.occluders.cache"
$null = Read-MapFile $cache
$reference = [ordered]@{
  schemaVersion = 1
  scene = $scene
  heightMap = $heightMap
  heightMapSHA256 = Get-HeightHash (Read-MapFile $heightMap)
  terrainSettingsSHA256 = Get-SettingsHash $terrain
  occluderSHA256 = $inputs[$cache]
  editorVersion = (Get-SingleNode $i3d '/i3D/Asset/Export').GetAttribute('version')
}

if ($Update) {
  $directory = Split-Path -Parent $ReferencePath
  $null = [IO.Directory]::CreateDirectory($directory)
  $temp = Join-Path $directory ([IO.Path]::GetRandomFileName())
  try {
    $json = ($reference | ConvertTo-Json) + [Environment]::NewLine
    [IO.File]::WriteAllText($temp, $json, [Text.UTF8Encoding]::new($false))
    Install-FileAtomically -SourcePath $temp -DestinationPath $ReferencePath
  }
  finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
  }
  Write-Host "Updated $ReferencePath"
  return
}

$expected = [IO.File]::ReadAllText($ReferencePath) | ConvertFrom-Json
if ($expected -isnot [pscustomobject]) { throw 'Invalid TerrainCache.json document.' }
foreach ($key in $reference.Keys) {
  if (!$expected.PSObject.Properties[$key] -or $null -eq $expected.$key -or
      $expected.$key.GetType() -ne $reference[$key].GetType() -or $expected.$key -cne $reference[$key]) {
    throw "TerrainCache.json mismatch: $key. Verify the terrain and cache in GIANTS Editor before updating the reference."
  }
}
Write-Host 'TerrainCache.json verified.'
return $inputs
