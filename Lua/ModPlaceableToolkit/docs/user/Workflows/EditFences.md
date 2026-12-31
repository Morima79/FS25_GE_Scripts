# Zäune bearbeiten

[English](../en/Workflows/EditFences.md)

Dieser Workflow beschreibt das Erstellen, Positionieren und strukturelle Bearbeiten normaler Zäune und Stallzäune.

[Zur Workflow-Übersicht](../Workflows.md)

## Neuen Zaun erstellen

1. Richte die GE-Ansicht auf die Stelle, an der der neue Zaun beginnen soll. Das Toolkit bestimmt den Startpunkt aus Kamera und Terrain.
2. Öffne den Reiter **Fence** und wähle **Insert New Fence**.
3. Warte auf den Katalog und wähle ein Design aus Basegame, Map oder Mods. Bei ZIPs liest der Katalog die Store-Einträge der `modDesc.xml`.
4. Bestätige die Auswahl. Das erste Segment hat die Panel-Länge des gewählten Designs. Das Toolkit schreibt den neuen Eintrag mit Backup und wählt dessen Endpunkt aus.
5. Verschiebe den Endpunkt mit dem Transform-Gizmo auf die gewünschte Position und speichere diese Änderung mit **Save Selected Changes**.

Abbrechen oder Schliessen des Auswahldialogs verändert weder XML noch Vorschauen.

## Modellkoordinaten kopieren

1. Öffne **Fence** und wähle im Baum oder Scenegraph einen Zaunpunkt oder ein Gate. Bei geringer Fensterhöhe öffnest Du die Felder über **Coordinates**. **Editing** führt zu den Werkzeugen zurück. Bei ausreichender Höhe sind beide Bereiche gleichzeitig sichtbar.
2. Warte nach dem Verschieben auf die automatische Vorschau. **Model position / gate start** zeigt den gewählten Punkt oder den Anfang des Gates. Bei einem Gate steht das zweite Ende unter **Gate end**.
3. Klicke in **XYZ** für den gesamten Vektor oder in **X**, **Y** oder **Z** für einen Einzelwert. Kopiere mit **Strg+A** und **Strg+C**. Das funktioniert auch bei längeren Werten, die nur teilweise ins Feld passen.

Die Werte stammen aus dem aktuellen Modell und können bereits ungespeicherte Änderungen enthalten. Bei Stallzäunen kann die Höhe von der Geländeprojektion abweichen. Die Felder dienen nur zum Kopieren. Positionen änderst Du weiterhin im GE.

## Zaun oder Abschnitt positionieren

Klappe den Zaun und den gewünschten Abschnitt im Toolkit-Baum auf. Mit **Jump to** und **Jump Fence Points** springt der Editor bei Auswahl eines Kontrollpunkts zu dessen Position. Je nach Auswahl kannst Du einen ganzen Zaun, einen Abschnitt oder einen Punkt bearbeiten.

| Auswahl | Wirkung |
|---|---|
| Fence-Root | Verschiebt oder dreht den vollständigen normalen Zaun. |
| `fenceSeries_###` | Verschiebt oder dreht nur den ausgewählten zusammenhängenden Zaunabschnitt. |
| Fencepoint | Verschiebt den zugeordneten Start-, Joint- oder Endpunkt. |
| Gate | Verschiebt die vollständige starre Gate-Einheit innerhalb der erlaubten Struktur. |

Skalierung und X-/Z-Neigungen sind nicht zulässig und werden zurückgesetzt. Stallzäune folgen grundsätzlich ihrem Stall; nur die freigegebenen Punkte und Gates sind bearbeitbar.

Die Vorschaugeometrie aktualisiert sich nach einem stabilen Transform automatisch. Mit **Update Fence Preview** kannst Du die Übernahme der aktuellen Punktpositionen ausdrücklich auslösen. Die XML bleibt dabei unverändert.

![Bearbeitung eines Fencepoints innerhalb eines Zaunabschnitts.](../images/05FencePointSelection.jpg)

*Bearbeitung eines Fencepoints innerhalb eines Zaunabschnitts.*

