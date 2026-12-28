[CmdletBinding()]
param(
  [string]$ToolkitPath,
  [string]$ReferenceRoot
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($ToolkitPath)) {
  $ToolkitPath = Join-Path $PSScriptRoot "..\..\Lua\ModPlaceableToolkit"
}
if ([string]::IsNullOrWhiteSpace($ReferenceRoot)) {
  $ReferenceRoot = Join-Path $PSScriptRoot "..\..\Lua"
}

# These functions are invoked by GE listeners or UI callbacks. Keep this list
# explicit so a dynamic entry point is never mistaken for dead public code.
$dynamicReferenceAllowlist = [ordered]@{
  "ModPlaceableToolkit.updateSelectionFromScenegraph" = "GIANTS Editor draw-listener callback"
  "ModPlaceableToolkit.onClose"                       = "UIWindow close callback"
  "MPTUI.onSourceChanged"                             = "UIList change callback"
  "MPTUI.onPlaceableChanged"                          = "UITree selection callback"
  "MPTDebugRenderer.draw"                             = "GIANTS Editor debug draw-listener callback"
  "MPTFencePreview.draw"                              = "GIANTS Editor fence draw-listener callback"
  "MPTRiceFieldPreview.draw"                          = "GIANTS Editor rice-field draw-listener callback"
}

# These functions are intentionally exported for the GE smoke tests. They are
# not production entry points, so test references must not silently keep other
# public functions alive.
$testReferenceAllowlist = [ordered]@{
  "ModPlaceableToolkit.newHeadless"                  = "Windowless GE smoke-test context"
  "MPTValidation.transformsDiffer"                   = "Transform precision smoke-test helper"
  "MPTFencePreview.readFenceData"                    = "Fence XML smoke-test helper"
  "MPTFencePreview.resolveTerrainHeight"             = "Terrain sampling smoke-test helper"
  "MPTFencePreview.getFenceAnchor"                   = "Fence anchor smoke-test helper"
  "MPTFencePreview.toWrapperLocalPosition"           = "Fence coordinate smoke-test helper"
  "MPTFencePreview.toWorldPosition"                  = "Fence coordinate smoke-test helper"
  "MPTFencePreview.buildControlPoints"               = "Fence control-point smoke-test helper"
  "MPTFencePreview.resolveMovedSeriesJoins"          = "Moved fence-series join smoke-test helper"
  "MPTFencePreview.transformDrawPosition"            = "Fence draw-transform smoke-test helper"
}

$publicReceiverAliases = @{
  "MPTPlaceableMetadata" = @("MPTPlaceableMetadata", "Metadata", "metadata")
  "ModPlaceableToolkit" = @("ModPlaceableToolkit", "toolkitClass", "g_modPlaceableToolkitClass", "self", "owner", "toolkit")
  "MPTUI"               = @("MPTUI", "self", "ui")
}

function Remove-LuaNonCode {
  param([Parameter(Mandatory)][string]$Content)

  $preserveLines = [System.Text.RegularExpressions.MatchEvaluator] {
    param($match)
    return [regex]::Replace($match.Value, '[^\r\n]', ' ')
  }

  # Scan left to right so delimiters inside a comment or string are consumed with that token.
  $nonCodePattern = @'
(?x)
  (?:--)? \[ (?<equals>=*) \[ (?s:.*?) \] \k<equals> \]
| -- [^\r\n]*
| " (?: \\ (?:z\s*|\r\n|[\s\S]) | [^"\\\r\n] )* "
| ' (?: \\ (?:z\s*|\r\n|[\s\S]) | [^'\\\r\n] )* '
'@
  return [regex]::Replace($Content, $nonCodePattern, $preserveLines)
}

$resolvedToolkitPath = (Resolve-Path -LiteralPath $ToolkitPath).Path
$resolvedReferenceRoot = (Resolve-Path -LiteralPath $ReferenceRoot).Path
# Documentation prototypes and their test doubles are neither toolkit exports
# nor callers that can satisfy a production or smoke-test reference.
$docsPrefix = (Join-Path $resolvedToolkitPath 'docs') + [IO.Path]::DirectorySeparatorChar
$outsideToolkitDocs = { -not $_.FullName.StartsWith($docsPrefix, [StringComparison]::OrdinalIgnoreCase) }
$definitionFiles = @(Get-ChildItem -LiteralPath $resolvedToolkitPath -Recurse -File -Filter "*.lua" | Where-Object $outsideToolkitDocs)
$referenceFiles = @(Get-ChildItem -LiteralPath $resolvedReferenceRoot -Recurse -File -Filter "*.lua" | Where-Object $outsideToolkitDocs)

