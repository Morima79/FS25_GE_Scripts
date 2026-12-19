#requires -Version 5.1

[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [Parameter(Mandatory)]
  [string] $MapZipFilePath,

  [Parameter(Mandatory)]
  [string] $DependencyFolderPath,

  [Parameter(Mandatory)]
  [string] $OutputFolderPath
)

& "$PSScriptRoot\..\Helpers\Expand-FS25MapWithDependencies.ps1" @PSBoundParameters
