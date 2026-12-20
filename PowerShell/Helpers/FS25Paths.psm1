Set-StrictMode -Version Latest

function Resolve-ExistingFile {
  [CmdletBinding()]
  param
  (
    [Parameter(Mandatory = $true)]
    [string] $Path,

    [Parameter(Mandatory = $true)]
    [string] $Description
  )

  if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    throw "$Description wurde nicht gefunden: $Path"
  }

  return (Resolve-Path -LiteralPath $Path).Path
}

function Resolve-ExistingFolder {
  [CmdletBinding()]
  param
  (
    [Parameter(Mandatory = $true)]
    [string] $Path,

    [Parameter(Mandatory = $true)]
    [string] $Description
  )

  if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
    throw "$Description wurde nicht gefunden: $Path"
  }

  return (Resolve-Path -LiteralPath $Path).Path
}

Export-ModuleMember -Function 'Resolve-ExistingFile', 'Resolve-ExistingFolder'