$smokeTestPath = Join-Path $resolvedReferenceRoot "Testing\Test.lua"
if (Test-Path -LiteralPath $smokeTestPath) {
  $smokeTestCode = Remove-LuaNonCode -Content (Get-Content -Raw -LiteralPath $smokeTestPath)
  $largeTestStart = $smokeTestCode.IndexOf("function MPTTest:testFenceControlPointModel")
  $largeTestEnd = -1
  if ($largeTestStart -ge 0) {
    $nextFunctionSearchStart = $largeTestStart + "function MPTTest:testFenceControlPointModel".Length
    $nextFunctionMatch = [regex]::Match(
      $smokeTestCode.Substring($nextFunctionSearchStart),
      '(?m)^function\s+MPTTest:[A-Za-z_][A-Za-z0-9_]*\s*\('
    )
    if ($nextFunctionMatch.Success) {
      $largeTestEnd = $nextFunctionSearchStart + $nextFunctionMatch.Index
    }
  }
  if ($largeTestStart -lt 0 -or $largeTestEnd -lt 0) {
    throw "Could not locate the fence control-point smoke-test boundaries in '$smokeTestPath'."
  }
  $largeTestCode = $smokeTestCode.Substring($largeTestStart, $largeTestEnd - $largeTestStart)
  $localDeclarationPattern = [regex]'(?m)^\s*local\s+(?!function\b)(?<names>[A-Za-z_][A-Za-z0-9_]*(?:\s*,\s*[A-Za-z_][A-Za-z0-9_]*)*)\s*(?:=|$)'
  $localDeclarationCount = 0
  foreach ($match in $localDeclarationPattern.Matches($largeTestCode)) {
    $localDeclarationCount += @($match.Groups['names'].Value -split ',').Count
  }
  if ($localDeclarationCount -gt 197) {
    throw "Fence control-point smoke test declares $localDeclarationCount local variables. Split the function before GE's Lua compiler exceeds its 200-register limit."
  }
}

if ($definitionFiles.Count -eq 0) {
  throw "No Lua files found below '$resolvedToolkitPath'."
}

# Match calls in the masked code so comments and quoted examples cannot keep keys alive.
# Read the literal argument at the same offset in the UTF-8 source.
function Get-TranslationArguments {
  param([string]$Code, [string]$Content, [int]$Start, [string]$Location)

  # Strings and comments are masked in Code. Only top-level commas separate
  # arguments, including when a value is another translation or a format call.
  $depth = 0
  $index = 0
  $names = [System.Collections.Generic.List[string]]::new()
  for ($i = $Start; $i -lt $Code.Length; $i++) {
    $char = $Code[$i]
    if ('([{'.Contains($char)) { $depth++; continue }
    if (')]}'.Contains($char) -and $depth -gt 0) { $depth--; continue }
    if ($depth -ne 0 -or ($char -ne ',' -and $char -ne ')')) { continue }
    $argument = $Content.Substring($Start, $i - $Start).Trim()
    if (!$argument) { throw "Empty translation argument at $Location" }
    if ($index % 2 -eq 1) {
      if ($argument -cnotmatch '^[\"'']([a-zA-Z_][a-zA-Z_0-9]*)[\"'']$') {
        throw "Expected a literal parameter name at $Location"
      }
      $names.Add($Matches[1])
    }
    if ($char -eq ')') {
      if ($index % 2 -ne 0) { throw "Missing translation argument value at $Location" }
      return ($names | Sort-Object -CaseSensitive) -join ','
    }
    $index++
    $Start = $i + 1
  }
  throw "Incomplete translation call at $Location"
}

