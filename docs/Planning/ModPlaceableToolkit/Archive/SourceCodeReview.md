# Vollständige Sourcecode-Prüfung

## Prüfstand

- Datum: 2026-08-16
- Repository: `FS25_GE_Scripts`
- Ausgangsstand: `28c6218`
- Letzter funktionaler ModPlaceableToolkit-Stand: `16f2045`

## Umfang

Geprüft wurde der Ausgangsbestand von `60` getrackten Repository-Dateien mit Schwerpunkt auf dem vollständigen ausführbaren Sourcecode:

- `22` Lua-Dateien mit insgesamt `21'721` Zeilen und `646` erkannten Funktionen, einschliesslich der beiden GE-Testskripte,
- `8` PowerShell-5.1-Skripte aus `Commands`, `Helpers`, `Run` und `Tests`,
- `prefabDesc.xml`, `.luarc.json`, die Paket- und Modulreferenzen sowie die zugehörigen Quellcode-Dokumentationen,
- die im Prefab-Paket enthaltenen Lua-Module und Ressourcen.

Binäre Bild- und GIM-Inhalte wurden nicht visuell neu bewertet. Ihre Existenz und ihre Paketreferenzen wurden geprüft.

## Prüfergebnisse

| Bereich | Prüfung | Ergebnis |
| --- | --- | --- |
| Lua-Syntax und statische Diagnose | Lua Language Server mit Repository-Konfiguration auf Fehlerstufe über alle `22` Lua-Dateien | Keine Fehler |
| Lua-Warnanalyse | `982` Warnungen klassifiziert: `959` GIANTS-API-Typkonflikte, `22` dynamische lokale Typwechsel und `1` globaler Zustandsreset | Keine weitere umsetzbare Sourcecode-Korrektur |
| Lua-Referenzen | `Test-ModPlaceableToolkitReferences.ps1` | Bestanden: `308` öffentliche Funktionen, `7` explizite dynamische Callbacks und `10` explizite Testexporte |
| Lokale Lua-Funktionen | Definitionen gegen Verwendungen geprüft | Keine offensichtlich unbenutzte lokale Funktion |
| XML-Ressourcen | XML-Parser sowie per Funktion gepaarte `XMLFile.load`-/`create`- und `delete`-Pfade geprüft | Keine ungepaarte Handle-Stelle gefunden; `prefabDesc.xml` gültig |
| Bekannte GE-Risikomuster | Null-Node-Aufrufe, mehrdeutige `parseVec3`-Bindung, unsichere Datei-/Prozess-APIs und ungeordnete XML-Schreibmuster gesucht | Keine Treffer im Produktionscode |
| GE-Laufzeit | Aktueller Real-Map-Reload und vollständiger Smoke-Lauf des funktionalen Lua-Stands ausgewertet | `387 geladen, 1 vorhanden, 0 fehlgeschlagen`; `39 bestanden, 0 fehlgeschlagen, 0 übersprungen` |
| PowerShell-Syntax | Windows-PowerShell-Parser über alle `8` Skripte | Keine Parserfehler |
| Mod-/Map-Archive | Synthetische ZIPs für Rekursion, fehlende Dependency, Nicht-Map, Vehicle-Filter, Traversal, `-WhatIf` und Zielerhalt | Alle erwarteten Erfolgs- und Ablehnungspfade bestätigt |
| Texturkonvertierung | Synthetisches Texture-Tool mit rekursiver Ausgabe, Skip und `-Force` | Bestanden |
| Paketierung | Mod-Paket und Toolkit-Prefab mit Dateiliste, SHA-256, erneutem Aufbau, veralteter Prüfsumme und gesperrter Quelldatei | Bestanden nach den unten dokumentierten Korrekturen |
| Prefab-Inhalt | Allowlist, Modulvollständigkeit, Quellhashes und erzeugtes Testpaket | `22` erwartete ZIP-Einträge bestätigt |
| Repository | UTF-8/BOM und CRLF der Source- sowie geänderten Textdateien, `git diff --check`, Status und enger Änderungsumfang | Bestanden |

