# Hilfs-PowerShell Skripte fürs mapping

## Mod Zips entpacken

Skript: `PowerShell/Helpers/Expand-FS25ModArchives.ps1`

Das Skript erhält ein Quell- und ein Zielverzeichnis und entpackt alle ZIP-Dateien aus dem Quellverzeichnis ins Zielverzeichnis.

- Der ZIP-Dateiname ohne Erweiterung wird als Zielordner verwendet.
- Ein gleichnamiger vorhandener Zielordner wird nach erfolgreichem Test-Entpacken ersetzt.
- Der Mod-Typ wird anhand der `modDesc.xml` und der referenzierten Store-Item-XML-Dateien als `Map`, `Vehicle`, `Placeable`, `Mixed` oder `Unknown` erkannt.
- Mit `-ExcludeVehicleMods` werden reine Fahrzeug-Mods übersprungen. Gemischte Mods mit Fahrzeugen und Placeables werden weiterhin entpackt.
- Unzulässige Pfade in einem ZIP werden abgewiesen, damit keine Dateien ausserhalb des Zielordners geschrieben werden.
- Mit `-WhatIf` kann vorab geprüft werden, welche Zielordner verarbeitet würden.

Beispiel:

```powershell
& '.\PowerShell\Helpers\Expand-FS25ModArchives.ps1' `
  -SourceFolderPath 'D:\FS25\mods' `
  -OutputFolderPath 'D:\FS25\modsExtracted' `
  -ExcludeVehicleMods
```

### Map-ZIP mit Abhängigkeiten entpacken

Skript: `PowerShell/Helpers/Expand-FS25MapWithDependencies.ps1`

Das Skript entpackt eine Map und ihre Mod-Abhängigkeiten in einen gemeinsamen
Zielordner. Jede ZIP-Datei erhält darin einen eigenen Unterordner mit dem Namen
des Archivs. Die Abhängigkeiten werden aus der `modDesc.xml` gelesen und über
gleichnamige ZIP-Dateien im Abhängigkeitsordner aufgelöst. Abhängigkeiten der
gefundenen Mods werden rekursiv ebenfalls berücksichtigt.

- Die angegebene Map-ZIP muss in der `modDesc.xml` einen Map-Eintrag enthalten.
- Fehlende oder mehrdeutige Abhängigkeits-ZIPs stoppen den Lauf vor Änderungen
  am Zielordner.
- Alle Archive werden zuerst vollständig in einen temporären Ordner entpackt.
- Gleichnamige vorhandene Zielordner werden erst nach erfolgreichem
  Test-Entpacken aller Archive ersetzt.
- Unzulässige Pfade in einem ZIP werden abgewiesen, damit keine Dateien
  ausserhalb des Zielordners geschrieben werden.
- Mit `-WhatIf` kann vorab geprüft werden, welche Zielordner verarbeitet würden.

Parameter:

- `MapZipFilePath`: Pfad zur Map-ZIP-Datei.
- `DependencyFolderPath`: Pfad zum Ordner mit den abhängigen Mod-ZIP-Dateien.
- `OutputFolderPath`: Pfad zum Zielordner für die entpackten Mods.

Beispiel:

```powershell
& '.\PowerShell\Helpers\Expand-FS25MapWithDependencies.ps1' `
  -MapZipFilePath 'D:\FS25\mods\FS25_MyMap.zip' `
  -DependencyFolderPath 'D:\FS25\mods' `
  -OutputFolderPath 'D:\FS25\modsExtracted'
```

## Convert Textures

Beschreibung des Skripts `PowerShell/Helpers/Convert-FS25Textures.ps1`

## Invoke Test Runner

`PowerShell/Commands/Invoke-FS25TestRunner.ps1` prüft einen FS25-Mod mit dem GIANTS Test Runner. Installationspfade lassen sich je Aufruf mit `-TestRunnerPath`, `-GamePath` und `-GiantsEditorPath` angeben. Die entsprechenden Standardwerte kommen aus `FS25_TEST_RUNNER_PATH`, `FS25_GAME_PATH` und `FS25_GIANTS_EDITOR_PATH`.

Ohne Angabe des Editor-Pfads sucht das Skript GE 10.0.14 unter `%ProgramFiles%\GIANTS Software\GIANTS_Editor_10.0.14\editor.exe`.

```powershell
$env:FS25_TEST_RUNNER_PATH = 'D:\FS25\Tools\TestRunner_public.exe'
$env:FS25_GAME_PATH = 'D:\Games\Farming Simulator 25'
& '.\PowerShell\Commands\Invoke-FS25TestRunner.ps1' -ModFolderPath 'D:\FS25\Projects\FS25_ExampleMap\mod'
```

## Mod Zip Datei erstellen

Skript: `PowerShell/Helpers/New-FS25ModPackage.ps1`

Das Skript erstellt aus einem FS25-`mod`-Ordner ein ZIP-Paket und optional eine
SHA-256-Datei. Mit `-Force` werden vorhandene Ausgabedateien erst ersetzt,
nachdem das neue ZIP vollständig erstellt wurde. Ein Fehler beim Lesen oder
Packen lässt das bisherige Paket und dessen Prüfsumme unverändert. Wird nach
einem früheren Prüfsummenlauf bewusst ohne `-CreateChecksum` neu paketiert,
wird die dadurch veraltete Prüfsumme erst nach erfolgreichem ZIP-Austausch
entfernt.

## ModPlaceableToolkit-Prefab erstellen

Skript: `PowerShell/Helpers/New-ModPlaceableToolkitPrefab.ps1`

Der Prefab-Helfer validiert `prefabDesc.xml`, die vom Hauptskript geladenen
Module und die vollständige Release-Allowlist. Anschliessend vergleicht er die
Dateigrössen und SHA-256-Inhalte im temporären ZIP mit den Quelldateien. Erst
nach erfolgreicher Verifikation werden ein vorhandenes ZIP und die optionale
Prüfsumme atomar ersetzt. Bei einem Fehler bleiben die bisherigen Artefakte
erhalten.