function Test-ToolkitTranslations {
  param([string]$Root, $Calls)
  $formats = [System.Collections.Generic.Dictionary[string,string]]::new([StringComparer]::Ordinal)
  foreach ($language in @('en', 'de')) {
    $path = Join-Path $Root "l10n/l10n_$language.xml"
    $document = [xml](Get-Content -LiteralPath $path -Encoding UTF8 -Raw)
    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($element in $document.SelectNodes('/l10n/elements/e')) {
      $key = $element.GetAttribute('k')
      $value = $element.GetAttribute('v')
      if ([string]::IsNullOrWhiteSpace($value) -or [string]::IsNullOrWhiteSpace($key)) { throw "Empty key or text '$key' in $path" }
      if (-not $seen.Add($key)) { throw "Duplicate key '$key' in $path" }
      if (-not $Calls.ContainsKey($key)) { throw "Unused key '$key' in $path" }
      $pattern = '%\{([A-Za-z_][A-Za-z0-9_]*)\}[sd]'
      $tokens = [regex]::Matches($value, $pattern)
      if (($value -creplace $pattern, '').Contains('%{') -or
          ($tokens.Count -gt 0 -and $element.GetAttribute('tag') -cne 'format')) {
        throw "Invalid placeholder or format tag for '$key' in $path"
      }
      $signature = ($tokens | ForEach-Object { $_.Value } | Sort-Object -CaseSensitive) -join ','
      if ($language -eq 'en') {
        $formats.Add($key, $signature)
        $names = ($tokens | ForEach-Object { $_.Groups[1].Value } | Sort-Object -CaseSensitive -Unique) -join ','
        if ($Calls[$key] -cne $names) {
          throw "Expected parameters '$names' for '$key', found '$($Calls[$key])' in Lua"
        }
      }
      elseif ($formats[$key] -cne $signature) { throw "Placeholder mismatch for '$key' in $path" }
    }
    foreach ($key in $Calls.Keys) {
      if (-not $seen.Contains($key)) { throw "Missing key '$key' in $path" }
    }
  }
  Write-Host "Toolkit translations verified: $($formats.Count) keys in English and German."
}

$translationCalls = [System.Collections.Generic.Dictionary[string,string]]::new([StringComparer]::Ordinal)
$lookupPattern = [regex]'(?<!function )\bMPTLocalization\.(?:text|message)\s*\('
$literalPattern = [regex]'\G\s*["''](?<key>[A-Za-z_][A-Za-z0-9_]*)["'']\s*[,)]'

$definitionPattern = [regex]'(?m)^[ \t]*function\s+(?<owner>[A-Za-z_][A-Za-z0-9_]*)(?<separator>[\.:])(?<name>[A-Za-z_][A-Za-z0-9_]*)\s*\('
$localDefinitionPattern = [regex]'(?m)^[ \t]*local\s+function\s+(?<name>[A-Za-z_][A-Za-z0-9_]*)\s*\('
$exportPattern = [regex]'(?m)^[ \t]*(?<owner>[A-Za-z_][A-Za-z0-9_]*)\.(?<name>[A-Za-z_][A-Za-z0-9_]*)\s*=\s*(?<localName>[A-Za-z_][A-Za-z0-9_]*)\s*$'
$definitions = foreach ($file in $definitionFiles) {
  $content = Get-Content -Raw -Encoding UTF8 -LiteralPath $file.FullName
  $code = Remove-LuaNonCode -Content $content
  foreach ($call in $lookupPattern.Matches($code)) {
    $literal = $literalPattern.Match($content, $call.Index + $call.Length)
    if (-not $literal.Success) { throw "Expected literal translation key in $($file.Name) at offset $($call.Index)" }
    $key = $literal.Groups['key'].Value
    $location = "$($file.Name) at offset $($call.Index)"
    $arguments = Get-TranslationArguments -Code $code -Content $content -Start ($call.Index + $call.Length) -Location $location
    if ($translationCalls.ContainsKey($key) -and $translationCalls[$key] -cne $arguments) {
      throw "Inconsistent parameters for '$key' at $location"
    }
    $translationCalls[$key] = $arguments
  }
  foreach ($match in $definitionPattern.Matches($code)) {
    $line = 1 + ([regex]::Matches($code.Substring(0, $match.Index), "`n")).Count
    [pscustomobject]@{
      Symbol    = "$($match.Groups['owner'].Value).$($match.Groups['name'].Value)"
      Owner     = $match.Groups['owner'].Value
      Separator = $match.Groups['separator'].Value
      Name      = $match.Groups['name'].Value
      File      = $file.FullName
      Line      = $line
    }
  }
  $localDefinitions = @{}
  foreach ($match in $localDefinitionPattern.Matches($code)) {
    $localDefinitions[$match.Groups['name'].Value] = $true
  }
  foreach ($match in $exportPattern.Matches($code)) {
    if (-not $localDefinitions.ContainsKey($match.Groups['localName'].Value)) {
      continue
    }
    $line = 1 + ([regex]::Matches($code.Substring(0, $match.Index), "`n")).Count
    [pscustomobject]@{
      Symbol    = "$($match.Groups['owner'].Value).$($match.Groups['name'].Value)"
      Owner     = $match.Groups['owner'].Value
      Separator = "."
      Name      = $match.Groups['name'].Value
      File      = $file.FullName
      Line      = $line
    }
  }
}

