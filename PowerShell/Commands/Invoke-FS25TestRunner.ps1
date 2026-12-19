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

.PARAMETER TestRunnerPath
Path to TestRunner_public.exe. Defaults to the FS25_TEST_RUNNER_PATH environment variable.

.PARAMETER GamePath
Path to the Farming Simulator 25 installation. Defaults to the FS25_GAME_PATH environment variable.

.PARAMETER GiantsEditorPath
Path to editor.exe. Defaults to FS25_GIANTS_EDITOR_PATH or the GE 10.0.14 installation under ProgramFiles.

.NOTES
Based on execute_TestRunner.ps1 by Miguel Pacheco.
Original license: MIT.
#>

[CmdletBinding()]
param (
  [Parameter(Mandatory)]
  [ValidateNotNullOrEmpty()]
  [string] $ModFolderPath,

  [string] $TestRunnerPath = $env:FS25_TEST_RUNNER_PATH,

  [string] $GamePath = $env:FS25_GAME_PATH,

  [string] $GiantsEditorPath = $env:FS25_GIANTS_EDITOR_PATH
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($GiantsEditorPath) -and $env:ProgramFiles) {
  $GiantsEditorPath = Join-Path $env:ProgramFiles 'GIANTS Software\GIANTS_Editor_10.0.14\editor.exe'
}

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
  if ([string]::IsNullOrWhiteSpace($TestRunnerPath)) {
    throw 'Set -TestRunnerPath or the FS25_TEST_RUNNER_PATH environment variable.'
  }
  if ([string]::IsNullOrWhiteSpace($GamePath)) {
    throw 'Set -GamePath or the FS25_GAME_PATH environment variable.'
  }
  if ([string]::IsNullOrWhiteSpace($GiantsEditorPath)) {
    throw 'Set -GiantsEditorPath or the FS25_GIANTS_EDITOR_PATH environment variable.'
  }

  Assert-FileExists -LiteralPath $TestRunnerPath -Description 'GIANTS Test Runner'
  Assert-FileExists -LiteralPath $GiantsEditorPath -Description 'GIANTS Editor'
  Assert-DirectoryExists -LiteralPath $GamePath -Description 'Farming-Simulator-Installation'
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
  Write-Host "Test Runner:  $TestRunnerPath"

  & $TestRunnerPath `
    $resolvedModPath `
    '-e' $GiantsEditorPath `
    '-g' $GamePath `
    '--outputPath' $runFolderPath

  if ($LASTEXITCODE -ne 0) {
    throw "Der GIANTS Test Runner wurde mit Exitcode $LASTEXITCODE beendet."
  }
}
catch {
  Write-Error $_
  exit 1
}
