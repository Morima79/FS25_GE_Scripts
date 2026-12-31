# Technische Spezifikation – Zaunbearbeitung

Stand der Quellprüfung 2026-12-20 auf `5575265`

Diese Spezifikation beschreibt das verbindliche Modell für normale `newFence`-Zäune und `husbandryFence`-Stallzäune. Allgemeine Toolkit-Architektur und XML-Transaktionen stehen in [TechnicalSpecification.md](TechnicalSpecification.md); aktuelle Schutzregeln und bewusste Grenzen in [Restrictions.md](Restrictions.md).

Die [Release-Abnahme T77–T87](Archive/ManualTestChecklist_T77-T87.md) dokumentiert die GE-Prüfungen der früheren Ausgabe 1.0.0 vom 19. Dezember 2026. Die Migration vom früheren Punktmodell und die GE-Zwischenstände aus August 2026 stehen in der [Zaunmodell-Historie](Archive/FenceModelHistory.md).

Räumliche Übereinstimmung ist nur ein Kandidat für eine Verbindung. Erst eine reziprok eindeutige gerichtete Beziehung `end → start` begründet einen gemeinsamen logischen Joint.

## Source-verifizierte Implementierungsparameter

| Zweck | Implementierter Wert |
| --- | --- |
| Topologische Punktübereinstimmung | je Achse kleiner als `0,01 m` |
| Modell-/Ausgangswertvergleich | je Achse kleiner als `0,001 m` |
| Ungültige Gate-Breitenabweichung | grösser oder gleich `0,002 m` |
| Automatisches Einschnappen | euklidischer Abstand in X/Z höchstens `0,5 m`; Y wird ignoriert |
| Automatische Aktualisierung | nach 6 aufeinanderfolgenden stabilen Frames |
| Horizontale Nullsegmentgrenze | Länge kleiner oder gleich `0,0001 m` |

Die XML-Validierung prüft, ob Segmentkoordinaten vorhanden und numerisch gültig sind. Sie fordert weder eine fortlaufende Segmentreihenfolge noch eine lückenlose Kette; mehrere getrennte oder ungeordnet gespeicherte Läufe bleiben gültige Eingabe für die Topologieermittlung.

## Kataloge und Erzeugung

`Insert New Fence` liest Basegame-, Map- und extrahierte Mod-Zäune in einen gemeinsamen Katalog. Fence- und Gate-Scan verwenden denselben generischen Fortschritts-Task wie der Vorschauaufbau; erst nach dessen Abschluss erscheint der jeweilige Choice-Dialog. Jede Zeile nennt Herkunft, lokalisierten Anzeigenamen und kurzen XML-Dateinamen. Der Dialog verwendet dieselbe native PNG-/DDS-Storebildvorschau wie der Gate-Katalog. Erst die bestätigte Auswahl startet den atomaren Creator-Pfad; Abbruch oder Schliessen verändert weder XML noch Vorschauen.

Ein neuer Fence-Katalog-Eintrag erzeugt ein eigenständiges Fence-Placeable mit genau einem Standardsegment am Kamera-/Terrain-Spawnpunkt. Seine Länge stammt aus der ersten normalen `panels.panel(0)#length` der Fence-XML. Backup, Konfliktschutz, `uniqueId`, Dependency-Abgleich, Preview-Neuaufbau und Auswahl folgen den übrigen Creator-Aktionen. Wird beim allgemeinen Add-Workflow eine Fence-Definition gewählt, gilt derselbe Fence-Erstellungspfad. `Insert New Fence Section` bleibt davon getrennt und ergänzt ausschliesslich den bereits ausgewählten normalen Zaun, verwendet aber dieselbe Panel-Metadatenauflösung.

Der Gate-Katalog berücksichtigt das aktuell ausgewählte Fence-Design, Basegame- und Map-StoreItems, Map-Dateien, bereits verwendete Fence-Placeables sowie den konfigurierten Mod-Ordner für ZIPs und entpackte Mods. `parentFile`-Ketten und `attributes.set` werden bei Store-Name und Store-Icon ausgewertet. Basegame-`$l10n_...`-Namen werden aus den kompakten Spiel-Lokalisierungseinträgen gelesen, weil die Editor-I18N diese Schlüssel nicht zuverlässig enthält.

Katalogzeilen enthalten Herkunft, Gate-ID, Breite, Anzeigename und kurzen XML-Dateinamen. Der Choice-Dialog reserviert 560 Pixel Listenhöhe; der Icon-Hinweis steht oberhalb der vollbreiten Liste. Storebilder werden quadratisch mit der nativen FS25-Breite von 512 Pixeln gezeichnet. Weisser Hintergrund und dunkler Rahmen verwenden neutrale einfarbige Overlays aus einer mit dem Editor gelieferten RGBA-Textur.

Relative Icon-Pfade werden gegen die XML aufgelöst, in der sie definiert sind. Fehlt zu einer Basegame-PNG die Quelldatei, darf die installierte DDS-Datei desselben Namens verwendet werden. Map- und Mod-Dateien benötigen keine zusätzliche PNG. Ungültige oder nicht verfügbare Icons unterdrücken nur die Bildvorschau; die vollständige Textzeile bleibt auswählbar. Die Vorschau wird beim Listenwechsel und beim Schliessen entfernt. Da der Katalog nicht-modal ist, wird vor dem Bestätigen geprüft, ob die Scenegraph-Auswahl unverändert geblieben ist.

## Begriffe

### Segment

Ein Segment ist ein einzelner XML-Eintrag mit `start`, `end` und `id`. Ein Gate ist ebenfalls ein Segment, besitzt aber zusätzliche Regeln für starre Bewegung, Breite, Neigung und Skalierung.

### Segmentseite

Jedes Segment besitzt genau zwei gerichtete Seiten:

- `start`
- `end`

Die Seite bleibt auch dann erhalten, wenn ihre Koordinaten mit anderen Segmentseiten übereinstimmen.

### Räumlicher Kontakt

Zwei oder mehr Segmentseiten bilden einen räumlichen Kontakt, wenn ihre Positionen innerhalb der Topologietoleranz liegen. Der bestehende Richtwert von `1 cm` dient nur zur Erkennung möglicher Kontakte. XML-Konfliktprüfung und Speicherung bleiben davon getrennt und verwenden weiterhin die gespeicherten Originalwerte beziehungsweise die vorhandene Millimeterpräzision.

