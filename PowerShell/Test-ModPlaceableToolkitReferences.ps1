[CmdletBinding()]
param(
    [string]$ToolkitPath = (Join-Path $PSScriptRoot "..\Lua\ModPlaceableToolkit"),
    [string]$ReferenceRoot = (Join-Path $PSScriptRoot "..\Lua")
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# These functions are invoked by GE listeners or UI callbacks. Keep this list
# explicit so a dynamic entry point is never mistaken for dead public code.
$dynamicReferenceAllowlist = [ordered]@{
    "ModPlaceableToolkit.onSave" = "GIANTS Editor HookType.ON_SAVE callback"
    "ModPlaceableToolkit.updateSelectionFromScenegraph" = "GIANTS Editor draw-listener callback"
    "ModPlaceableToolkit.onClose" = "UIWindow close callback"
    "MPTUI.onSourceChanged" = "UIList change callback"
    "MPTUI.onPlaceableChanged" = "UITree selection callback"
    "MPTDebugRenderer.draw" = "GIANTS Editor debug draw-listener callback"
    "MPTFencePreview.draw" = "GIANTS Editor fence draw-listener callback"
    "MPTRiceFieldPreview.draw" = "GIANTS Editor rice-field draw-listener callback"
}

$publicReceiverAliases = @{
    "ModPlaceableToolkit" = @("ModPlaceableToolkit", "toolkitClass", "g_modPlaceableToolkitClass", "self", "owner", "toolkit")
    "MPTUI" = @("MPTUI", "self", "ui")
}

function Remove-LuaNonCode {
    param([Parameter(Mandatory)][string]$Content)

    $preserveLines = [System.Text.RegularExpressions.MatchEvaluator]{
        param($match)
        return [regex]::Replace($match.Value, '[^\r\n]', ' ')
    }

    $result = [regex]::Replace(
        $Content,
        '--\[(?<equals>=*)\[(?s:.*?)\]\k<equals>\]',
        $preserveLines
    )
    $result = [regex]::Replace($result, '"(?:\\.|[^"\\])*"', '""')
    $result = [regex]::Replace($result, "'(?:\\.|[^'\\])*'", "''")
    $result = [regex]::Replace($result, '--[^\r\n]*', '')
    $result = [regex]::Replace(
        $result,
        '\[(?<equals>=*)\[(?s:.*?)\]\k<equals>\]',
        $preserveLines
    )
    return $result
}

$resolvedToolkitPath = (Resolve-Path -LiteralPath $ToolkitPath).Path
$resolvedReferenceRoot = (Resolve-Path -LiteralPath $ReferenceRoot).Path
$definitionFiles = @(Get-ChildItem -LiteralPath $resolvedToolkitPath -Recurse -File -Filter "*.lua")
$referenceFiles = @(Get-ChildItem -LiteralPath $resolvedReferenceRoot -Recurse -File -Filter "*.lua")

if ($definitionFiles.Count -eq 0) {
    throw "No Lua files found below '$resolvedToolkitPath'."
}

$definitionPattern = [regex]'(?m)^[ \t]*function\s+(?<owner>[A-Za-z_][A-Za-z0-9_]*)(?<separator>[\.:])(?<name>[A-Za-z_][A-Za-z0-9_]*)\s*\('
$definitions = foreach ($file in $definitionFiles) {
    $content = Get-Content -Raw -LiteralPath $file.FullName
    foreach ($match in $definitionPattern.Matches((Remove-LuaNonCode -Content $content))) {
        $line = 1 + ([regex]::Matches($content.Substring(0, $match.Index), "`n")).Count
        [pscustomobject]@{
            Symbol = "$($match.Groups['owner'].Value).$($match.Groups['name'].Value)"
            Owner = $match.Groups['owner'].Value
            Separator = $match.Groups['separator'].Value
            Name = $match.Groups['name'].Value
            File = $file.FullName
            Line = $line
        }
    }
}

$duplicateDefinitions = @($definitions | Group-Object Symbol | Where-Object Count -gt 1)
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

$referenceCode = ($referenceFiles | ForEach-Object {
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

    $referenceCount = [regex]::Matches($referenceCode, $referencePattern).Count - 1
    if ($referenceCount -lt 1) {
        $relativePath = $definition.File.Substring($resolvedReferenceRoot.Length).TrimStart('\', '/')
        [pscustomobject]@{
            Symbol = $definition.Symbol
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

Write-Host ("ModPlaceableToolkit reference check passed: {0} public functions, {1} explicit dynamic callbacks." -f $definitions.Count, $dynamicReferenceAllowlist.Count)
