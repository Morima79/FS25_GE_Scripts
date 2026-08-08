# Maps mit Abhängigkeiten auspacken
Clear-Host

# Map Testkarte B auspacken
& '.\..\PowerShell\Expand-FS25MapWithDependencies.ps1' `
  -MapZipFilePath 'D:\OneDrive\Dokumente\My Games\FarmingSimulator2025\mods\FS25_TestMapB.zip' `
  -DependencyFolderPath 'D:\OneDrive\Dokumente\My Games\FarmingSimulator2025\mods' `
  -OutputFolderPath 'D:\LS25Workspace\References\Testing\Testkarte B' `
  -WhatIf