## Befunde und Korrekturen

### Paketverlust bei fehlgeschlagenem erzwungenem Neubau

Schweregrad: Mittel

`New-FS25ModPackage.ps1` und `New-ModPlaceableToolkitPrefab.ps1` entfernten mit `-Force` ein vorhandenes ZIP vor dem Lesen und Verifizieren aller Quelldateien. Der Fehler wurde mit einer absichtlich gesperrten Quelldatei reproduziert. Beim allgemeinen Mod-Paket fehlte danach das bisherige ZIP; beim Prefab fehlten ZIP und bestehende Prüfsumme.

Korrektur:

- Das neue ZIP und eine angeforderte Prüfsumme werden vollständig unter eindeutigen temporären Namen erstellt.
- Vorhandene Ausgabedateien werden erst nach erfolgreichem Paketbau und erfolgreicher Verifikation über `System.IO.File.Replace` ausgetauscht.
- Der kurzzeitig durch den atomaren Austausch entstehende interne Sicherungspfad wird unmittelbar entfernt.
- Bei einem Fehler werden nur die noch nicht installierten temporären Dateien bereinigt; bestehendes ZIP und bestehende Prüfsumme bleiben unverändert.
- Wird ein Paket bewusst ohne neue Prüfsumme erzeugt, wird eine veraltete Prüfsumme erst nach erfolgreichem ZIP-Austausch entfernt.
- Ein Ordner an der vorgesehenen ZIP- oder Prüfsummenposition wird eindeutig abgelehnt.
- `New-FS25ModPackage.ps1` deklariert nun ausdrücklich Windows PowerShell 5.1.

Nachweis:

- Beide Pakettypen wurden erfolgreich neu erstellt und inhaltlich geöffnet.
- Die erzeugten SHA-256-Dateien stimmen mit dem jeweiligen ZIP überein.
- Ein zweiter Lauf ohne Prüfsumme entfernt die alte Prüfsumme erst nach erfolgreichem Paketbau.
- Bei gesperrter Quelldatei scheitert der Lauf wie erwartet; Hash beziehungsweise Inhalt des bestehenden ZIPs und der Prüfsumme bleiben unverändert.

## Werkzeuggrenzen und offene manuelle Fälle

- `PSScriptAnalyzer` ist lokal nicht installiert. Dies wurde durch den Windows-PowerShell-Parser, Quellprüfung und praktische synthetische Läufe der Helfer kompensiert.
- Die GIANTS-API-Typdefinitionen unterscheiden unter anderem `entityId`, `transformId`, `childId`, `xmlId` und Overlay-Handles strenger als die reale Editor-API. Deshalb sind die verbleibenden LuaLS-Warnungen nicht als eigenständiger Erfolgsnachweis verwendbar; die abweichenden Gruppen wurden im Quellkontext bewertet.
- Die bestehend dokumentierten manuellen Restfälle T68-T71 und der Map-Stall-Fall bleiben offen. Sie sind keine neu gefundenen Sourcecodefehler und werden durch statische oder synthetische Prüfungen nicht als bestanden gewertet.
- Der externe GIANTS Test Runner wurde nicht mit einem fremden Mod-Projekt gestartet. Seine konfigurierten Executable-, Spiel- und Editor-Pfade existieren und das Aufrufskript ist parserfehlerfrei.

## Gesamturteil

Die vollständige Sourcecode-Prüfung fand keine offenen Fehler hoher Schwere. Die zwei reproduzierten Befunde mittlerer Schwere in den Pakethelfern sind korrigiert und regressionsgeprüft. Für den geprüften Repository-Stand ist keine weitere autonome Sourcecode-Optimierung erforderlich. Die ausdrücklich offenen GE-Detailfälle bleiben davon unberührt.
