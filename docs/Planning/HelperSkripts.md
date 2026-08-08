# Hilfs-PowerShell Skripte fürs mapping

## Mod Zips entpacken

Skript: `PowerShell/Expand-FS25ModArchives.ps1`

Das Skript erhält ein Quell- und ein Zielverzeichnis und entpackt alle ZIP-Dateien aus dem Quellverzeichnis ins Zielverzeichnis.

- Der ZIP-Dateiname ohne Erweiterung wird als Zielordner verwendet.
- Ein gleichnamiger vorhandener Zielordner wird nach erfolgreichem Test-Entpacken ersetzt.
- Der Mod-Typ wird anhand der `modDesc.xml` und der referenzierten Store-Item-XML-Dateien als `Map`, `Vehicle`, `Placeable`, `Mixed` oder `Unknown` erkannt.
- Mit `-ExcludeVehicleMods` werden reine Fahrzeug-Mods übersprungen. Gemischte Mods mit Fahrzeugen und Placeables werden weiterhin entpackt.
- Unzulässige Pfade in einem ZIP werden abgewiesen, damit keine Dateien ausserhalb des Zielordners geschrieben werden.
- Mit `-WhatIf` kann vorab geprüft werden, welche Zielordner verarbeitet würden.

Beispiel:

```powershell
& '.\PowerShell\Expand-FS25ModArchives.ps1' `
  -SourceFolderPath 'D:\FS25\mods' `
  -OutputFolderPath 'D:\FS25\modsExtracted' `
  -ExcludeVehicleMods
```

### Map Zips mit abhängigkeiten entpacken

Ziel ist es eine Map mit den abhängigkeiten in einen Zielordner auszupacken.

Parameter:

- Pfad zur map Zip datei
- Pad zum ordner mit den abhängigen Mod Zip dateien
- Pad zum Ziel Ordner in den ausgepackt wird

## Convert Textures

Beschreibung des Skripts `Convert-FS25Textures.ps1`

## Invoke Test Runner

Beschreibung des Skripts `Invoke-FS25TestRunner.ps1`

## Mod Zip Datei erstellen

Beschreibung des Skripts `New-FS25ModPackage.ps1`
