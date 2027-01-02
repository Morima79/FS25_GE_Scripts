# PowerShell-Helfer für FS25

## Stummes FS25-Testprofil

Für jeden Spieltest eine neue Kopie der [Profilvorlage](../../Resources/FS25TestProfile) ausserhalb des Repositorys und von OneDrive anlegen. FS25 aktualisiert die XML-Dateien beim Beenden. Deshalb nur die Kopie mit `-profile` starten.

```powershell
$testRoot = Join-Path ([IO.Path]::GetTempPath()) ('fs25-' + [guid]::NewGuid().ToString('N'))
$testProfile = & '.\PowerShell\Helpers\New-FS25TestProfile.ps1' -Path (Join-Path $testRoot 'profile')
```

Der Helfer prüft die Audioeinstellungen, kopiert `game.xml` und `gameSettings.xml` und erstellt einen leeren Ordner `mods`. Bereits vorhandene Zielordner bleiben unverändert. Kopiere nur die benötigten Testkarten und Mods nach `$testProfile\mods`. Starte die lokale Spielinstallation mit den Argumenten `-profile "<absoluter Profilpfad>" -skipStartVideos`. Setze für den Profilpfad den vollständigen Wert von `$testProfile` ein.

Die Vorlage verwendet Deutsch, 2560 × 1440 im randlosen Vollbild, HDR, Ultra, DLAA und 90 FPS als Obergrenze. Passe bei Bedarf nur die Kopie an die Testhardware an. Persönliche Daten, Spielstände, Gerätebelegungen und externe Modpfade gehören nicht in die Vorlage.

Die Audioausgabe ist deaktiviert. Sämtliche Lautstärken einschliesslich Menümusik und Hintergrundlautstärke stehen auf null. Radio und Streams sind ausgeschaltet. In FS25 1.26.0.0 zeigt die `log.txt` der Kopie unter `Sound System` den Eintrag `Driver: NULL`. Prüfe dazu `Master Volume` und `Music Volume` auf `0.000` sowie `Mod Directory` auf den Testordner.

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

## Reproduzierbare ZIP-Pakete

Für Mods, Karten und das ModPlaceableToolkit verwenden beide Pakethelfer
Windows PowerShell 5.1. Du kannst sie wie bisher auch aus PowerShell 7 starten.
Sie übergeben die Paketierung automatisch an Windows PowerShell 5.1.
Fehlt diese, bricht die Paketierung ab.

Die Helfer sortieren die relativen ZIP-Pfade ordinal und setzen alle
ZIP-Zeitstempel auf den 1. Januar 2000 um 00:00 Uhr. Die Originaldateien
bleiben unverändert. Bei gleichen Pfaden und Dateiinhalten entstehen so auf
demselben System bytegleiche ZIPs, auch nach erneutem Kopieren der Quellen.
Beim ersten Neubau nach der Umstellung können sich die Prüfsummen gegenüber
früheren Paketen ändern.

## Mod-ZIP erstellen

Skript: `PowerShell/Helpers/New-FS25ModPackage.ps1`