Ein räumlicher Kontakt erzeugt nicht automatisch einen gemeinsamen Kontrollpunkt.

### Zaunabschnitt

Ein Zaunabschnitt ist eine gerichtete, zusammenhängende Serie von Segmenten. Intern trägt jeder Zaunabschnitt die Kennung `fenceSeries_###`. Jedes Segment gehört innerhalb einer Zaunvorschau genau einem Zaunabschnitt.

Ein Zaunabschnitt besitzt:

- einen eigenen Preview-Root,
- eigene Start-, Joint-, Gate- und Endpunkte,
- eine eigene Auswahl im Toolkit-Tree,
- eine unabhängige Ganzzugbewegung,
- eine klar begrenzte Menge zugeordneter XML-Segmentseiten.

### Geschlossener Zaunabschnitt

Ein geschlossener Zaunabschnitt ist eine eindeutige gerichtete Serie, bei der auch die `end`-Seite des letzten Segments reziprok eindeutig mit der `start`-Seite des ersten Segments verbunden ist. Er besitzt deshalb im unveränderten Zustand keinen natürlichen Start- oder Endpunkt, sondern ausschliesslich Joints.

Ein geschlossener Zaunabschnitt ist ein gültiger und ausdrücklich unterstützter Zustand. Das Toolkit darf keinen willkürlichen Spalt erzeugen und die geschlossene Geometrie nicht automatisch in mehrere Zaunabschnitte zerlegen.

### Joint

Ein Joint ist ausschliesslich eine eindeutige Verbindung innerhalb desselben Zaunabschnitts. Er verbindet genau eine `end`-Seite mit genau einer `start`-Seite.

Ein Joint darf beide zugehörigen XML-Seiten gemeinsam bewegen und atomar speichern. Er darf niemals Segmentseiten eines anderen Zaunabschnitts mitziehen.

### Berührung und Verzweigung

Eine Berührung liegt vor, wenn unabhängige Zaunabschnitte dieselbe Position verwenden. Dazu gehören insbesondere:

- `start/start`,
- `end/end`,
- ein `start` oder `end` auf einem fremden Segment,
- drei oder mehr Segmentseiten an derselben Position.

Jede beteiligte Seite eines Zaunabschnitts behält ihren eigenen Kontrollpunkt. Die Punkte dürfen dieselben Koordinaten besitzen, bleiben aber unabhängig auswählbar und bewegbar.

### Überlagerung

Eine Überlagerung liegt vor, wenn sich Teile von mindestens zwei Zaunabschnitten dieselbe Strecke teilen. Eine Überlagerung ändert weder die Zuordnung zu den Zaunabschnitten noch die XML-Struktur. Sie beeinflusst nur Diagnose, Darstellung und Auswahlhilfe.

## Grundregeln

1. Räumliche Koordinaten allein dürfen Segmentseiten nicht verschmelzen.
2. Nur eine eindeutige gerichtete `end → start`-Beziehung darf Segmente automatisch demselben Zaunabschnitt zuordnen.
3. `start/start` und `end/end` markieren immer die Grenzen zwischen Zaunabschnitten.
4. Bei einer mehrdeutigen Verzweigung endet jeder beteiligte Zaunabschnitt an seinem eigenen Kontrollpunkt.
5. Ein Kontrollpunkt gehört genau einem Zaunabschnitt.
6. Ein Kontrollpunkt verändert ausschliesslich die XML-Seite oder die beiden Joint-Seiten seines eigenen Zaunabschnitts.
7. Zwei deckungsgleiche Kontrollpunkte dürfen unabhängig voneinander verschoben werden.
8. Ein Zaunabschnitt kann als Ganzes verschoben werden, ohne andere Zaunabschnitte desselben Placeables zu verändern.
9. Ein Gate bleibt eine starre Einheit. Die Zuordnung zu einem Zaunabschnitt darf seine Breiten-, Neigungs- und Skalierungsschutzregeln nicht abschwächen.
10. Eine Zusammenführung ist nur als begrenzte Speicherfolge eines aktuell verschobenen Randpunkts zulässig; ein globaler Scan räumlich naher Lücken ist ausgeschlossen.
11. Ein geschlossener Zaunabschnitt bleibt geschlossen, bis der Benutzer einen konkreten Joint ausdrücklich zum Öffnen auswählt und eine der getrennten Segmentseiten tatsächlich verschiebt.

## Ermittlung der Zaunabschnitte

### 1. Segmente und Originalseiten erfassen

Für jedes Segment werden folgende Daten unverändert erfasst:

- XML-Segmentindex,
- Segment-ID,
- originale `start`-Position,
- originale `end`-Position,
- Segmentklasse wie normales Zaunsegment oder Gate.

Die XML-Reihenfolge allein ist keine verlässliche Aussage über die Topologie.

### 2. Überlagerte Gates vorab erkennen

Ein Gate, dessen beide Endpunkte auf demselben fremden normalen Segment liegen, wird als eigener überlagerter Zaunabschnitt behandelt. Seine Endpunkte nehmen nicht an der automatischen Verbindungssuche des Trägersegments teil.

Dadurch kann beispielsweise das normale `end → start`-Joint unter einem kleinen überlagerten Gate erhalten bleiben, ohne das Gate mit diesem Joint zu verschmelzen.

### 3. Gerichtete Verbindungskandidaten bilden

Eine automatische Verbindung kommt nur zwischen einer `end`-Seite und einer `start`-Seite innerhalb der Topologietoleranz infrage.

Eine Verbindung ist eindeutig, wenn:

- die `end`-Seite genau einen passenden `start`-Kandidaten besitzt,
- die `start`-Seite genau einen passenden `end`-Kandidaten besitzt,
- keine Seite bereits einem anderen automatischen Joint zugeordnet ist,
- kein erkannter Überlagerungs- oder Gate-Sonderfall dagegen spricht.

Nur dann werden beide Segmente demselben Zaunabschnitt zugeordnet und erhalten einen gemeinsamen Joint.

