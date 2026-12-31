# Arbeitsabläufe des ModPlaceableToolkits

[English](en/Workflows.md)

Diese Übersicht führt zu den vollständigen Arbeitsabläufen des **ModPlaceableToolkits**. Jeder Workflow beschreibt ein abgeschlossenes Benutzerziel mit Voraussetzungen, Arbeitsschritten, Ergebnis und den erforderlichen Kontrollen.

Die Bedeutung der einzelnen Bedienelemente ist in der [Benutzeroberfläche](UserInterface.md) beschrieben. Für den ersten Einstieg siehe [Erste Schritte](GettingStarted.md).

## Workflow auswählen

| Ziel | Workflow |
|---|---|
| Ein Placeable aus einer ZIP oder einem entpackten Mod neu auf der Map verwenden | [Mod-Placeable hinzufügen](Workflows/AddModPlaceable.md) |
| Ein Basegame- oder Map-Placeable direkt als echtes Scenegraph-Objekt anlegen | [Preplaced-Placeable hinzufügen](Workflows/AddPreplacedPlaceable.md) |
| Vorhandene Placeables oder Zäune verschieben und Änderungen sichern | [Placeables positionieren und speichern](Workflows/PositionAndSavePlaceables.md) |
| Im Spiel platzierte und konfigurierte Placeables übernehmen | [Placeables aus einem Savegame importieren](Workflows/ImportSavegamePlaceables.md) |
| Ein bestehendes Basegame- oder Map-Placeable dauerhaft in die Map-I3D übernehmen | [Placeable in Preplaced konvertieren](Workflows/ConvertPlaceable.md) |
| Normale Zäune oder Stallzäune erstellen und bearbeiten | [Zäune bearbeiten](Workflows/EditFences.md) |
| XML- und Scenegraph-Daten prüfen sowie angebotene Reparaturen ausführen | [Daten validieren und reparieren](Workflows/ValidateAndRepairData.md) |
| Ein vollständiges Placeable kontrolliert entfernen | [Placeable löschen](Workflows/DeletePlaceable.md) |
| Temporäre Vorschauen entfernen und den Map-Stand kontrollieren | [Map für die Veröffentlichung vorbereiten](Workflows/PrepareMapRelease.md) |

## Grundregeln für alle Workflows

- Warte nach dem Start, bis das Fortschrittsfenster geschlossen und das automatische Laden abgeschlossen ist.
- Kontrolliere vor schreibenden Aktionen, ob die richtige Map-`placeables.xml` angezeigt wird. Sie wird normalerweise über die `modDesc.xml` ermittelt.
- Das Toolkit erstellt vor schreibenden XML-Änderungen automatisch ein Backup. Git oder eine andere Versionsverwaltung bleibt trotzdem erforderlich.
- **Save Selected Changes** und **Save All Changes** speichern Änderungen in der `placeables.xml`; sie ersetzen nicht das Speichern der Map im GIANTS Editor.
- Änderungen an echten Preplaced-Objekten und gelöschten Scenegraph-Nodes werden erst durch das Speichern der Map-I3D dauerhaft.
- Reine Erfolgs- und Ergebnismeldungen stehen meist in Statuszeile und GE-Konsole. Sicherheitsabfragen und echte Fehler erscheinen als Dialog.
- Beim direkten Hinzufügen eines Placeables gibt es keine Konfigurationsauswahl wie im Spiel. Verwende für eine im Spiel gewählte Konfiguration den [Savegame-Import](Workflows/ImportSavegamePlaceables.md).

## Empfohlene Reihenfolge bei einer neuen Map

1. Toolkit einrichten und den automatischen Ladevorgang prüfen.
2. Fehlende IDs oder bestehende Inkonsistenzen mit [Validate Data](Workflows/ValidateAndRepairData.md) bereinigen.
3. Placeables hinzufügen, importieren oder konvertieren.
4. Placeables und Zäune positionieren und speichern.
5. Map im GIANTS Editor speichern.
6. Vor einem Test oder Release die [Veröffentlichungsprüfung](Workflows/PrepareMapRelease.md) ausführen.

## Weiterführende Kapitel

- [Erste Schritte](GettingStarted.md)
- [Benutzeroberfläche](UserInterface.md)
- [Fehlerbehebung](Troubleshooting.md)
