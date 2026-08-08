# Maps mit Abhängigkeiten auspacken
Clear-Host

# Map Mindenerwald auspacken
& "$PSScriptRoot\..\Helpers\Expand-FS25MapWithDependencies.ps1" `
  -MapZipFilePath 'D:\OneDrive\Dokumente\My Games\FarmingSimulator2025\mods\FS25_Mindenerwald.zip' `
  -DependencyFolderPath 'D:\OneDrive\Dokumente\My Games\FarmingSimulator2025\mods' `
  -OutputFolderPath 'D:\LS25Workspace\References\Testing\Mindenerwald'

# Map Elmcreek auspacken
& "$PSScriptRoot\..\Helpers\Expand-FS25MapWithDependencies.ps1" `
  -MapZipFilePath 'D:\OneDrive\Dokumente\My Games\FarmingSimulator2025\mods\FS25_Elmcreek.zip' `
  -DependencyFolderPath 'D:\OneDrive\Dokumente\My Games\FarmingSimulator2025\mods' `
  -OutputFolderPath 'D:\LS25Workspace\References\Testing\Elmcreek'