### 4. Grenzen beibehalten

In allen anderen Fällen bleiben die Segmentseiten getrennt. Dies gilt auch dann, wenn ihre Koordinaten exakt identisch sind.

Beispiele:

- zwei `start`-Seiten: zwei Zaunabschnitte und zwei Startpunkte,
- zwei `end`-Seiten: zwei Zaunabschnitte und zwei Endpunkte,
- eine `end`-Seite mit zwei möglichen `start`-Seiten: drei getrennte Grenzpunkte,
- ein Gate-Endpunkt auf einem fremden Zaunabschnitt: unabhängige Punkte,
- ungültige Koordinaten: sichtbarer gesperrter Diagnosepunkt, aber keine erfundene Verbindung.

### 5. Maximale gerichtete Serien bilden

Aus den eindeutigen automatischen Joints werden maximale gerichtete Ketten gebildet. Jede Kette wird zu einem Zaunabschnitt. Nicht verbundene Einzelsegmente bilden jeweils einen eigenen Zaunabschnitt.

Die resultierende Reihenfolge ist eine reine Cache- und Darstellungsreihenfolge. Die XML-Segmentindizes bleiben unverändert.

## Kontrollpunkte

Jeder Zaunabschnitt erzeugt seine Kontrollpunkte unabhängig von allen anderen Zaunabschnitten:

- `start`: eine XML-`start`-Seite am Beginn des Zaunabschnitts,
- `joint`: eine eindeutige `end → start`-Verbindung innerhalb des Zaunabschnitts,
- `end`: eine XML-`end`-Seite am Ende des Zaunabschnitts,
- `gate`: die vollständige starre Gate-Einheit innerhalb oder als einziger Inhalt eines Zaunabschnitts,
- `locked`: nur bei ungültigen Daten oder ausdrücklich nicht unterstützten Transformationen.

Mehrere Kontrollpunkte dürfen dieselbe Weltposition besitzen. Sie werden nicht wegen der Koordinaten zusammengelegt oder gesperrt.

Beim Speichern gilt:

- ein Start- oder Endpunkt schreibt genau eine XML-Segmentseite,
- ein Joint schreibt genau zwei Seiten desselben Zaunabschnitts,
- ein Gate schreibt seine beiden eigenen Seiten und gegebenenfalls die eindeutig innerhalb desselben Zaunabschnitts angeschlossenen Nachbarseiten,
- keine Aktion schreibt eine nur räumlich berührende Seite eines anderen Zaunabschnitts.

## Geschlossenen Zaunabschnitt öffnen

Die Aktion `Open/Close Fence at Point` öffnet einen ausgewählten editierbaren normalen Joint eines geschlossenen Zaunabschnitts oder schliesst einen kompatiblen offenen Randpunkt. Ein Joint, an dem ein Gate beteiligt ist, bleibt wegen der starren Gate-Regeln zunächst vom Öffnen ausgeschlossen.

Die Aktion verändert die XML-Datei nicht sofort und erzeugt keinen automatischen Abstand. Stattdessen wird der ausgewählte Joint innerhalb der aktuellen Vorschau in zwei deckungsgleiche, aber unabhängig auswählbare Kontrollpunkte aufgeteilt:

- ein `end` für die `end`-Seite des vorhergehenden Segments,
- ein `start` für die `start`-Seite des nachfolgenden Segments.

Beide Punkte bleiben im Toolkit-Tree einzeln erreichbar. Bis zu einer tatsächlichen Bewegung bilden sie nur eine temporäre Öffnungsstelle der Vorschau. `Reload XML Data`, das Verwerfen der Vorschau oder das Schliessen des Toolkits stellt deshalb den unveränderten geschlossenen Zaunabschnitt wieder her.

Beim Speichern gelten folgende Regeln:

- Nur eine tatsächlich verschobene der beiden getrennten Segmentseiten wird geschrieben.
- Liegen `end` und `start` horizontal innerhalb der 0,5-m-Verbindungstoleranz, zeigt bereits die automatische Vorschau das exakte Einschnappen. Beim Speichern entsteht wieder ein gemeinsamer Joint; dies gilt auch für Start und Ende derselben offenen Serie.
- Rastet eine verschobene Seite eindeutig am ursprünglichen Gegenpunkt ein und bleiben keine XML-Punktänderungen am Zaun übrig, schliesst die Vorschau die betroffene Öffnung sofort. Die Auswahl folgt dem Joint. Ohne Bewegung bleibt die temporäre Öffnung erhalten.
- Liegen die beiden Seiten nach der Bewegung ausserhalb der horizontalen Verbindungstoleranz, erzeugt der anschliessende Speicher-Neuaufbau einen offenen Zaunabschnitt mit genau einem Start- und einem Endpunkt.
- Segment-IDs, XML-Indizes, unbekannte XML-Daten und alle unbeteiligten Segmentseiten bleiben unverändert.
- Backup, Konfliktschutz, begrenzte `movedPoints` und die Wiederherstellung der Auswahl in Scenegraph und Toolkit-Tree gelten unverändert.

Eine unveränderte temporäre Öffnung lässt sich mit derselben Aktion ohne XML-Schreibzugriff wieder schliessen. Für eine bereits dauerhaft offene Serie rastet der ausgewählte Randpunkt horizontal auf den reziprok eindeutigen Gegenpunkt ein; danach muss die Vorschauänderung gespeichert werden.

Die geschlossene Serie wird im Toolkit-Tree als `Zaunabs. ### (geschlossen)` gekennzeichnet. Nach dem Öffnen mit `Open/Close Fence at Point` müssen die beiden deckungsgleichen Punkte über den Tree eindeutig erreichbar bleiben, auch wenn sie im Viewport dieselbe Position besitzen.

## Ganzzugbewegung

Jeder Zaunabschnitt erhält unterhalb der Fence-Vorschau einen eigenen Root. Dieser liegt am Startpunkt des Abschnitts und übernimmt die Y-Richtung seines ersten Segments. Eine Transformation dieses Roots verschiebt beziehungsweise dreht nur die Segmente und Kontrollpunkte dieses Zaunabschnitts.

Erlaubt sind:

- Translation,
- Y-Rotation,
- die bestehenden automatischen Korrekturen unzulässiger X-/Z-Neigungen.

Skalierung bleibt unzulässig. Gate-Regeln bleiben erhalten.

Eine weiterhin angebotene Ganzzaunbewegung des übergeordneten Fence-Roots darf alle Zaunabschnitte gemeinsam bewegen. Sie ist von der neuen Ganzzugbewegung klar zu unterscheiden.

## Terrainprojektion und Geometrie

Die Preview-Geometrie wird aus den fachlichen Segmentseiten aufgebaut und auf die aktuelle Terrainhöhe projiziert. Segmentrahmen, Pole und Debug-Umrandungen verwenden die projizierten Zwischenpunkte; die XML-Koordinaten bleiben bis zum Speichern unverändert. Nach einer übernommenen Translation oder Y-Rotation des Stall-Parents werden zusätzlich alle Nicht-Gate-Kontrollpunkt-Nodes erneut auf Terrainhöhe gesetzt und ihre Scenegraph-Ausgangspositionen aktualisiert. Für diese Nicht-Gate-Punkte verwendet die XML weiterhin das Delta zur visuellen Ausgangsposition. Horizontale Segmente bis zur Nullsegmentgrenze werden nicht als belastbare Richtung verwendet.

Bei einer Stallbewegung werden beide Endpunkte eines gepaarten Gates gemeinsam aus den Koordinaten des Gate-Segments verschoben und um Y gedreht. Massgebend ist die tatsächliche Segmentlänge einschliesslich Höhenunterschied, auch wenn ein gemeinsamer Kontrollpunkt die leicht abweichende Startposition des nächsten Panels verwendet. Verbundene Panels übernehmen die neuen Gate-Koordinaten mit neun Nachkommastellen. Getrennte Abschnitte bleiben getrennt. Die XML-Prüfung vergleicht jede Seite mit ihrem eigenen Ausgangswert. Auch eine Verschiebung unter einem Millimeter nahe dem Drehpunkt muss berücksichtigt werden. Bei zusätzlichen unabhängigen Gate- oder Abschnittsbewegungen gilt weiterhin die Auswertung des Scenegraphs.

Beim Öffnen einer geschlossenen Serie erfasst das Toolkit die lokalen Transformationen beider neuen Randpunkte vor der Auswahl. Beim ersten Vorschauzyklus vergleicht es den ausgewählten Punkt mit diesem Ausgangszustand. So erkennt es auch eine Verschiebung im selben Frame. Danach verwirft es beide Ausgangswerte.

Nach einer Scenegraph-Transformation wartet die automatische Aktualisierung sechs stabile Frames. Erst danach werden serienlokale Punkte in Modellkoordinaten zurückgerechnet, Gate- und Transformregeln geprüft, ein möglicher Snap angewendet und die Geometrie neu aufgebaut. Damit reagiert die Vorschau nicht auf jeden Zwischenzustand des GE-Gizmos.

## Interner Preview-Zustand

Fencepoints, Serien-Roots und Gates tragen interne `mptFence*`-Benutzerattribute für XML-Zuordnung, Segmentseite, Ausgangskoordinaten, Gatepartner, Serienidentität und Konfliktschutz.

- Nur Serien-Roots tragen `mptFenceSeriesKey`. Die Auswahl verwendet bei Punkten die Segmentseiten und bei Gates den Segmentindex. Eine eindeutige Teilüberlappung genügt zur Anzeige einer Serie. Ein Folgeeingriff setzt die vollständige Segmentmenge ohne entferntes Segment voraus.
- Editierbare Gates speichern ihre Sollskalierung in `mptFenceExpectedScale`. Serien-Roots verwenden beim Aufbau und beim Zurücksetzen fest `1 1 1`.
- Nur Stallzaun-Wrapper speichern `mptFenceOriginalLocalTranslation` und `mptFenceOriginalLocalRotation`. Beim Neuankern werden beide Referenzen relativ zum Stall erneuert. Die Weltreferenzen bleiben für beide Zaunarten erhalten.

Beim Neuaufbau der Geometrie hängt das Toolkit die Kontrollpunkte vor dem Löschen des alten Gates um. Ist das Gate ausgewählt, setzt das Toolkit die GE-Auswahl vor dem Löschen auf die übrigen gültigen Knoten zurück. Nach dem Speichern erfolgt die Gate-Auswahl über den neu zugeordneten Segmentindex.

Ältere Vorschauknoten dürfen zusätzliche Attribute bis zum regulären Neuaufbau behalten. Die erneute Indizierung ignoriert veraltete Punktschlüssel und die gespeicherte Skalierung von Serien-Roots.

Diese Attribute sind Implementierungszustand und kein dauerhaftes Map-Datenmodell.

## Toolkit-Tree und Scenegraph

Die Zaunabschnitte werden als eigene Gruppen dargestellt. Ein mögliches Schema ist:

```text
placeable_052
└─ newFence
   ├─ fenceSeries_001
   │  ├─ fencePoint_001_start
   │  ├─ fencePoint_002_joint
   │  └─ fencePoint_003_end
   ├─ fenceSeries_002
   │  ├─ gate_034
   │  └─ fencePoint_002_end
   └─ fenceSeries_003
      └─ gate_038
```

Die sichtbare Bezeichnung lautet kompakt `Zaunabs. 001`; die technische Scenegraph-Identität bleibt `fenceSeries_001`. Die Abschnittsgruppen sind im Toolkit-Tree standardmässig eingeklappt. Die interne Identität darf nicht von einer veränderlichen laufenden Tree-Position abhängen, sondern muss aus stabilen Segmentzuordnungen wiederherstellbar sein.

Die Gruppierung löst insbesondere die Auswahl mehrerer deckungsgleicher Kontrollpunkte: Auch wenn sie im Viewport am selben Ort liegen, bleiben sie im Toolkit-Tree einzeln erreichbar. Die Auswahl muss in beiden Richtungen zwischen Toolkit-Tree und Scenegraph eindeutig synchronisiert werden.

## Darstellung von Überlagerungen

Gelb bleibt der GE-Standardauswahl vorbehalten und wird nicht als normale Zaunfarbe verwendet.

Darstellungsregeln:

- nicht überlagerte Zaunabschnitte bleiben cyan,
- nur überlagerte Abschnitte erhalten pro beteiligtem Zaunabschnitt eine unterscheidbare Zusatzfarbe,
- geeignete Zusatzfarben sind beispielsweise Magenta, Orange-Rot, Grün und Violett,
- die Farbzuordnung bleibt während eines Preview-Laufs stabil,
- rechteckige Debug-Umrandungen mit unterschiedlichen Breiten, Höhen und einem kleinen seitlichen Versatz halten vollständig deckungsgleiche Abschnitte gleichzeitig sichtbar,
- die GE-Auswahlfarbe muss sich klar von allen normalen Darstellungsfarben unterscheiden.

Die Farbe kennzeichnet die Zaunabschnittszugehörigkeit. Auswahl und Topologie bleiben erhalten.

`MPTFencePreview` berechnet die transformierten Segmentendpunkte einmal pro Zeichenvorgang. Segmentdarstellung und Überlappungsprüfung verwenden dieselben Weltkoordinaten vor der Terrainprojektion. Für Segmente verschiedener Zaunabschnitte grenzt die Vorschau Kandidaten anhand erweiterter X-, Y- und Z-Segmentgrenzen ein. Die genaue Prüfung verwendet weiterhin 0,01 m Abstandstoleranz. Treffer werden in der ursprünglichen Segmentreihenfolge gezeichnet.

## Automatisches Zusammenführen kompatibler Zaunabschnitte

Das sichere Grundmodell hält Zaunabschnitte getrennt, bis ein Randpunkt im aktuellen Bearbeitungsvorgang tatsächlich verschoben wird. Nur dieser bewegte Punkt darf die begrenzte Verbindungssuche auslösen. Die automatische Vorschau zeigt das Einschnappen unmittelbar; andere bereits vorhandene kleine Lücken werden weder gesucht noch verändert. Der XML-Schreibzugriff erfolgt weiterhin erst beim Speichern.

Ein Zusammenführungskandidat liegt vor, wenn alle folgenden Bedingungen erfüllt sind:

- ein aktuell verschobener Endpunkt liegt horizontal in X/Z höchstens 0,5 m von genau einem Startpunkt desselben Fence-Placeables entfernt oder umgekehrt; der Höhenunterschied Y wird nicht begrenzt,
- auch der Gegenpunkt besitzt innerhalb dieser Toleranz genau einen reziproken kompatiblen Kandidaten,
- die gerichtete Verbindung lautet `end → start`; `start/start` und `end/end` sind ungültig,
- die Verbindung erzeugt keine Verzweigung oder andere mehrdeutige Zuordnung,
- der verschobene Randpunkt ist in den für diesen Speichervorgang freigegebenen `options.movedPoints` enthalten,
- Gate- und Stallzaunregeln bleiben erfüllt. Ein Gate ist als Randpunkt zulässig, wenn es das erste oder letzte Segment einer mehrsegmentigen Serie bildet. Zusätzlich darf ein eigenständiges Einsegment-Gate über seine natürliche Start- oder Endseite teilnehmen, sofern der Kontakt reziprok eindeutig `end -> start` verläuft und die beteiligten Fence-Placeables dieselbe aufgelöste Fence-XML verwenden. Wird das Einsegment-Gate bewegt, folgen sein Partnerpunkt und der vollständige Gate-Transform translationsgleich. Enthaltene beziehungsweise überlagerte Gates, andere Zaun-Designs und mehrdeutige Kandidaten bleiben ausgeschlossen.
- Folgen zwei Gates desselben Fence-Placeables direkt aufeinander, bleibt ihr gerichteter `end -> start`-Anschluss Teil derselben Serie. Der gemeinsame logische XML-Joint wird im Scenegraph durch zwei deckungsgleiche gate-lokale Handles dargestellt, damit jedes Gate weiterhin genau zwei eigene Partnerpunkte und einen separaten starren `gate_###`-Transform besitzt.
- Werden diese beiden zuvor gemeinsamen gate-lokalen Handles durch die tatsächliche Bewegung mindestens eines der beiden Gates getrennt, ergänzt der Speicherpfad genau ein normales Segment vom unveränderten `end` zur verschobenen `start`-Seite. Das neue Segment wird an die XML-Segmentliste angehängt, damit bestehende Segmentindizes und Gate-IDs stabil bleiben; Gate-Koordinaten und Füllsegment werden gemeinsam atomar geprüft, gespeichert und nachverifiziert.
- Liegt genau ein normales Segment zwischen zwei Gates und wird dieses durch die tatsächliche Bewegung eines der Gates horizontal auf höchstens `0.500 m` verkürzt, rastet die vollständige bewegte Gate-Einheit zuerst exakt am unveränderten Gate-Punkt ein. Gate-Partnerpunkt und äussere Anschlussseite folgen translationsgleich; erst danach entfernt derselbe Speicherpfad das nun vollständig zusammengeschobene Segment. Das gilt auch für bereits vorhandene Segmente und für jede XML-Position. Die Entfernung erfolgt innerhalb derselben atomaren Transaktion; nachfolgende Segment- und Gate-Indizes werden neu zugeordnet, beide Gate-Seiten werden als direkte Verbindung nachverifiziert und die Preview-Topologie vollständig neu aufgebaut. Ausserhalb der Toleranz oder bei ungültiger Gate-Partnerzuordnung bleibt das Segment erhalten.
- Ein Gate darf die gerichtete Reihenfolge mit dem unmittelbar benachbarten Gate nicht durch einen Seitenwechsel umkehren. Das gilt sowohl für direkt verbundene Gates als auch bei genau einem normalen Segment dazwischen. Überschreitet die bewegte Gate-Seite den benachbarten Gate-Rand um mehr als `0.001 m`, verwirft die Vorschau die vollständige Gate-Bewegung vor jeder Modelländerung, stellt Translation, Y-Rotation, Skalierung und beide Gate-Punkte auf den letzten gültigen Preview-Stand zurück und meldet das überquerte Gate ausdrücklich. Es werden weder Füll-/Entfernungspläne noch neue Serien erzeugt.

