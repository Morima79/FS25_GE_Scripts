# Create a fresh working copy. FS25 rewrites both XML files on exit.
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Path
)

$ErrorActionPreference = 'Stop'
$template = Join-Path $PSScriptRoot '..\..\Resources\FS25TestProfile'
$destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
if (Test-Path -LiteralPath $destination) {
    throw "Choose a new test profile directory. Already exists: $destination"
}

$gameFile = Join-Path $template 'game.xml'
$settingsFile = Join-Path $template 'gameSettings.xml'
[xml]$game = Get-Content -LiteralPath $gameFile -Raw -Encoding UTF8
[xml]$settings = Get-Content -LiteralPath $settingsFile -Raw -Encoding UTF8
$audio = $game.game.audio
$options = $settings.gameSettings
if ($audio.enable -cne 'false' -or $options.radioIsActive -cne 'false' -or
    $options.soundPlayer.allowStreams -cne 'false' -or $options.modsDirectoryOverride.active -cne 'false') {
    throw 'The template must disable audio, radio, streaming and the external mods directory.'
}
$volumes = @($audio.volume, $audio.inactiveWindowVolume, $options.volume.music)
foreach ($channel in $options.volume.ChildNodes) {
    $volumes += $channel.InnerText
}
foreach ($value in $volumes) {
    if ($value -notmatch '^0(\.0+)?$') { throw 'The template must set all volumes to zero.' }
}

$profileDirectory = New-Item -ItemType Directory -Path $destination
New-Item -ItemType Directory -Path (Join-Path $profileDirectory.FullName 'mods') | Out-Null
Copy-Item -LiteralPath $gameFile, $settingsFile -Destination $profileDirectory.FullName
$profileDirectory.FullName
