# Placeables positionieren und speichern

[English](../en/Workflows/PositionAndSavePlaceables.md)

Dieser Workflow beschreibt das Verschieben und Rotieren vorhandener Placeables sowie die korrekte Speicherung der Änderungen.

[Zur Workflow-Übersicht](../Workflows.md)

## Speicherziel unterscheiden

| Objektart | Position und Rotation werden gespeichert in |
|---|---|
| Normale temporäre Placeable-Vorschau | Map-`placeables.xml` über das Toolkit |
| Normaler Zaun oder Zaunabschnitt | Map-`placeables.xml` über das Toolkit |
| Echtes Preplaced-Placeable | Map-I3D über **Save** im GIANTS Editor |

Diese Unterscheidung ist wichtig: Das Speichern im Toolkit ersetzt nicht das Speichern der Map-I3D und umgekehrt.

## Einzelnes Placeable bearbeiten

1. Wähle das Placeable im Toolkit-Baum oder seinen zugeordneten Node im Scenegraph.
2. Verschiebe oder rotiere das Objekt mit den normalen Editorwerkzeugen.
3. Kontrolliere die Position in der 3D-Ansicht.
4. Wähle **Save Selected Changes**.
5. Prüfe Statuszeile und GE-Konsole.

Das Toolkit erstellt vor einer tatsächlichen XML-Änderung ein Backup. Wird keine relevante Änderung erkannt, schreibt es die XML nicht unnötig neu.

## Mehrere Änderungen gemeinsam speichern

Verwende **Save All Changes**, wenn Du mehrere Placeables, Metadaten oder Fencepoints bearbeitet hast. Das Toolkit sammelt alle erkannten Änderungen und schreibt sie in einer gemeinsamen Transaktion.

Dies ist besonders sinnvoll vor:

- **Reload XML Data**,
- **Clear All Previews**,
- dem Schliessen des Toolkit-Fensters,
- einem Git-Diff oder Testlauf.

## Echte Preplaced-Placeables

Bei einem echten Preplaced-Placeable bleiben Position und Rotation in der `placeables.xml` unverändert. Speichere die Map im GIANTS Editor, damit dessen Scenegraph-Transform dauerhaft wird.

Unterstützte Metadaten können weiterhin über das Toolkit in die XML synchronisiert werden. Die optionalen Attribute `boughtWithFarmlandOverwrite` und `canBeDeletedOverwrite` bearbeitest du in den [Objektdetails](../UserInterface.md#placeable-details). **Not set** entfernt das Attribut beim Speichern. **No (false)** setzt es ausdrücklich auf false.

## Zäune

Verschobene Fencepoints, Gates, Zaunabschnitte und normale Fence-Roots aktualisieren ihre sichtbare Geometrie automatisch, sobald der Transform stabil ist. **Update Fence Preview** kann als ausdrücklicher Kontroll- und Wiederherstellungsschritt verwendet werden.

> **Update Fence Preview** verändert nur das interne Vorschaumodell. Erst **Save Selected Changes** oder **Save All Changes** schreibt die Positionen in die XML.

Skalierung sowie X-/Z-Neigung sind für Zäune und Gates nicht zulässig und werden zurückgesetzt. Normale Translationen und Y-Rotationen bleiben erhalten, sofern die Zaunstruktur sie erlaubt.

## Kontrolle nach dem Speichern

- Statuszeile meldet den erwarteten Umfang der Änderung.
- Ein Backup wurde erstellt, sofern die XML geändert wurde.
- Der Git-Diff enthält nur die beabsichtigten fachlichen Änderungen.
- Bei Preplaced-Objekten wurde zusätzlich die Map gespeichert.
- Nach **Reload XML Data** erscheinen die gespeicherten Positionen wieder korrekt.

![Ausgewählte temporäre Vorschau mit GE-Transform-Gizmo und Save Selected Changes.](../images/07PositionPlaceable.jpg)

*Ausgewählte temporäre Vorschau mit GE-Transform-Gizmo und Save Selected Changes.*