Die beiden Randpunkte dürfen zu unterschiedlichen Serien oder zum Start und Ende derselben offenen Serie gehören. Der zweite Fall schliesst den Zaunabschnitt zu einem Ring.

Ist genau eine Seite bewegt, rastet diese auf die unveränderte Gegenposition ein. Sind beide kompatiblen Seiten im selben Speichervorgang bewegt, bleibt die Startposition massgebend und die Endposition rastet darauf ein. Bildet ein Gate den bewegten Rand, wird seine vollständige starre Einheit um dasselbe Delta verschoben; der innere Gatepunkt und die daran angeschlossene Segmentseite folgen translationsgleich, sodass Breite und Serienzugehörigkeit erhalten bleiben. Danach baut der Speicherpfad die Fencepoints und Serien-Roots des betroffenen Zauns vollständig neu auf. Aus der exakten `end → start`-Übereinstimmung entsteht unmittelbar eine gemeinsame Serie in Scenegraph und Toolkit-Tree. War einer der beiden alten Randpunkte ausgewählt, wird seine erhaltene angrenzende Segmentseite dem neuen gemeinsamen Joint zugeordnet und dieser erneut ausgewählt.

Das Zusammenführen bedeutet ausschliesslich eine logische Vereinigung zu einem Zaunabschnitt. Es löscht keine Segmente, ändert keine XML-Indizes und fasst keine XML-Segmente geometrisch zusammen. Bei mehreren Treffern innerhalb von 0,5 m wird nicht eingerastet; die normale Punktbewegung kann gespeichert werden und das Toolkit meldet die übersprungene mehrdeutige Verbindung.

Gehören der gerichtete End- und Startpunkt zu zwei normalen Fence-Placeables, ist zusätzlich eine Placeable-Zusammenführung zulässig, wenn beide Vorschauen auf dieselbe aufgelöste Fence-XML zeigen und eindeutige `uniqueId`-Werte besitzen. Dabei gelten folgende Regeln:

- Das Placeable mit mehr Segmenten ist das Ziel und behält `uniqueId`, Root-Attribute und Root-Subelemente. Bei gleicher Segmentanzahl bleibt das Placeable mit mehr Gates erhalten; bei vollständigem Gleichstand entscheidet die `end`-Seite.
- Sämtliche vollständigen `newFence.segment`-Teilbäume des entfernten Placeables werden in ihrer bestehenden Reihenfolge in das Ziel kopiert. Bleibt die `end`-Seite erhalten, werden die `start`-Segmente angehängt. Bleibt die `start`-Seite erhalten, werden die `end`-Segmente vorangestellt. Dadurch bleibt die gerichtete `end -> start`-Reihenfolge in beiden Fällen erhalten. Segment-IDs, Koordinaten, unbekannte Attribute und Subelemente bleiben unverändert.
- Erst nachdem Punktänderungen und Segmentkopien geschrieben wurden, wird der vollständige Quell-Placeable-Eintrag entfernt. Schreiben, Entfernen und Nachverifikation gehören zu derselben XML-Transaktion und demselben Backup.
- Cache, Runtime-Keys, Ziel-Preview und Toolkit-Tree werden nach der XML-Neunummerierung neu aufgebaut. Eine Auswahl aus beiden ursprünglichen Placeables wird über Ziel-`uniqueId`, Einfügerichtung und Segmentindex-Versatz auf den gemeinsamen Zaun abgebildet.
- Ein Placeable darf in einem Speichervorgang nur an einer solchen Zusammenführung teilnehmen. Unabhängige Placeable-Transform-, Metadaten- oder fremde Fence-Änderungen müssen zuerst separat gespeichert werden.
- Verschiedene Fence-Definitionen, fehlende oder mehrdeutige Identitäten und nicht reziprok eindeutige Kandidaten bleiben getrennt.
- Ein eigenständiges Einsegment-Gate darf als Quell- oder Ziel-Placeable teilnehmen, wenn es dasselbe Fence-Design verwendet. Bei gleicher Segmentanzahl sorgt die bestehende Gate-Anzahl-Regel dafür, dass das Gate-Placeable erhalten bleibt; die normale Gegenseite wird entsprechend vorangestellt oder angehängt.

Die automatische Vorschau zeigt auch diese Verbindung vor dem XML-Schreibzugriff als exaktes Einschnappen. Bis zum Speichern bleiben jedoch beide Placeables und ihre Vorschauen getrennt; erst die erfolgreiche atomare Transaktion ersetzt sie durch das gemeinsame Ziel-Placeable.

Die horizontale 0,5-m-Toleranz ist ein erster Praxiswert. Sie muss auf realen Maps geprüft und bei Bedarf separat angepasst werden; die wesentlich kleinere Toleranz der normalen Topologieerkennung bleibt davon unberührt. Die vollständige XYZ-Zielposition bleibt in der Vorschau sichtbar, sodass ein unpassender Höhensprung vor dem Speichern erkannt und korrigiert werden kann.

## Aktualisierung und Speicherintegration

Nach einer zulässigen Translation oder Y-Rotation eines Fencepoints, Gates, Zaunabschnitts oder normalen Fence-Roots wartet die automatische Aktualisierung auf den stabilen Transformzustand und baut die sichtbare Geometrie ohne XML-Schreibzugriff neu auf. `Update Fence Preview` bleibt der ausdrückliche Wiederherstellungs- und Kontrollpfad. Nach erfolgreichem Speichern wird die Geometrie aus dem verifizierten Modell erneut aufgebaut.

`Save Selected Changes`, `Save All Changes`, das Schliessen des Toolkits und `Clear All Previews` können rohe, noch nicht automatisch übernommene Fencepoint-Bewegungen erfassen. Beim Schliessen werden Placeable-Transform-, Metadaten- und Zaunänderungen gemeinsam zum Speichern angeboten. `Reload XML Data` prüft vor dem Entfernen der Vorschauen ebenfalls auf ungespeicherte Änderungen; ein endgültiges Verwerfen benötigt eine separate Bestätigung.

