#requires -Version 5.1
[CmdletBinding()]
param([Parameter(Mandatory)] [string] $TestRoot)

$ErrorActionPreference = 'Stop'
$helper = Join-Path $PSScriptRoot '../Helpers/New-FS25ModPackage.ps1'
$engine = if ($PSVersionTable.PSEdition -eq 'Desktop') { 'powershell.exe' } else { 'pwsh.exe' }
$root = Join-Path (Resolve-Path -LiteralPath $TestRoot).Path ('Terrain-' + [guid]::NewGuid().ToString('N'))
$project = Join-Path $root 'FS25_Example'
$mod = Join-Path $project 'mod'
$zip = Join-Path $root 'FS25_Example.zip'
$ref = Join-Path $project 'tools/TerrainCache.json'
$scene = Join-Path $mod 'map/test.i3d'
$cache = "$scene.terrain.occluders.cache"
$dem = Join-Path $mod 'map/height.png'
$null = New-Item -ItemType Directory -Path (Split-Path $scene) -Force

function Invoke-Build([string] $Failure, [switch] $Update, [switch] $Optional) {
  $options = @('-ModFolderPath', $mod, '-OutputFolderPath', $root, '-Force', '-CreateChecksum')
  if ($Update) { $options += '-UpdateTerrainCacheReference' }
  elseif (!$Optional) { $options += '-RequireTerrainCacheReference' }
  $before = @(Get-FileHash -LiteralPath $zip, "$zip.sha256" -ErrorAction SilentlyContinue | ForEach-Object Hash)
  $savedTemp, $savedTmp = $env:TEMP, $env:TMP
  $env:TEMP = $env:TMP = $root
  $ErrorActionPreference = 'Continue'
  try { $output = & $engine -NoProfile -ExecutionPolicy Bypass -File $helper @options 2>&1 }
  finally { $env:TEMP, $env:TMP = $savedTemp, $savedTmp }
  $ErrorActionPreference = 'Stop'
  if ($Failure) {
    if ($LASTEXITCODE -eq 0 -or ($output -join ' ') -notmatch $Failure) { throw "Expected $Failure, got $output" }
  }
  elseif ($LASTEXITCODE -ne 0) { throw "Build failed: $output" }
  if ($Failure -or $Update) {
    $after = @(Get-FileHash -LiteralPath $zip, "$zip.sha256" -ErrorAction SilentlyContinue | ForEach-Object Hash)
    if (($before -join ',') -ne ($after -join ',')) { throw 'Unexpected package or checksum change.' }
  }
}

[IO.File]::WriteAllText("$mod/modDesc.xml", '<modDesc><maps><map configFilename="map/config.xml"/></maps></modDesc>')
[IO.File]::WriteAllText("$mod/map/config.xml", '<map><filename>map/test.i3d</filename></map>')
$xml = @"
<i3D><Asset><Export version="10.0.14"/></Asset><Files><File fileId="7" filename="height.png"/></Files>
<Scene><TerrainTransformGroup heightMapId="7" heightScale="255" occLevel="2">
<OccluderLods><OccluderLod occFaceCount="100"/></OccluderLods></TerrainTransformGroup></Scene></i3D>
"@
[IO.File]::WriteAllText($scene, $xml)
[IO.File]::WriteAllText($cache, 'test data')
# Gray16 fixtures: same samples with different compression, then a one-unit change.
$first = 'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACEAAAAAAHTY67AAAAEklEQVR42mNgYGRgYmBkYWAFAAAzAA43KtWiAAAAAElFTkSuQmCC'
$second = 'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACEAAAAAAHTY67AAAAFUlEQVR4AQEKAPX/AAABAAIAAQQABQAzAA7Td911AAAAAElFTkSuQmCC'
$changed = 'iVBORw0KGgoAAAANSUhEUgAAAAIAAAACEAAAAAAHTY67AAAAEElEQVR42mNgYAJCRhYGVgAAOwAPA7GWQgAAAABJRU5ErkJggg=='
[IO.File]::WriteAllBytes($dem, [Convert]::FromBase64String($first))
Invoke-Build -Optional
if (!(Test-Path $zip) -or !(Test-Path "$zip.sha256")) { throw 'Missing package or checksum.' }
Invoke-Build 'Missing terrain reference'
Invoke-Build -Update
Invoke-Build
$original = [IO.File]::ReadAllText($ref)
[IO.File]::WriteAllBytes($dem, [Convert]::FromBase64String($second))
[IO.File]::WriteAllText($scene, $xml.Replace('occLevel="2"', 'nodeId="12" occLevel="2"').Replace('</Scene>', '<Shape name="Other"/></Scene>'))
Invoke-Build
[IO.File]::WriteAllBytes($dem, [Convert]::FromBase64String($changed))
Invoke-Build 'heightMapSHA256' -Optional
[IO.File]::WriteAllBytes($dem, [Convert]::FromBase64String($first))
[IO.File]::WriteAllText($scene, $xml.Replace('100', '101'))
Invoke-Build 'terrainSettingsSHA256'
[IO.File]::WriteAllText($scene, $xml.Replace('255', '250'))
Invoke-Build 'terrainSettingsSHA256'
[IO.File]::WriteAllText($scene, $xml.Replace('height.png', '../height.png'))
Invoke-Build 'Invalid terrain path'
[IO.File]::WriteAllText($scene, $xml)
[IO.File]::WriteAllText($cache, 'different')
Invoke-Build 'occluderSHA256'
if ([IO.File]::ReadAllText($ref) -cne $original) { throw 'Reference changed during build.' }
Invoke-Build -Update
Invoke-Build
[IO.File]::WriteAllText($ref, ($original -replace '"schemaVersion":\s*1', '"schemaVersion": 9'))
Invoke-Build 'schemaVersion'
Invoke-Build -Update
[IO.File]::Move($cache, "$cache.missing")
Invoke-Build 'Missing, misnamed or linked'
Write-Host "Terrain package tests passed. Fixtures: $root"
