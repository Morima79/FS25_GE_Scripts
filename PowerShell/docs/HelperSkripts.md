# PowerShell-Helfer für FS25

## Mod-ZIPs entpacken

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

## Map-ZIP mit Abhängigkeiten entpacken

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

## Texturen konvertieren

[Convert-FS25Textures.ps1](../Helpers/Convert-FS25Textures.ps1) konvertiert PNG-Dateien mit einer gemeinsamen GIM-Vorlage und dem GIANTS Texture Tool in DDS-Dateien. Die relative Verzeichnisstruktur bleibt erhalten.

- `-SourceFolderPath` wählt den PNG-Quellordner.
- `-GimFilePath` wählt die GIM-Vorlage.
- `-OutputFolderPath` wählt den DDS-Zielordner.
- `-TextureToolPath` gibt die ausführbare Datei des GIANTS Texture Tool an.
- `-Recurse` bezieht Unterordner ein. Mit `-Force` werden bereits vorhandene DDS-Dateien ersetzt.

```powershell
& '.\PowerShell\Helpers\Convert-FS25Textures.ps1' `
  -SourceFolderPath 'D:\FS25\textures\source' `
  -GimFilePath 'D:\FS25\textures\template.gim' `
  -OutputFolderPath 'D:\FS25\textures\dds' `
  -TextureToolPath 'D:\FS25\Tools\textureTool.exe' `
  -Recurse
```

## Invoke Test Runner

`PowerShell/Commands/Invoke-FS25TestRunner.ps1` prüft einen FS25-Mod mit dem GIANTS Test Runner. Installationspfade lassen sich je Aufruf mit `-TestRunnerPath`, `-GamePath` und `-GiantsEditorPath` angeben. Die entsprechenden Standardwerte kommen aus `FS25_TEST_RUNNER_PATH`, `FS25_GAME_PATH` und `FS25_GIANTS_EDITOR_PATH`.

Ohne Angabe des Editor-Pfads sucht das Skript GE 10.0.14 unter `%ProgramFiles%\GIANTS Software\GIANTS_Editor_10.0.14\editor.exe`.

```powershell
$env:FS25_TEST_RUNNER_PATH = 'D:\FS25\Tools\TestRunner_public.exe'
$env:FS25_GAME_PATH = 'D:\Games\Farming Simulator 25'
& '.\PowerShell\Commands\Invoke-FS25TestRunner.ps1' -ModFolderPath 'D:\FS25\Projects\FS25_ExampleMap\mod'
```

## Mod-ZIP erstellen

Skript: `PowerShell/Helpers/New-FS25ModPackage.ps1`

Das Skript erstellt aus einem FS25-`mod`-Ordner ein ZIP-Paket und optional eine
SHA-256-Datei. Es erstellt das ZIP und die optionale Prüfsumme zuerst unter
temporären Namen. Mit `-Force` ersetzt es danach zuerst das ZIP und dann die
Prüfsummendatei. Wird ohne `-CreateChecksum` neu paketiert, entfernt das
Skript eine frühere Prüfsummendatei erst nach dem ZIP-Austausch.

```powershell
& '.\PowerShell\Helpers\New-FS25ModPackage.ps1' `
  -ModFolderPath 'D:\FS25\Projects\FS25_ExampleMap\mod' `
  -OutputFolderPath 'D:\FS25\Projects\FS25_ExampleMap\build' `
  -CreateChecksum
```

## ModPlaceableToolkit-Prefab erstellen

Skript: `PowerShell/Helpers/New-ModPlaceableToolkitPrefab.ps1`

Der Prefab-Helfer validiert `prefabDesc.xml`, die vom Hauptskript geladenen
Module, die beiden Sprachdateien unter `l10n/` und die vollständige Release-Allowlist. Anschliessend vergleicht er die
Dateigrössen und SHA-256-Hashes im erneut geöffneten temporären ZIP mit
den Quelldateien. Nach dieser Verifikation werden das ZIP und die optionale
Prüfsummendatei nacheinander ausgetauscht.

```powershell
& '.\PowerShell\Helpers\New-ModPlaceableToolkitPrefab.ps1' `
  -OutputPath 'D:\Releases\FS25_GEScript_ModPlaceableToolkit_prefab.zip' `
  -CreateChecksum
```

Beide Pakethelfer tauschen vorhandene Ausgabedateien einzeln atomar aus.
Scheitert der zweite Austausch, kann das neue ZIP bereits am Ziel liegen.
