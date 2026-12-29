# Daten validieren und reparieren

Dieser Workflow prüft die `placeables.xml`, die geladenen Vorschauen und die Zuordnung echter Preplaced-Objekte. Die Validierung selbst ist schreibgeschützt; Reparaturen werden separat angeboten.

[Zur Workflow-Übersicht](../Workflows.md)

## Validierung ausführen

1. Wähle **Validate Data**.
2. Sind Preview-Änderungen ungespeichert, bestätige zuerst deren atomare Speicherung. Mit **No** wird die Validierung abgebrochen und die Vorschau bleibt unverändert.
3. Warte, bis die aktuelle `placeables.xml` neu in den Cache eingelesen und geprüft wurde.
4. Prüfe Statuszeile, Dialoge und GE-Konsole.
5. Entscheide bei jeder angebotenen Reparatur einzeln.

Vorhandene Preview-Nodes werden für den Scan nicht gelöscht oder neu aufgebaut. Externe XML-Änderungen werden deshalb auch ohne vorheriges **Reload XML Data** berücksichtigt.

## Preplaced-Inkonsistenzen

| Situation | Mögliche Aktion |
|---|---|
| Scenegraph-Objekt vorhanden, XML-Eintrag fehlt | XML-Eintrag nach Backup aus `uniqueId` und unterstützten Benutzerattributen rekonstruieren oder das Scenegraph-Objekt löschen. |
| `isPreplaced`-XML-Eintrag vorhanden, Scenegraph-Objekt fehlt | XML-Eintrag nach Backup löschen. Das Objekt kann nicht rekonstruiert werden, weil Geometrie und Transform nicht in der XML stehen. |
| Scenegraph-`uniqueId` fehlt | Manuell korrigieren; keine sichere automatische Zuordnung möglich. |
| Scenegraph-`uniqueId` ist doppelt | Manuell korrigieren; die Identität ist mehrdeutig. |

Wenn ein Scenegraph-Objekt gelöscht wird, musst Du die Map speichern, damit die Löschung dauerhaft wird.

## Fehlende IDs ergänzen

Verwende **Add Missing Unique IDs**, wenn normale XML-Einträge keine `uniqueId` besitzen.

1. Öffne den Reiter **Advanced**.
2. Wähle **Add Missing Unique IDs**.
3. Prüfe die Anzahl im Bestätigungsdialog.
4. Bestätige die gesicherte Ergänzung.
5. Speichere die Map und erstelle vor einem Savegame-Import einen neuen Spielstand.

Doppelte oder mehrdeutige IDs werden nicht durch das blosse Ergänzen fehlender IDs behoben.

## Panellücken prüfen

**Daten prüfen** untersucht normale Zäune und Stallzäune anhand ihrer Zaunvariante. Suche im GE-Log nach `FENCE_PANEL_GAP`. Die Meldung nennt Objekt, Segmentnummer, Länge und Abweichung. Eine nicht auflösbare Zaunbeschreibung wird als `FENCE_PANEL_UNRESOLVED` gemeldet.

Prüfe die vorgeschlagenen Punkte vor dem Bestätigen. **Nein** lässt die XML unverändert. **Ja** erstellt eine Sicherung, schreibt die Korrekturen gemeinsam und aktualisiert geladene Vorschauen. Tore und feste Stallanker werden dafür nicht verschoben. Prüfe nach einer Reparatur erneut, besonders wenn zuvor IDs, Preplaced-Objekte oder Stallanker zu korrigieren waren. Bleibt eine Lücke bestehen, bearbeite den Zaunpunkt manuell.

## Stallzaun-Anker korrigieren

Für einen geladenen Stall mit `husbandryFence` vergleicht **Validate Data** den ersten XML-Startpunkt und den letzten XML-Endpunkt mit den äusseren, in der Stall-XML konfigurierten Gebäudeankern. Abweichungen werden getrennt als `HUSBANDRY_FENCE_START_MISMATCH` und `HUSBANDRY_FENCE_END_MISMATCH` gemeldet.

Vor der Bestätigung zeigt der Dialog jeden betroffenen Stall einmal mit Nummer und Name aus der Objektliste. Bei langen Listen verweist er für die übrigen Ställe auf das GE-Log. Dort steht pro Endpunkt der räumliche Abstand in Zentimetern. Die Werte für X, Y und Z zeigen die Korrekturrichtung vom XML-Punkt zum Gebäudeanker. Ein positives Y hebt den Punkt an, ein negatives Y senkt ihn ab.

Bestätigst Du die Korrektur, erstellt das Toolkit ein Backup und ändert ausschliesslich die abweichenden äusseren Segmentseiten. Danach wird nur die betroffene Stallzaunvorschau neu aufgebaut. Sind noch Preview-Änderungen ungespeichert, bricht die Korrektur ab: Speichere sie zuerst oder verwirf sie mit **Reload XML Data** und starte **Validate Data** erneut.

## Dependencies aktualisieren

Mit **Update Dependencies** gleicht das Toolkit die in `placeables.xml` und der benachbarten `vehicles.xml` verwendeten externen Mods mit der `modDesc.xml` ab.

Es ergänzt fehlende Abhängigkeiten und entfernt Duplikate sowie die eigene Map-Mod-ID. Unbekannte bestehende Einträge bleiben konservativ erhalten. Eine Dependency wird nach dem Löschen eines Mod-Placeables nur entfernt, wenn weder ein anderes Placeable noch ein Fahrzeug sie benötigt.

## Nach einer Reparatur

1. Speichere die Map, falls der Scenegraph geändert wurde.
2. Führe **Reload XML Data** aus.
3. Starte **Validate Data** erneut.
4. Prüfe, ob die ursprüngliche Meldung verschwunden ist und keine neue Inkonsistenz entstanden ist.
5. Kontrolliere XML, `modDesc.xml` und Map-I3D mit Git.

![Getrennte Validierung und bestätigungspflichtige Reparatur eines Preplaced-Eintrags.](../images/06PreplacedRepair.jpg)

*Getrennte Validierung und bestätigungspflichtige Reparatur eines Preplaced-Eintrags.*