Bei schrägen Toren und Bodenberührung hilft [Gelände prüfen und unter einem Objekt einebnen](ValidateAndRepairData.md#gelände-prüfen-und-unter-einem-objekt-einebnen).

## Panellänge automatisch anpassen

Im Reiter **Zaun** ist **Panellänge automatisch anpassen** für jede Karte zunächst eingeschaltet. Verschiebe einen einzelnen Zaunpunkt und lasse ihn kurz stehen. Ist die Länge zwischen zwei zulässigen Werten, rastet das freie Ende entlang des Segments auf den näheren Wert ein. Die Statuszeile zeigt Länge und Änderung. Die Höhe folgt dem Gelände. Erst das Speichern schreibt die neue Position in die XML.

Fehlt `maxScale` in der Zaun-XML, sind nur ganze Panels der vorgegebenen Länge möglich. Bei skalierbaren Zäunen wird nur das letzte Panel angepasst. Bei 2 m Grundlänge und einem maximalen Skalierungsfaktor von 1,2 darf es 1,60 bis 2,40 m lang sein. Ein 2,70 m langes Segment wird auf 2,40 m verkürzt. Bei 3,20 m wächst es auf 3,60 m. Entscheidend ist die horizontale Länge. Bei gleichem Abstand wird die kürzere Länge gewählt.

Überschreitet ein Segment die maximale Länge seiner Panels um höchstens 0,5 mm, bleibt der Zaunpunkt stehen und **Daten prüfen** meldet keine Lücke. Für den Beginn eines weiteren Panels gilt die genaue Mindestlänge aus der XML. Nur bei einer nötigen Verlängerung rundet das Toolkit das Korrekturziel auf einen sicheren Millimeter auf.

Bei mehr als 65 536 Panels in einem einzelnen Segment überspringt das Toolkit die Vorschaugeometrie dieses Segments. Prüfe die Koordinaten und die Panellänge in der XML.

Start- und Endpunkte können einrasten. An einem gemeinsamen Punkt müssen beide Nachbarsegmente passen. Falls nötig, verschiebt das Toolkit stattdessen das freie Gegenende. Ist keine der vorgeschlagenen Positionen geeignet, bleibt der gezogene Punkt stehen. Tore, feste Stallanker, ganze Abschnitte und das Verbinden von Abschnittsenden haben Vorrang. Für eine freie Platzierung kannst Du die Option ausschalten. [Daten prüfen](ValidateAndRepairData.md) findet Lücken auch bei ausgeschalteter Option.

## Segmente und Abschnitte bearbeiten

| Aktion | Verwendung |
|---|---|
| **Insert New Fence Section** | Fügt dem ausgewählten normalen Zaun am aktuellen Spawnpunkt einen unabhängigen Abschnitt in der Panel-Länge seiner Fence-Definition hinzu und wählt dessen Endpunkt aus. |
| **Insert Segment at Point** | Teilt den Zaun am ausgewählten bearbeitbaren Punkt. Ist ein Gate ausgewählt, wird das normale Panel hinter dem Gate, ersatzweise davor geteilt; das Gate selbst bleibt unverändert. |
| **Reverse Fence Section** | Kehrt Start und Ende eines eindeutig gerichteten normalen Abschnitts um. |
| **Open/Close Fence at Point** | Öffnet eine geschlossene Serie an einem Joint zunächst nur in der Vorschau oder schliesst eine unveränderte temporäre Öffnung wieder. |
| **Delete Segment at Point** | Löscht oder verschmilzt das eindeutig ausgewählte Segment, Gate oder den vollständigen Abschnitt. Liegt am verbleibenden Rand ein Gate, wird dessen starre Einheit mitsamt einer eindeutigen inneren Verbindung verschoben und danach als vollständiges `gate_###` ausgewählt. |

Einfügen, Umkehren und partielles Löschen sichern nötige offene Änderungen desselben Zauns vor der Strukturaktion. **Open/Close Fence at Point** bearbeitet die temporäre Öffnung zunächst in der Vorschau. Nach dem Öffnen kannst Du die beiden Enden auseinanderziehen und anschliessend speichern.

## Gate einfügen

1. Wähle einen geeigneten Fencepoint.
2. Wähle **Insert Gate at Point**.
3. Warte, bis der Fortschrittsdialog die für diesen Zaun kompatiblen Gate-Quellen geladen hat.
4. Wähle ein Gate aus dem angebotenen Katalog.
5. Prüfe Breite und Herkunft in der Liste. Ist ein Storebild vorhanden, wird es im GE-Ansichtsfenster angezeigt.
6. Bestätige mit **Insert**.
7. Kontrolliere den Anschluss. Bei aktiver automatischer Panellängenanpassung verschiebt das Toolkit bei Bedarf den gegenüberliegenden Zaunpunkt des Reststücks. Torposition und Torbreite bleiben erhalten. Ist der Punkt gesperrt, der Anschluss mehrdeutig oder keine passende Länge für beide Nachbarsegmente möglich, bleibt der Punkt stehen. Führe dann **Daten prüfen** aus und kontrolliere bei `FENCE_PANEL_GAP` die vorgeschlagene Korrektur.

Das Segment muss mindestens so lang wie die feste Gate-Breite sein. Ein Gate des aktuellen Fence-Designs wird direkt eingefügt. Ein fremdes Gate wird als eigenes Einsegment-Fence-Placeable angelegt; benötigte Mod-Abhängigkeiten werden ergänzt. Stallzäune bieten nur Gates ihrer eigenen Fence-Definition an.

Nach erfolgreichem Einfügen wird `gate_###` im Toolkit-Baum und im Scenegraph ausgewählt.

![Auswahl eines Gates für den markierten Fencepoint.](../images/04GateCatalog.jpg)

*Auswahl eines Gates für den markierten Fencepoint.*

![Eingefügtes Tor im Toolkit-Baum mit den Koordinaten beider Torenden und der GE-Vorschau](../images/15InsertedGate.jpg)

## Stallzaun bearbeiten

Klappe den Stall im Toolkit-Baum auf und wähle einen freigegebenen Zaunpunkt oder ein vollständiges Gate. Randpunkte, die an die Stallgeometrie gebunden sind, erscheinen als `[LOCKED]`. Der Gate-Katalog bietet für Stallzäune nur Gates der aktuellen Zaun-Definition an. Verschiebst oder drehst Du den Stall als Ganzes, folgt ihm die Zaunvorschau. Bei einem echten Preplaced-Stall speicherst Du die Position des Stalls in der Map-I3D und die freigegebenen Zaunpunktänderungen über das Toolkit.

## Abschnitte verbinden und schliessen

Ein bewegter Endpunkt kann innerhalb von 0,5 m horizontal auf genau einen eindeutig passenden Startpunkt einrasten. Die Zielhöhe wird vollständig übernommen. Zulässig ist ausschliesslich eine eindeutige `end → start`-Verbindung; mehrdeutige Verzweigungen oder reine `start/start`- beziehungsweise `end/end`-Berührungen bleiben getrennt.

Das Einrasten ändert zunächst nur die Vorschau. Speichere danach mit **Save Selected Changes** oder **Save All Changes**, damit die Verbindung dauerhaft in die XML übernommen wird.

Gehören die beiden gerichteten Randpunkte zu zwei normalen Fence-Placeables desselben Zaun-Designs, werden beim Speichern auch die Placeable-Einträge zusammengeführt. Das Placeable mit mehr Segmenten bleibt erhalten; bei gleicher Segmentanzahl entscheiden mehr Gates und danach die `end`-Seite. Die Segmente des kleineren Placeables werden passend zur gerichteten Verbindung vorangestellt oder angehängt; danach werden dessen XML-Eintrag und temporäre Vorschau entfernt.

Speichere andere offene Placeable-, Metadaten- oder unabhängige Fence-Änderungen vor diesem Vorgang separat. Andere Zaun-Designs, mehrdeutige Kandidaten sowie `start/start`- oder `end/end`-Berührungen bleiben getrennt.

## Änderungen speichern

1. Kontrolliere die sichtbare Zaungeometrie.
2. Verwende bei Bedarf **Update Fence Preview**.
3. Wähle **Save Selected Changes**. Ein ausgewählter Abschnitt oder Fencepoint bestimmt den zugehörigen Zaun für den Speichervorgang.
4. Verwende **Save All Changes**, wenn mehrere Zäune bearbeitet wurden.
5. Kontrolliere Statuszeile, GE-Konsole und Git-Diff.

Beim Speichern einer Zaunänderung ordnet das Toolkit die XML-Segmente des bearbeiteten Zauns in Laufrichtung. Getrennte Abschnitte bleiben getrennt. Die Segmentattribute stehen in der Reihenfolge `id`, `start`, `end`, danach folgen weitere Attribute alphabetisch.

## Wichtige Schutzmechanismen

- Gate-Breite, interne Gate-Anschlüsse und Skalierung werden geschützt.
- Unzulässige Transforms werden auf den letzten gültigen Vorschauzustand zurückgesetzt.
- Stallzaun-Terrainanpassung allein erzeugt keine XML-Änderung.
- Andere Vorschauen und deren ungespeicherte Änderungen bleiben bei gezielten Strukturaktionen erhalten.
- Das letzte Element eines normalen temporären Fence-Placeables kann dessen vollständige Löschung auslösen; echte Preplaced- und Stall-Placeables werden dadurch nicht automatisch vollständig gelöscht.
