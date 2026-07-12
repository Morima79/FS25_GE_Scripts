<#
.SYNOPSIS
Runs the GIANTS Test Runner for an FS25 mod project.

.DESCRIPTION
The script expects the deployable mod content in a directory such as
<ProjectRoot>\mod. The project root is derived from the parent directory of
that mod directory.

Test Runner output is written to:
<ProjectRoot>\build\test\Test_<number>_<timestamp>

.PARAMETER ModFolderPath
Path to the deployable mod directory, normally <ProjectRoot>\mod.

.NOTES
Based on execute_TestRunner.ps1 by Miguel Pacheco.
Original license: MIT.
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string] $ModFolderPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Tool installation paths
$testRunnerPath = 'D:\LS25Workspace\Tools\TestRunner\TestRunner_public.exe'
$gamePath = 'E:\Steam\steamapps\common\Farming Simulator 25'
$giantsEditorPath = 'C:\Program Files\GIANTS Software\GIANTS_Editor_10.0.13\editor.exe'

function Assert-FileExists {
    param (
        [Parameter(Mandatory)]
        [string] $LiteralPath,

        [Parameter(Mandatory)]
        [string] $Description
    )

    if (-not (Test-Path -LiteralPath $LiteralPath -PathType Leaf)) {
        throw "$Description wurde nicht gefunden: '$LiteralPath'"
    }
}

function Assert-DirectoryExists {
    param (
        [Parameter(Mandatory)]
        [string] $LiteralPath,

        [Parameter(Mandatory)]
        [string] $Description
    )

    if (-not (Test-Path -LiteralPath $LiteralPath -PathType Container)) {
        throw "$Description wurde nicht gefunden: '$LiteralPath'"
    }
}

try {
    Assert-FileExists -LiteralPath $testRunnerPath -Description 'GIANTS Test Runner'
    Assert-FileExists -LiteralPath $giantsEditorPath -Description 'GIANTS Editor'
    Assert-DirectoryExists -LiteralPath $gamePath -Description 'Farming-Simulator-Installation'
    Assert-DirectoryExists -LiteralPath $ModFolderPath -Description 'Mod-Ordner'

    $resolvedModPath = (Resolve-Path -LiteralPath $ModFolderPath).Path
    $modDirectory = Get-Item -LiteralPath $resolvedModPath
    $projectDirectory = $modDirectory.Parent

    if ($null -eq $projectDirectory) {
        throw "Der Projektordner konnte aus dem Mod-Pfad nicht ermittelt werden: '$resolvedModPath'"
    }

    $projectPath = $projectDirectory.FullName
    $modName = $projectDirectory.Name
    $outputBasePath = Join-Path -Path $projectPath -ChildPath 'build\test'

    $null = New-Item -Path $outputBasePath -ItemType Directory -Force

    $timestamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'
    $counter = 1

    do {
        $runFolderName = 'Test_{0}_{1}' -f $counter, $timestamp
        $runFolderPath = Join-Path -Path $outputBasePath -ChildPath $runFolderName
        $counter++
    } while (Test-Path -LiteralPath $runFolderPath)

    $null = New-Item -Path $runFolderPath -ItemType Directory

    Write-Host "Projekt:      $modName"
    Write-Host "Projektpfad:  $projectPath"
    Write-Host "Mod-Ordner:   $resolvedModPath"
    Write-Host "Ausgabe:      $runFolderPath"
    Write-Host "Test Runner:  $testRunnerPath"

    & $testRunnerPath `
        $resolvedModPath `
        '-e' $giantsEditorPath `
        '-g' $gamePath `
        '--outputPath' $runFolderPath

    if ($LASTEXITCODE -ne 0) {
        throw "Der GIANTS Test Runner wurde mit Exitcode $LASTEXITCODE beendet."
    }
}
catch {
    Write-Error $_
    exit 1
}