Test-ToolkitTranslations -Root $resolvedToolkitPath -Calls $translationCalls

$duplicateDefinitions = @($definitions | Group-Object Symbol | Where-Object Count -GT 1)
if ($duplicateDefinitions.Count -gt 0) {
  foreach ($duplicate in $duplicateDefinitions) {
    Write-Error "Public function '$($duplicate.Name)' is defined more than once."
  }
  exit 1
}

$knownSymbols = @{}
foreach ($definition in $definitions) {
  $knownSymbols[$definition.Symbol] = $true
}

$staleAllowlistEntries = @($dynamicReferenceAllowlist.Keys | Where-Object { -not $knownSymbols.ContainsKey($_) })
if ($staleAllowlistEntries.Count -gt 0) {
  foreach ($symbol in $staleAllowlistEntries) {
    Write-Error "Dynamic-reference allowlist entry '$symbol' has no matching public function."
  }
  exit 1
}

$staleTestAllowlistEntries = @($testReferenceAllowlist.Keys | Where-Object { -not $knownSymbols.ContainsKey($_) })
if ($staleTestAllowlistEntries.Count -gt 0) {
  foreach ($symbol in $staleTestAllowlistEntries) {
    Write-Error "Test-reference allowlist entry '$symbol' has no matching public function."
  }
  exit 1
}

$referenceCode = ($referenceFiles | ForEach-Object {
    Remove-LuaNonCode -Content (Get-Content -Raw -LiteralPath $_.FullName)
  }) -join "`n"
$productionReferenceCode = ($definitionFiles | ForEach-Object {
    Remove-LuaNonCode -Content (Get-Content -Raw -LiteralPath $_.FullName)
  }) -join "`n"

$unreferenced = foreach ($definition in $definitions) {
  if ($dynamicReferenceAllowlist.Contains($definition.Symbol)) {
    continue
  }

  $receivers = if ($publicReceiverAliases.ContainsKey($definition.Owner)) {
    $publicReceiverAliases[$definition.Owner]
  }
  else {
    @($definition.Owner)
  }
  $referencePattern = '(?<![A-Za-z0-9_])(?:' +
  (($receivers | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')[\.:]' +
  [regex]::Escape($definition.Name) + '(?![A-Za-z0-9_])'

  $productionReferenceCount = [regex]::Matches($productionReferenceCode, $referencePattern).Count - 1
  $allReferenceCount = [regex]::Matches($referenceCode, $referencePattern).Count - 1
  if ($testReferenceAllowlist.Contains($definition.Symbol)) {
    if ($productionReferenceCount -gt 0) {
      Write-Error "Test-only public function '$($definition.Symbol)' now has a production reference; remove it from the test-reference allowlist."
      exit 1
    }
    if ($allReferenceCount -lt 1) {
      Write-Error "Test-only public function '$($definition.Symbol)' has no test reference."
      exit 1
    }
    continue
  }
  if ($productionReferenceCount -lt 1) {
    $relativePath = $definition.File.Substring($resolvedReferenceRoot.Length).TrimStart('\', '/')
    [pscustomobject]@{
      Symbol   = $definition.Symbol
      Location = "${relativePath}:$($definition.Line)"
    }
  }
}

if (@($unreferenced).Count -gt 0) {
  Write-Host "Unreferenced public ModPlaceableToolkit functions:" -ForegroundColor Red
  foreach ($entry in $unreferenced) {
    Write-Host "  $($entry.Symbol) ($($entry.Location))" -ForegroundColor Red
  }
  Write-Host "Add only verified GE hooks or UI callbacks to the explicit dynamic-reference allowlist."
  exit 1
}

Write-Host ("ModPlaceableToolkit reference check passed: {0} public functions, {1} explicit dynamic callbacks, {2} explicit test-only exports." -f $definitions.Count, $dynamicReferenceAllowlist.Count, $testReferenceAllowlist.Count)