Das Skript erstellt aus einem FS25-`mod`-Ordner ein ZIP-Paket und zeigt auch
ohne `-CreateChecksum` den [GIANTS-Hash für ModHub](#giants-hash-für-modhub) an.
Es erstellt das ZIP und die optionale SHA-256-Datei zuerst unter
temporären Namen. Mit `-Force` ersetzt es danach zuerst das ZIP und dann die
Prüfsummendatei. Wird ohne `-CreateChecksum` neu paketiert, entfernt das
Skript eine frühere Prüfsummendatei erst nach dem ZIP-Austausch.

Bei Karten entfallen `*.i3d.terrain.lod.type.cache` und
`*.i3d.terrain.nmap.cache` im ZIP. FS25 erzeugt sie beim Spielen neu.
Eine vorhandene `*.i3d.terrain.occluders.cache` bleibt im Paket, damit der
erste Kartenstart schnell bleibt. Fehlt sie, kann das erste Laden mehrere
Minuten länger dauern. Prüfe vor der Weitergabe, ob sie zur Karte passt.
Ohne Referenz bleibt diese Prüfung manuell. Der Helfer verändert keine
Kartendateien.

```powershell
& '.\PowerShell\Helpers\New-FS25ModPackage.ps1' `
  -ModFolderPath 'D:\FS25\Projects\FS25_ExampleMap\mod' `
  -OutputFolderPath 'D:\FS25\Projects\FS25_ExampleMap\build' `
  -CreateChecksum
```

### Terrain-Referenz für Karten

Liegt neben `mod/` die Datei `tools/TerrainCache.json`, prüft der Helfer
sie automatisch. Mit `-RequireTerrainCacheReference` bricht er auch bei
fehlender Datei ab. Für gewöhnliche Mods ohne Referenz ändert sich nichts.

Die Prüfung folgt `modDesc.xml` über die Kartenkonfiguration zur I3D und
löst `heightMapId` über die Dateiliste auf. Sie unterstützt eine Karte
mit einem Terrain, lokalen relativen Pfaden ohne `..` und einer
16-Bit-Graustufen-PNG. Windows PowerShell 5.1 dekodiert die PNG über WPF.
PowerShell 7 ruft wie beim ZIP-Bau Windows PowerShell auf.

- `heightMapSHA256` umfasst Breite und Höhe als je vier Bytes und die
  zeilenweise gelesenen Höhenwerte als je zwei Bytes, jeweils Little Endian.
  Eine andere PNG-Kompression hat keinen Einfluss.
- `terrainSettingsSHA256` berücksichtigt Skalierung, Transformation,
  Patch- und LOD-Einstellungen, `occ*` und die einzelnen `OccluderLod`-Einträge.
  Andere Szenenobjekte und die Reihenfolge der XML-Attribute bleiben ausser Betracht.
- `occluderSHA256` prüft den vollständigen Occluder-Cache. Szenenpfad,
  Höhenkartenpfad und die Exportversion aus der I3D müssen ebenfalls passen.

Vor dem Ersetzen des ZIPs vergleicht der Helfer die tatsächlich verpackten
Eingabedateien mit dem geprüften Stand. Die JSON bleibt ausserhalb des ZIPs.

Bei einer Abweichung zuerst die Ursache prüfen. Für eine neue Referenz die
Karte mit dem gewünschten Höhenmodell im GIANTS Editor neu öffnen, speichern
und das Editor-Log prüfen. Der folgende Aufruf bestätigt diesen Stand ausdrücklich.
Er ersetzt nur die Referenz und baut kein ZIP. Er kann selbst nicht erkennen,
ob der Editor den Cache zuvor neu erzeugt hat.

```powershell
& '.\PowerShell\Helpers\New-FS25ModPackage.ps1' `
  -ModFolderPath 'D:\FS25\Projects\FS25_ExampleMap\mod' `
  -UpdateTerrainCacheReference
```

Die Referenz mit der Karte versionieren. Bei einem fehlenden Cache zuerst die
passende Datei wiederherstellen oder im Editor neu erzeugen und erneut prüfen.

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

## GIANTS-Hash für ModHub

Beide Pakethelfer zeigen den `GIANTS-Hash (ModHub)` bei jedem Build an.
Beim Prefab steht er auch im GitHub-Actions-Protokoll.
Vergleiche ihn mit dem Wert in Klammern neben dem
ZIP im ModHub. In die MD5-Berechnung fliessen zuerst die ZIP-Bytes und danach
der endgültige Dateiname ohne `.zip` in UTF-8 ein. Umbenennen oder erneutes
Packen mit anderen Werkzeugen kann den Wert ändern. Prüfe deshalb das tatsächlich
hochgeladene ZIP. `-CreateChecksum` erzeugt zusätzlich die SHA-256-Datei.

Den GIANTS-Hash eines vorhandenen ZIPs kannst du ohne Neubau prüfen.
Verwende bei einem umbenannten Download mit `-ArchiveName` den ursprünglichen
ZIP-Dateinamen einschliesslich `.zip`.

```powershell
Import-Module '.\PowerShell\Helpers\FS25Archive.psm1' -DisableNameChecking
Get-FS25GiantsHash -ArchivePath 'D:\FS25\Projects\FS25_ExampleMap\build\FS25_ExampleMap.zip'
Get-FS25GiantsHash -ArchivePath 'D:\Releases\FS25_GEScript_ModPlaceableToolkit_prefab.zip'
```
