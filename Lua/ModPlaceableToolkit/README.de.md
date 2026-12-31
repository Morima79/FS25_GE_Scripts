# Erweiterung des Standard Placeable Toolkit

[English](README.md)

**[ModPlaceableToolkit herunterladen – aktuelle Version (ZIP)](https://github.com/Morima79/FS25_GE_Scripts/releases/latest/download/FS25_GEScript_ModPlaceableToolkit_prefab.zip)**

**Versionsneustart am 31. Dezember 2026.** Diese Ausgabe trägt erneut die Nummer 1.0.0 und enthält den Funktionsstand der früheren Version 1.0.2. Prüfe die SHA-256-Datei des aktuellen Releases, um die beiden Ausgaben von 1.0.0 zu unterscheiden.

Das **ModPlaceableToolkit** erweitert das GIANTS Placeable Toolkit im **GIANTS Editor für Farming Simulator 25**. Es stellt Placeables, Zäune, RiceFields und echte Preplaced-Placeables in einer gemeinsamen Arbeitsansicht bereit und synchronisiert freigegebene Änderungen kontrolliert mit der Map-`placeables.xml`.

## Funktionsumfang

- **Kommentare** neben der Objektanzahl einblenden. Über [Gruppen… → Aktion → Reihenfolge](docs/user/UserInterface.md#placeables-und-kommentare-umsortieren) Placeables und Kommentare innerhalb eines Abschnitts oder zwischen Gruppen verschieben und [Kommentare erstellen, bearbeiten oder löschen](docs/user/UserInterface.md#kommentare-bearbeiten). Alle Änderungen vor dem Speichern prüfen.
- [XML-Gruppen](docs/user/UserInterface.md#xml-gruppen) neben «Quellen» einschalten und markierte Abschnitte der `placeables.xml` im Baum auf- und zuklappen. Das Toolkit merkt sich die Einstellung pro Karte.
- Über **Gruppen…** neben dem Quellenfilter oder **Erweitert → Gruppen bearbeiten** Abschnitte erstellen, umbenennen, teilen, begrenzen oder auflösen. In der vergrösserbaren Vorschau kannst Du Anfang und Ende direkt aus der Liste aller Quellen in XML-Reihenfolge übernehmen.
- Basegame-, Map- und Mod-Placeables als temporäre Vorschauen laden und positionieren
- Mod-Placeables sowie referenzierte oder importierte Preplaced-Placeables hinzufügen
- konfigurierte Placeables aus einem Savegame übernehmen
- Placeable-Metadaten und Bilder bearbeiten, Entwürfe beim Auswahlwechsel behalten und einzeln oder gemeinsam speichern
- Die optionalen Schalter in der Detailansicht bearbeiten, auch an Zaun- und Reisfeldwurzeln. «Nicht gesetzt» entfernt das Attribut, «Nein (false)» speichert ausdrücklich false.
- Zaunpunkte beim Verschieben und beim Toreinbau automatisch auf passende Panellängen setzen, Stallzaunanker prüfen und Punkthöhen beim Speichern ans Gelände anpassen
- Torfreiheit prüfen und Gelände unter Toren oder Objekten mit definierten Flächen optional einebnen
- Modellkoordinaten eines Zaunpunkts oder beider Gate-Enden im Reiter «Zaun» kopieren. In niedrigen Fenstern zwischen «Bearbeiten» und «Koordinaten» wechseln.
- Daten, `uniqueId`-Zuordnungen und Mod-Dependencies prüfen
- XML-Änderungen mit Backup, Konfliktprüfung und Nachverifikation speichern

## Sprache

Beim Start übernimmt das Toolkit die Sprache des Editors für die Oberfläche, Dialoge, Katalogbeschriftungen, Fortschrittsanzeigen und Meldungen. Deutsch und Englisch sind verfügbar. Bei anderen Sprachen und fehlenden Übersetzungen erscheint Englisch. Starte das Toolkit nach einem Sprachwechsel neu. Technische Bezeichner, XML-Werte sowie Namen aus Spiel und Mods behalten ihre eigene Bedeutung.

## Voraussetzungen und Installation

- Farming Simulator 25 und GIANTS Editor 10. Das Toolkit wurde mit GE 10.0.14 geprüft.
- Entpacke das Release-ZIP in einen Ordner `ModPlaceableToolkit` im Skriptordner des Editors. `ModPlaceableToolkit.lua`, `MPTModules` und `l10n` behalten ihre relative Struktur.
- Starte den Editor neu, öffne Deine Karte und starte **Mod Placeable Toolkit** im Skriptmenü.
- Wähle den gemeinsamen Ordner Deiner Mod-ZIPs und entpackten Mods. Als Vorgabe dient der erkannte LS25-Modordner. Über **Mod-Objekt hinzufügen** kannst Du eine ZIP aus einem beliebigen Ordner oder eine XML aus einem entpackten Mod wählen. Das Toolkit kopiert externe ZIPs vor dem Laden der Vorschau in den Mod-Ordner.
- Empfohlen: Versionsverwaltung oder eine zusätzliche Sicherung der Map

Die Einrichtung und der erste Arbeitsablauf sind in [Erste Schritte](docs/user/GettingStarted.md) beschrieben.

## Einstellungen

Alle Editorversionen desselben Windows-Benutzers verwenden `%LOCALAPPDATA%\ModPlaceableToolkit\modPlaceableToolkit.xml`. Fehlt die gemeinsame Datei, kopiert das Toolkit beim ersten Start die Einstellungen der aktuellen Editorversion. Das Original bleibt erhalten. Starte das aktualisierte Toolkit einmal vor dem GE-Update. Falls Du GE bereits aktualisiert hast und Deine Profile nur im bisherigen Editorordner liegen, kopiere dessen `modPlaceableToolkit.xml` vor dem ersten Start in den gemeinsamen Ordner.

## Dokumentation

Beide Anleitungen verwenden englische Screenshots. Jedes Kapitel verlinkt die entsprechende Sprachfassung.

### Benutzerdokumentation

- [Erste Schritte](docs/user/GettingStarted.md)
- [Benutzeroberfläche](docs/user/UserInterface.md)
- [Arbeitsabläufe](docs/user/Workflows.md)
- [Fehlerbehebung](docs/user/Troubleshooting.md)

### Technische Dokumentation

- [Technische Spezifikation des Toolkits](docs/techSpec/TechnicalSpecification.md)
- [Technische Spezifikation der Zaunbearbeitung](docs/techSpec/FenceTechnicalSpecification.md)
- [Aktuelle Restriktionen](docs/techSpec/Restrictions.md)
- [Offene Aufgaben und Prüfungen](docs/techSpec/Tasks.md)
- [Changelog](CHANGELOG.md)

Die technischen Details zu Konfiguration, Modulstruktur, Identitätsmodell, Pfadauflösung, Scenegraph, XML-Transaktionen, Validierung und Dependencies werden ausschliesslich in den technischen Spezifikationen gepflegt.

## Entwicklung und Prüfung

Der statische Referenzcheck wird vom Repository-Root ausgeführt:

```powershell
.\PowerShell\Tests\Test-ModPlaceableToolkitReferences.ps1
```

Die visuelle Prüfung der Toolkit-Dialoge erfolgt im GIANTS Editor mit `Lua/Testing/TestMPTDialogs.lua`.

## Lizenz / Nutzung

Die Morima79 Softwarelizenz 1.0 enthält die FS25-Ergänzung ([Deutsch](../../LICENSE.de.md), [Englisch](../../LICENSE)). Mit den Werkzeugen erstellte Karten und Mods darfst du gemäss der Ergänzung veröffentlichen. Für die Weitergabe der Werkzeuge selbst brauchst du grundsätzlich eine vorherige Genehmigung. Rechte Dritter bleiben bestehen. Das Prefab-ZIP enthält beide Sprachfassungen.
