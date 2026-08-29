# Zäune bearbeiten

Dieser Workflow beschreibt das Erstellen, Positionieren und strukturelle Bearbeiten normaler Zäune und Stallzäune.

[Zur Workflow-Übersicht](../Workflows.md)

## Neuen Zaun erstellen

1. Öffne den Reiter **Fence**.
2. Wähle **Insert New Fence**.
3. Warte, bis der Fortschrittsdialog den Fence-Katalog aus Basegame, Map und entpackten Mods geladen hat.
4. Wähle eine Fence-Definition.
5. Das Toolkit erstellt einen neuen Zaun mit einem ersten Segment in der `panel#length` der gewählten Fence-Definition am Kamera-/Terrain-Spawnpunkt.
6. Der Endpunkt des ersten Panels wird automatisch ausgewählt. Du kannst seine Länge deshalb direkt mit dem Transform-Gizmo ändern.

Abbrechen oder Schliessen des Auswahldialogs verändert weder XML noch Vorschauen.

## Zaun oder Abschnitt positionieren

Du kannst je nach Auswahl unterschiedliche Bereiche verschieben und um die Y-Achse drehen:

| Auswahl | Wirkung |
|---|---|
| Fence-Root | Verschiebt oder dreht den vollständigen normalen Zaun. |
| `fenceSeries_###` | Verschiebt oder dreht nur den ausgewählten zusammenhängenden Zaunabschnitt. |
| Fencepoint | Verschiebt den zugeordneten Start-, Joint- oder Endpunkt. |
| Gate | Verschiebt die vollständige starre Gate-Einheit innerhalb der erlaubten Struktur. |

Skalierung und X-/Z-Neigungen sind nicht zulässig und werden zurückgesetzt. Stallzäune folgen grundsätzlich ihrem Stall; nur die freigegebenen Punkte und Gates sind bearbeitbar.

Die Vorschaugeometrie aktualisiert sich nach einem stabilen Transform automatisch. Mit **Update Fence Preview** kannst Du die Übernahme der aktuellen Punktpositionen ausdrücklich auslösen. Die XML bleibt dabei unverändert.

## Segmente und Abschnitte bearbeiten

| Aktion | Verwendung |
|---|---|
| **Insert New Fence Section** | Fügt dem ausgewählten normalen Zaun am aktuellen Spawnpunkt einen unabhängigen Abschnitt in der Panel-Länge seiner Fence-Definition hinzu und wählt dessen Endpunkt aus. |
| **Insert Segment at Point** | Teilt den Zaun am ausgewählten bearbeitbaren Punkt. Ist ein Gate ausgewählt, wird das normale Panel hinter dem Gate, ersatzweise davor geteilt; das Gate selbst bleibt unverändert. |
| **Reverse Fence Section** | Kehrt Start und Ende eines eindeutig gerichteten normalen Abschnitts um. |
| **Open/Close Fence at Point** | Öffnet eine geschlossene Serie an einem Joint zunächst nur in der Vorschau oder schliesst eine unveränderte temporäre Öffnung wieder. |
| **Delete Segment at Point** | Löscht oder verschmilzt das eindeutig ausgewählte Segment, Gate oder den vollständigen Abschnitt. Liegt am verbleibenden Rand ein Gate, wird dessen starre Einheit mitsamt einer eindeutigen inneren Verbindung verschoben und danach als vollständiges `gate_###` ausgewählt. |

Vor strukturellen Änderungen speichert das Toolkit vorhandene Änderungen desselben Zauns automatisch über den gesicherten XML-Pfad.

## Gate einfügen

1. Wähle einen geeigneten Fencepoint.
2. Wähle **Insert Gate at Point**.
3. Warte, bis der Fortschrittsdialog die für diesen Zaun kompatiblen Gate-Quellen geladen hat.
4. Wähle ein Gate aus dem angebotenen Katalog.
5. Kontrolliere Breite, Herkunft und Vorschau des Gates.
6. Bestätige mit **Insert**.

