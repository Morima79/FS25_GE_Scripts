# Changelog

Alle fachlich relevanten Änderungen am ModPlaceableToolkit werden ab diesem Stand in dieser Datei dokumentiert.

## 2026-07-25

- **Fixed:** `Browse XML` leitet aus dem sichtbaren Feld `Map placeables XML` ein gültiges Startverzeichnis ab und speichert `lastPlaceableConfig` als Verzeichnis.
- **Fixed:** Fehler beim Hinzufügen werden genau einmal mit `printError` in die GE-Konsole geschrieben und danach ohne zweite schwarze Konsolenzeile im Status und Dialog angezeigt.
- **Changed:** Der Toolkit-Tree behält die Reihenfolge der Einträge aus `placeables.xml` bei.
- **Changed:** Die Dateidialoge verwenden getrennte Startpfade: Mod zuletzt/Extract-Ordner/Map, Preplaced zuletzt/Map/Game-`data` und Browse XML zuletzt/Verzeichnis der angezeigten `placeables.xml`/Map.
- **Changed:** Erfolgreiches Hinzufügen wird ohne zusätzliches Erfolgs-Popup in Statuszeile und Konsole gemeldet; die doppelte Bestätigung nach der Mod-XML-Auswahl entfällt, während Parent- und Fehlerdialoge erhalten bleiben.
- **Fixed:** Bei neuen Preplaced-Placeables wird `boughtWithFarmlandOverwrite="true"` zusätzlich zum Scenegraph-Attribut in den neuen `placeables.xml`-Eintrag geschrieben.
- **Fixed:** Referenzierte und importierte Preplaced-Placeables werden wie Mod-Placeables sofort mit vorherigem Backup in `placeables.xml` gespeichert.
- **Fixed:** Neu hinzugefügte Placeables werden nach dem Cache- und Tree-Refresh automatisch im Toolkit-Tree und Scenegraph ausgewählt.
- **Changed:** `boughtWithFarmlandOverwrite` wird bei neuen Preplaced-Placeables standardmässig auf `true` gesetzt.
- **Added:** Drei getrennte Aktionen für neue Mod-Placeables sowie referenzierte und importierte Preplaced-Placeables ergänzt.
- **Added:** Sicherheitsabfrage für den ausgewählten Scenegraph-Parent vor der Erstellung eines Preplaced-Placeables ergänzt.
- **Changed:** Der Mod-Placeable-Dialog startet mit der zuletzt ausgewählten XML oder dem Verzeichnis der entpackten Mods und ergänzt den neuen XML-Eintrag mit vorherigem Backup.
- **Removed:** Redundanten Toolbar-Button `Select Map XML` entfernt; die XML-Auswahl bleibt über `Browse XML` verfügbar.
- **Added:** Changelog für das ModPlaceableToolkit eingeführt.
- **Changed:** Toolbar als linke Seitenleiste mit vertikalen Aktionsgruppen und unten angeordneten Hilfsaktionen umgesetzt.
- **Fixed:** Fenstergeometrie für das neue Seitenleisten-Layout kalibriert, sodass gespeicherte Breite und Höhe beim erneuten Öffnen erhalten bleiben.
