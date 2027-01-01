# Changelog

## [Unreleased]

### English

- **Changed:** Starting the prefab build from PowerShell 7 now uses Windows PowerShell 5.1. Fixed ZIP timestamps and a consistent file order make repeat builds reproducible on the same system.
- **Added:** The prefab build now prints the GIANTS hash for comparison with the ZIP listed on ModHub.

### Deutsch

- **Changed:** Auch beim Start aus PowerShell 7 erstellt Windows PowerShell 5.1 das Prefab-ZIP. Feste ZIP-Zeitstempel und eine einheitliche Dateireihenfolge ermöglichen reproduzierbare Builds auf demselben System.
- **Added:** Beim Erstellen des Prefab-ZIPs wird der GIANTS-Hash zum Vergleich mit der Anzeige im ModHub ausgegeben.

## [v1.0.0] - 2026-12-31

### English

- **Changed:** This updated ZIP keeps version 1.0.0 (prefab 1.0.0.0). It includes the features of the earlier 1.0.2 release and the fixes below. If you already downloaded 1.0.0, compare your ZIP’s SHA-256 with the checksum attached to this release.
- **Changed:** The ZIP includes the Morima79 Software License 1.0 and FS25 supplement in English and German. The terms for earlier downloads remain unchanged.
- **Added:** Load previews from the base game, maps and mod ZIPs in GIANTS Editor 10. Filter sources and edit positions, rotations, metadata, XML groups and comments in English or German.
- **Added:** Import supported placeables from saves, add preplaced objects and edit fence points, panels and gates. Check terrain alignment, gate clearance and husbandry anchors.
- **Added:** Validate IDs and mod dependencies. Save individual changes or all changes together with backups and checks for external edits.
- **Fixed:** Save All Changes preserves untouched fence heights in XML when terrain samples differ only by a few micrometres.
- **Fixed:** Ambiguous preplaced IDs now block deletion, metadata writes and savegame import, even when a child model lacks a callback. Import recognises custom map layouts and preserves external mods with matching local filenames.
- **Fixed:** New preplaced references and imports keep the generated ID on the root only. Ambiguous nodes now appear in the list and validation report. Validate Data offers a confirmed repair for recognised duplicate model IDs from older imports.
- **Docs:** Clarified the difference between removing a duplicate model ID and deleting an orphaned node.
- **Docs:** Translated all 13 chapters of the user guide into English. Both editions share 19 English screenshots, including group previews, comment editing and placeable details.
- **Docs:** Updated the ModHub screenshots for Placeables, Fence and Advanced. A fourth screenshot shows how to edit a comment in the group editor’s Order view.
- **Docs:** Extract the ZIP into a `ModPlaceableToolkit` folder inside the editor’s scripts directory, restart GIANTS Editor and open Mod Placeable Toolkit from the Scripts menu. Keep a backup of your map before editing.

### Deutsch

- **Changed:** Das aktualisierte ZIP behält die Version 1.0.0 (Prefab 1.0.0.0). Es enthält die Funktionen der früheren Version 1.0.2 und die unten aufgeführten Korrekturen. Falls du 1.0.0 schon heruntergeladen hast, vergleiche den SHA-256-Wert deines ZIPs mit der Prüfsumme dieses Releases.
- **Changed:** Das ZIP enthält die Morima79 Softwarelizenz 1.0 samt FS25-Ergänzung auf Englisch und Deutsch. Für frühere Downloads gelten die bisherigen Bedingungen weiter.
- **Added:** Lade Vorschauen aus dem Basisspiel, aus Karten und Mod-ZIPs im GIANTS Editor 10. Filtere Quellen und bearbeite Positionen, Drehungen, Metadaten, XML-Gruppen und Kommentare auf Deutsch oder Englisch.
- **Added:** Übernimm unterstützte Placeables aus Spielständen, füge vorplatzierte Objekte hinzu und bearbeite Zaunpunkte, Panels und Tore. Prüfe die Geländeanpassung, den Freiraum an Toren und die Anker von Stallzäunen.
- **Added:** Prüfe IDs und Mod-Abhängigkeiten. Speichere Änderungen einzeln oder gemeinsam mit Sicherungen und Prüfungen auf externe Änderungen.
- **Fixed:** Beim Sammelspeichern bleiben unbearbeitete Zaunhöhen in der XML erhalten, wenn die Geländemessung nur um wenige Mikrometer abweicht.
- **Fixed:** Mehrdeutige IDs vorplatzierter Objekte sperren Löschen, Metadatenänderungen und Savegame-Import auch bei Modellknoten ohne Callback. Der Import erkennt eigene Kartenordnerstrukturen und erhält externe Mod-Verweise bei gleichnamigen lokalen Dateien.
- **Fixed:** Neue vorplatzierte Referenzen und Importe erhalten die erzeugte ID nur an der Hauptgruppe. Liste und Datenprüfung melden mehrdeutige Knoten. Bei erkannten doppelten Modell-IDs aus älteren Importen bietet die Datenprüfung eine Reparatur nach Bestätigung an.
- **Docs:** Den Unterschied zwischen dem Entfernen einer doppelten Modell-ID und dem Löschen eines verwaisten Knotens erklärt.
- **Docs:** Alle 13 Kapitel der Benutzeranleitung sind jetzt auch auf Englisch verfügbar. Beide Fassungen nutzen dieselben 19 englischen Screenshots, unter anderem zur Gruppenvorschau, Kommentarbearbeitung und zu den Objektdetails.
- **Docs:** Die ModHub-Screenshots für Placeables, Fence und Advanced wurden aktualisiert. Ein viertes Bild zeigt, wie sich ein Kommentar im Gruppeneditor unter «Order» bearbeiten lässt.
- **Docs:** Entpacke das ZIP in einen Ordner `ModPlaceableToolkit` im Skriptordner des Editors, starte den GIANTS Editor neu und öffne Mod Placeable Toolkit im Skriptmenü. Sichere deine Karte vor der Bearbeitung.