Das Segment muss mindestens so lang wie die feste Gate-Breite sein. Ein Gate des aktuellen Fence-Designs wird direkt eingefügt. Ein fremdes Gate wird als eigenes Einsegment-Fence-Placeable angelegt; benötigte Mod-Abhängigkeiten werden ergänzt. Stallzäune bieten nur Gates ihrer eigenen Fence-Definition an.

Nach erfolgreichem Einfügen wird `gate_###` im Toolkit-Baum und im Scenegraph ausgewählt.

## Abschnitte verbinden und schliessen

Ein bewegter Endpunkt kann innerhalb von 0,5 m horizontal auf genau einen eindeutig passenden Startpunkt einrasten. Die Zielhöhe wird vollständig übernommen. Zulässig ist ausschliesslich eine eindeutige `end → start`-Verbindung; mehrdeutige Verzweigungen oder reine `start/start`- beziehungsweise `end/end`-Berührungen bleiben getrennt.

Das Einrasten ändert zunächst nur die Vorschau. Speichere danach mit **Save Selected Changes** oder **Save All Changes**, damit die Verbindung dauerhaft in die XML übernommen wird.

Gehören die beiden gerichteten Randpunkte zu zwei normalen Fence-Placeables desselben Zaun-Designs, werden beim Speichern auch die Placeable-Einträge zusammengeführt. Das Placeable mit mehr Segmenten bleibt erhalten; bei gleicher Segmentanzahl entscheiden mehr Gates und danach die `end`-Seite. Die Segmente des kleineren Placeables werden passend zur gerichteten Verbindung vorangestellt oder angehängt; danach werden dessen XML-Eintrag und temporäre Vorschau entfernt.

Speichere andere offene Placeable-, Metadaten- oder unabhängige Fence-Änderungen vor diesem Vorgang separat. Andere Zaun-Designs, mehrdeutige Kandidaten sowie `start/start`- oder `end/end`-Berührungen bleiben getrennt.

## Änderungen speichern

1. Kontrolliere die sichtbare Zaungeometrie.
2. Verwende bei Bedarf **Update Fence Preview**.
3. Wähle **Save Selected Changes** für den ausgewählten Zaun oder Abschnitt.
4. Verwende **Save All Changes**, wenn mehrere Zäune bearbeitet wurden.
5. Kontrolliere Statuszeile, GE-Konsole und Git-Diff.

## Wichtige Schutzmechanismen

- Gate-Breite, interne Gate-Anschlüsse und Skalierung werden geschützt.
- Unzulässige Transforms werden auf den letzten gültigen Vorschauzustand zurückgesetzt.
- Stallzaun-Terrainanpassung allein erzeugt keine XML-Änderung.
- Andere Vorschauen und deren ungespeicherte Änderungen bleiben bei gezielten Strukturaktionen erhalten.
- Das letzte Element eines normalen temporären Fence-Placeables kann dessen vollständige Löschung auslösen; echte Preplaced- und Stall-Placeables werden dadurch nicht automatisch vollständig gelöscht.

<!-- SCREENSHOT
Datei: ../images/WorkflowEditFencePoints.png
Motiv: Geöffneter Zaunabschnitt im Toolkit-Baum mit ausgewähltem normalem Fencepoint und sichtbarem Transform-Gizmo in der 3D-Ansicht.
Bildunterschrift: Bearbeitung eines Fencepoints innerhalb eines Zaunabschnitts.
-->

<!-- SCREENSHOT
Datei: ../images/WorkflowInsertFenceGate.png
Motiv: Gate-Auswahldialog mit Textzeilen und Storebildvorschau; keine künstliche Fehler- oder LOCKED-Konstellation verwenden.
Bildunterschrift: Auswahl eines Gates für den markierten Fencepoint.
-->
