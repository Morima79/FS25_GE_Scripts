# Changelog

Alle fachlich relevanten Änderungen am ModPlaceableToolkit werden ab diesem Stand in dieser Datei dokumentiert.

## 2026-07-25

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
