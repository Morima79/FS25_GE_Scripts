# Placeable in Preplaced konvertieren

[English](../en/Workflows/ConvertPlaceable.md)

Dieser Workflow wandelt ein vorhandenes normales Basegame- oder Map-Placeable in ein echtes Preplaced-Objekt der Map-I3D um.

[Zur Workflow-Übersicht](../Workflows.md)

## Geeignete und ausgeschlossene Objekte

Konvertiert werden können:

- einfache Basegame-Placeables,
- einfache Map-Placeables,
- Basegame- oder Map-Ställe mit `husbandryFence`.

Nicht unterstützt werden:

- Mod-Placeables,
- normale Zäune,
- Reisfelder,
- Einträge mit fehlender, doppelter oder mehrdeutiger Identität.

## Konvertierung ausführen

1. Wähle das gewünschte Placeable im Toolkit-Baum.
2. Positioniere und rotiere bei Bedarf seine geladene Vorschau.
3. Wähle **Convert Placeable**.
4. Prüfe die Sicherheitsabfrage und bestätige die Konvertierung.
5. Kontrolliere das neu erstellte `preplaced_*`-Objekt im Scenegraph.
6. Speichere die Map im GIANTS Editor.

Ist keine Vorschau geladen, verwendet das Toolkit den Transform aus der `placeables.xml`.

## Ausgeführte Änderungen

Das Toolkit erstellt bei Bedarf die Transformgroup `preplacedPlaceables` und legt darin ein referenziertes echtes Preplaced-Objekt an.

Am vorhandenen XML-Eintrag werden atomar:

- `modName`, `filename`, `position` und `rotation` entfernt,
- `isPreplaced="true"` gesetzt,
- bei Bedarf eine `uniqueId` ergänzt oder ihr sprechendes Präfix angepasst.

Der abschliessende 32-stellige Hash einer generierten ID bleibt als stabile Identität erhalten. Benutzerdefinierte IDs werden nicht umbenannt. Unterstützte Metadaten, vorhandene Sub-Elemente und unbekannte Attribute bleiben erhalten.

Bei einem Stall wird dessen `husbandryFence` nach der Konvertierung unter dem neuen Preplaced-Stall wieder aufgebaut.

## Ergebnis kontrollieren

- Der XML-Eintrag enthält `isPreplaced="true"` und keinen normalen Transform mehr.
- Scenegraph-Node und XML-Eintrag besitzen dieselbe `uniqueId`.
- Das Objekt steht unter `preplacedPlaceables`.
- Bei Basegame-Objekten beginnt das Attribut `xmlFilename` am neuen Knoten mit `$data/`. Bei älteren Konvertierungen mit `data/` sucht das Spiel im Kartenordner. Prüfe bei betroffenen Objekten zuerst die Herkunft und ergänze das `$` nur für Grundspielpfade. Bereits vorhandene Knoten bleiben unverändert.
- Ein vorhandener Stallzaun wurde wieder geladen.
- Die Map wurde gespeichert und das Objekt bleibt nach erneutem Öffnen erhalten.

> Ohne Speichern der Map-I3D geht das neu erstellte Preplaced-Objekt verloren, obwohl die `placeables.xml` bereits konvertiert wurde.

![Die konvertierte Pumpe «South pump» erscheint in der Gruppe «Water supply» als PREPLACED READY.](../images/10ConvertedPlaceable.jpg)

*Die konvertierte Pumpe «South pump» erscheint in der Gruppe «Water supply» als PREPLACED READY.*