Nicht zulässige Skalierungen, X-/Z-Neigungen, Gate-Breitenänderungen oder gesperrte Stallzaun-Transforms werden auf den letzten gültigen Zustand zurückgesetzt. Ein zulässiger Translations- oder Y-Rotationsanteil bleibt erhalten, wenn nur ein anderer Transformanteil korrigiert werden muss. Physische X-/Z-Rotationen einzelner Fencepoint-Nodes werden auf ihre erwartete Rotation zurückgesetzt, ohne die Punktposition zu verändern.

## Strukturaktionen

Die Zaunaktionen verwenden den gemeinsamen Vorschau-Neuaufbau. Die jeweilige Aktion stellt ihre Auswahl wieder her und wickelt eigene Änderungen bei einem Fehler zurück. Segment- und Gate-Editor kopieren vollständige XML-Teilbäume über `MPTXmlTransaction.copyXmlElement`.

Alle Strukturaktionen bleiben auf den ausgewählten normalen Zaunabschnitt und seine eindeutig zugeordneten XML-Seiten begrenzt. Räumlich deckungsgleiche Punkte anderer Abschnitte bleiben unverändert. Bereits vorhandene Änderungen desselben Zauns werden vor Einfügen, Umkehren oder partiellem Löschen automatisch über den atomaren Backup-Pfad gespeichert.

- `Insert New Fence Section` erzeugt einen unabhängigen Abschnitt mit einem Einzelsegment in der Panel-Länge der aktuellen Fence-XML am Kamera-/Terrain-Spawnpunkt und selektiert dessen fachlichen Endpunkt. Eine zufällig deckungsgleiche Startlage verbindet ihn nicht automatisch.
- `Insert Segment at Point` teilt bei einem editierbaren Nicht-Gate-Startpunkt das erste, bei einem inneren Joint das davorliegende und bei einem Endpunkt das letzte Segment jeweils am Mittelpunkt. Bei ausgewähltem `gate_###` wird bevorzugt das in gerichteter Reihenfolge nachfolgende normale Segment, ersatzweise das vorhergehende normale Segment geteilt. Das starre Gate selbst wird nie geteilt; ohne angrenzendes normales Segment bricht die Aktion vor dem XML-Schreibzugriff ab.
- `Reverse Fence Section` tauscht bei einem eindeutig gerichteten Abschnitt Start und Ende aller zugeordneten Segmente atomar, erhält XML-Indizes und Nutzdaten und dreht enthaltene Gates mit ihrer Segmentrichtung. Unvollständige oder mehrdeutige Abschnitte bleiben geschützt.
- `Delete Segment at Point` verschmilzt einen inneren Fencepoint über kompatible Nachbarseiten. Bei einem Randpunkt wird das Randsegment entfernt und der benachbarte Joint bis zur bisherigen äusseren Position verlängert. Ist dieser Nachbar ein Gate, werden dessen beide Punkte um dasselbe Delta verschoben und eine eindeutig angeschlossene innere normale Segmentseite wird mitgeführt; die Gate-Breite bleibt unverändert. Ein ausgewähltes Gate wird entfernt und die eindeutig angrenzende verkürzte normale Seite bis zur gegenüberliegenden Gate-Position verlängert; ein unabhängiges Gate wird ohne fremde Anschlussänderung gelöscht. Ein ausgewählter Serien-Root entfernt sämtliche Segmente seines Abschnitts.
- Ist das gelöschte Segment oder Gate das letzte Element eines normalen temporären Fence-Placeables, wird das vollständige Placeable über den atomaren Löschpfad entfernt. Stall- und echte Preplaced-Placeables behalten ihren Schutz. Nach XML-Neunummerierungen werden die Runtime-Keys im gesamten verbleibenden Fence-Preview-Unterbaum aktualisiert.
- Nach einer Löschung wird der fachlich verbleibende Nachbar ausgewählt. Bleibt ein beim Randlöschen starr verschobenes Gate erhalten, wird dessen vollständiger `gate_###`-Root über den neu nummerierten Segmentindex ausgewählt, nicht ein interner Gate-Punkt. Bei gelöschten Gates und vollständigen Abschnitten hat der eindeutig gerichtete Nachbar Vorrang; andernfalls wird der nächste verbleibende XML-Nachbar verwendet.

`Insert Gate at Point` ersetzt am Startpunkt den Anfang des folgenden, an einem Joint oder Endpunkt das Ende des vorherigen Segments. Das Segment muss mindestens die feste Gate-Breite besitzen. Bei aktiver Panellängenanpassung wird das Reststück vor dem Schreiben horizontal geprüft. Nur der gegenüberliegende freie Punkt oder eindeutige Gelenkpunkt darf sich bewegen. Beide Seiten eines Gelenks werden zusammen mit dem Tor in derselben XML-Transaktion gespeichert. Gesperrte Anker und angrenzende Tore bleiben fest. Ein Gate aus demselben Fence-Design wird direkt in den Abschnitt eingefügt. Ein fremdes Gate wird wegen der an eine Fence-XML gebundenen Segment-IDs als eigenes Einsegment-Fence-Placeable erstellt und löst danach den Dependency-Abgleich aus. Stallzäune bieten nur Gates ihrer eigenen Fence-Definition an.

Die Gate-Transaktion erstellt ein Backup, prüft den unveränderten XML-Ausgangszustand erneut und baut nur den betroffenen Zaun sowie gegebenenfalls die neue fremde Gate-Vorschau auf. Andere Vorschauen und deren ungespeicherte Änderungen bleiben erhalten. Das neue `gate_###` wird danach in Toolkit-Tree und Scenegraph ausgewählt; seine Tree-Eltern werden geöffnet.

## Referenzfälle der Testkarte B

### Kleines Gate 38

Beim kleinen Gate 38 liegen drei XML-Seiten an derselben Position. Das Gate liegt zusätzlich auf einem Teil des normalen Segments 36.

Erwartetes Modell:

- Das überlagerte Gate 38 bildet einen eigenen Zaunabschnitt.
- Seine Gatepunkte werden nicht mit den Punkten des Trägerzauns verschmolzen.
- Segment 36 und das passend gerichtete Folgesegment dürfen innerhalb ihres normalen Zaunabschnitts einen Joint bilden, sofern die Gate-Überlagerung als unabhängiger Zug ausgeschlossen wurde und die Verbindung danach eindeutig ist.
- Gate und normaler Joint bleiben unabhängig auswählbar und bewegbar.
- Beim Verschieben des Gates verändert sich das Trägersegment nicht.

### Grosses Gate 34

Gate 34 und Segment 36 besitzen am gemeinsamen Ort eine `start/start`-Berührung.

Erwartetes Modell:

- Beide Startseiten gehören nicht automatisch zu demselben Kontrollpunkt.
- Jede Seite bleibt Teil ihres eigenen Zaunabschnitts.
- Eine Bewegung des Gates oder seines Zaunabschnitts zieht Segment 36 nicht mit.
- Eine eindeutige `end → start`-Fortsetzung an der anderen Gate-Seite darf innerhalb des Zaunabschnitts mit dem Tor bestehen bleiben.

### Echte Verzweigung

Treffen drei Seiten normaler Zaunabschnitte an derselben Position zusammen und ist keine eindeutige gegenseitige `end → start`-Zuordnung möglich, bleiben alle beteiligten Grenzpunkte getrennt und bewegbar. Sie werden nicht als ein gemeinsamer gesperrter Punkt dargestellt.

## Abnahmekriterien

### Synthetische Tests

- Eine eindeutige `end → start`-Kette bildet einen Zaunabschnitt mit einem gemeinsamen Joint.
- `start/start` erzeugt zwei unabhängig bewegliche Startpunkte.
- `end/end` erzeugt zwei unabhängig bewegliche Endpunkte.
- Eine mehrdeutige Dreiweg-Verzweigung erzeugt getrennte bewegliche Grenzpunkte.
- Ein enthaltenes Gate bildet einen eigenen Zaunabschnitt und verändert beim Verschieben sein Trägersegment nicht.
- Die Ganzzugbewegung verändert ausschliesslich die XML-Seiten des ausgewählten Zaunabschnitts.
- Eine Ganzzaunbewegung verändert weiterhin alle Zaunabschnitte gemeinsam.
- Speichern, Reload und Konflikterkennung erhalten die Grenzen der Zaunabschnitte.
- Ein aktuell verschobener Randpunkt rastet bereits in der Vorschau innerhalb von 0,5 m horizontal nur bei einem reziprok eindeutigen `end → start`-Treffer ein; Start und Ende derselben mehrsegmentigen Serie dürfen damit einen Ring schliessen.
- Ein Gate am Start oder Ende einer mehrsegmentigen Serie darf als starrer Rand einrasten; seine vollständige Einheit und die innere Anschlussseite bleiben erhalten. Isolierte und überlagerte Gate-Serien bleiben getrennt.
- `start/start`, `end/end`, mehrere Kandidaten und vorhandene kleine Lücken ohne aktuell verschobenen Randpunkt bleiben unverändert.
- Zwei passende normale Fence-Placeables werden nur bei einer reziprok eindeutigen bewegten `end -> start`-Verbindung zusammengeführt; der Eintrag mit mehr Segmenten beziehungsweise bei Gleichstand mehr Gates bleibt erhalten und übernimmt alle vollständigen Segment-Teilbäume des kleineren Eintrags in gerichteter Reihenfolge.

### Reale GE-Abnahme

- Testkarte B `placeable:52` zeigt Gate 38 und den normalen Trägerzaun als getrennte Zaunabschnitte.
- Gate 34 und Segment 36 besitzen an der `start/start`-Position getrennte Punkte.
- Jeder deckungsgleiche Punkt ist über den Toolkit-Tree gezielt auswählbar.
- Auswahl im Toolkit-Tree und Scenegraph bleibt in beide Richtungen eindeutig.
- Jeder Zaunabschnitt lässt sich unabhängig verschieben und um Y drehen.
- Überlagerungen lassen sich durch Verschieben eines einzelnen Zaunabschnitts auflösen.
- Die Farbdarstellung verwendet kein Gelb und zeigt deckungsgleiche Abschnitte unterscheidbar.
- `Save Selected Changes`, `Save All Changes`, `Reload XML Data` und Map-Save verändern keine unbeteiligten Zaunabschnitte.
- Der Test erfolgt nach einem vollständigen Toolkit- oder GE-Neustart; `Reload XML Data` allein gilt nicht als Lua-Neustart.
- Die Fence-Placeable-Zusammenführung wird gemäss [T79](Archive/ManualTestChecklist_T77-T87.md#t79--zwei-passende-fence-placeables-zusammenführen) zusätzlich mit `Save Selected Changes`, `Save All Changes`, XML-Diff, Auswahlwiederherstellung und einem Negativfall mit anderem Fence-Design geprüft.

## Modellkoordinaten im Reiter Fence

Die Anzeige liest `point.position` aus dem aktuellen Kontrollpunktmodell. Bei einem Gate stammen Anfang und Ende direkt aus dem Segment des aktuellen Modells. Dadurch bleiben Abweichungen zwischen einem Gate-Ende und dem benachbarten Zaunpunkt erhalten. Die Anzeige übernimmt die Zahlen als Text ohne zusätzliche Rundung. Die serienlokale Transformation und die Projektion auf das Terrain bleiben davon unabhängig.

Die Oberfläche merkt sich den Auswahlschlüssel und liest die Werte über den jeweiligen Index aus dem aktuellen Modell. Bei unveränderter Auswahl vergleicht sie höchstens zwei Positionszeichenfolgen. Sie aktualisiert die Felder nur bei geänderten Werten. Ohne eindeutige Punkt- oder Gate-Auswahl sind die Felder leer. Die Anzeige benötigt weder zusätzliche Nodes noch Benutzerattribute oder XML-Felder.

## Bewusste Erweiterungspunkte

Die folgenden Punkte gehören nicht zum aktuellen verbindlichen Verhalten:

- ein eigener sicherer Öffnungspfad für Gate-Joints,
- das Koppeln isolierter Einsegment-Gates mit normalen Serien,
- eine manuelle Zusammenführungsaktion für mehrdeutige Sonderfälle,
- eine konfigurierbare Snap-Toleranz.

Änderungen an diesen Punkten dürfen Topologie, starre Gate-Regeln, begrenzte `movedPoints`, atomare Speicherung und Auswahlwiederherstellung nicht abschwächen.
