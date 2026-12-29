# Zaunabschnitt-Modell für Zaunvorschauen

## Status und Ziel

Implementierungsstand 2026-08-19: Das sichere Grundmodell mit gerichteten Serien, eigenen Preview-Roots, getrennten Berührungs- und Verzweigungspunkten sowie serienbegrenzter Bewegung ist umgesetzt. Ein aktuell verschobener Serien-Randpunkt kann innerhalb von zunächst 0,5 m horizontal automatisch mit genau einem kompatiblen Gegenpunkt verbunden werden. Die Höhe Y schränkt die Kandidatensuche nicht ein; beim Einrasten werden alle XYZ-Koordinaten des Zielpunkts übernommen. Das Einschnappen ist bereits bei der automatischen Vorschauaktualisierung sichtbar und wird erst beim Speichern atomar in die XML übernommen. Start und Ende derselben offenen mehrsegmentigen Serie dürfen sich wieder verbinden, sodass ein geöffneter Ring geschlossen werden kann. Dazu zählen auch starre Gates am Start oder Ende einer echten mehrsegmentigen Zaunserie; isolierte oder nur überlagerte Gate-Serien bleiben ausgeschlossen. Die bisherigen normalen Verbindungen sind im GE bestätigt; die neue Vorschau-, Same-Series- und höhenunabhängige Gate-Verbindung benötigt eine erneute reale GE-Abnahme.

Dieses Dokument beschreibt das Zielmodell für normale Zäune und Stallzäune im ModPlaceableToolkit. Es ersetzt die Annahme, dass alle Segmentseiten an derselben räumlichen Position automatisch einen gemeinsamen Kontrollpunkt bilden.

Das Modell soll insbesondere folgende Fälle sicher behandeln:

- mehrere unabhängige Zaunabschnitte mit identischen Endpunktkoordinaten,
- `start/start`- und `end/end`-Berührungen,
- echte Verzweigungen mit drei oder mehr Segmentseiten,
- vollständig oder teilweise überlagerte Zaunsegmente,
- Gates, die auf einem normalen Zaunsegment liegen,
- geschlossene gerichtete Zaunabschnitte ohne natürlichen Start- und Endpunkt,
- gezieltes Verschieben eines einzelnen Zaunabschnitts zum Auflösen einer Überlagerung,
- kontrolliertes Zusammenführen kompatibler Zaunabschnitte beim Speichern eines aktuell verschobenen Randpunkts.

Die zugrunde liegende Regel lautet:

> Räumliche Übereinstimmung ist ein Hinweis auf eine mögliche Verbindung, aber kein Beweis für eine gemeinsame logische Topologie.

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

Die Farbe kennzeichnet die Zaunabschnittszugehörigkeit, verändert aber weder Auswahl noch Topologie.

## Automatisches Zusammenführen kompatibler Zaunabschnitte

Das sichere Grundmodell hält Zaunabschnitte getrennt, bis ein Randpunkt im aktuellen Bearbeitungsvorgang tatsächlich verschoben wird. Nur dieser bewegte Punkt darf die begrenzte Verbindungssuche auslösen. Die automatische Vorschau zeigt das Einschnappen unmittelbar; andere bereits vorhandene kleine Lücken werden weder gesucht noch verändert. Der XML-Schreibzugriff erfolgt weiterhin erst beim Speichern.

Ein Zusammenführungskandidat liegt vor, wenn alle folgenden Bedingungen erfüllt sind:

- ein aktuell verschobener Endpunkt liegt horizontal in X/Z höchstens 0,5 m von genau einem Startpunkt desselben Fence-Placeables entfernt oder umgekehrt; der Höhenunterschied Y wird nicht begrenzt,
- auch der Gegenpunkt besitzt innerhalb dieser Toleranz genau einen reziproken kompatiblen Kandidaten,
- die gerichtete Verbindung lautet `end → start`; `start/start` und `end/end` sind ungültig,
- die Verbindung erzeugt keine Verzweigung oder andere mehrdeutige Zuordnung,
- der verschobene Randpunkt ist in den für diesen Speichervorgang freigegebenen `options.movedPoints` enthalten,
- Gate- und Stallzaunregeln bleiben erfüllt. Ein Gate ist nur dann als Randpunkt zulässig, wenn es das erste oder letzte Segment einer mehrsegmentigen Serie desselben Fence-Placeables bildet. Ein Einsegment-Gate, ein enthaltenes beziehungsweise überlagertes Gate oder ein fremdes Gate-Placeable ist kein Kandidat.
- Folgen zwei Gates desselben Fence-Placeables direkt aufeinander, bleibt ihr gerichteter `end -> start`-Anschluss Teil derselben Serie. Der gemeinsame logische XML-Joint wird im Scenegraph durch zwei deckungsgleiche gate-lokale Handles dargestellt, damit jedes Gate weiterhin genau zwei eigene Partnerpunkte und einen separaten starren `gate_###`-Transform besitzt.

Die beiden Randpunkte dürfen zu unterschiedlichen Serien oder zum Start und Ende derselben offenen Serie gehören. Der zweite Fall schliesst den Zaunabschnitt zu einem Ring.

Ist genau eine Seite bewegt, rastet diese auf die unveränderte Gegenposition ein. Sind beide kompatiblen Seiten im selben Speichervorgang bewegt, bleibt die Startposition massgebend und die Endposition rastet darauf ein. Bildet ein Gate den bewegten Rand, wird seine vollständige starre Einheit um dasselbe Delta verschoben; der innere Gatepunkt und die daran angeschlossene Segmentseite folgen translationsgleich, sodass Breite und Serienzugehörigkeit erhalten bleiben. Danach baut der Speicherpfad die Fencepoints und Serien-Roots des betroffenen Zauns vollständig neu auf. Aus der exakten `end → start`-Übereinstimmung entsteht unmittelbar eine gemeinsame Serie in Scenegraph und Toolkit-Tree. War einer der beiden alten Randpunkte ausgewählt, wird seine erhaltene angrenzende Segmentseite dem neuen gemeinsamen Joint zugeordnet und dieser erneut ausgewählt.

Das Zusammenführen bedeutet ausschliesslich eine logische Vereinigung zu einem Zaunabschnitt. Es löscht keine Segmente, ändert keine XML-Indizes und fasst keine XML-Segmente geometrisch zusammen. Bei mehreren Treffern innerhalb von 0,5 m wird nicht eingerastet; die normale Punktbewegung kann gespeichert werden und das Toolkit meldet die übersprungene mehrdeutige Verbindung.

Die horizontale 0,5-m-Toleranz ist ein erster Praxiswert. Sie muss auf realen Maps geprüft und bei Bedarf separat angepasst werden; die wesentlich kleinere Toleranz der normalen Topologieerkennung bleibt davon unberührt. Die vollständige XYZ-Zielposition bleibt in der Vorschau sichtbar, sodass ein unpassender Höhensprung vor dem Speichern erkannt und korrigiert werden kann.

## Strukturaktionen

`Insert Segment`, `Delete Segment` und `Insert Gate` arbeiten immer innerhalb des ausgewählten Zaunabschnitts.

- An einem normalen Start- oder Endpunkt betrifft die Aktion nur dessen Zaunabschnitt.
- An einem Joint betrifft die Aktion nur die beiden innerhalb dieses Zaunabschnitts verbundenen Seiten.
- Räumlich deckungsgleiche Punkte anderer Zaunabschnitte bleiben unverändert.
- Eine Verbindung zweier Zaunabschnitte erfolgt nicht indirekt über eine Einfügeaktion, sondern nur beim Speichern eines aktuell verschobenen kompatiblen Randpunkts.
- `Insert New Fence Section` erzeugt bewusst einen neuen unabhängigen Zaunabschnitt mit einem 2 m langen Einzelsegment am selben Kamera-/Terrain-Spawnpunkt wie `Add Placeable`. Eine zufällig deckungsgleiche Startlage darf ihn nicht automatisch mit einem bestehenden Abschnitt verbinden.
- `Delete Segment at Point` löscht abhängig von der Auswahl den inneren Fencepoint durch sichere Verschmelzung, einen Randpunkt samt Randsegment, ein vollständiges Gate-Segment oder sämtliche Segmente des ausgewählten Zaunabschnitts. Räumlich berührende andere Zaunabschnitte bleiben unverändert.
- Der letzte verbleibende Einsegment-Zaunabschnitt wird nicht in eine leere Fence-Struktur umgewandelt. Bei einem normalen temporären Fence-Placeable ruft dieselbe Löschaktion automatisch den vollständigen atomaren Placeable-Löschpfad auf; Stall- und echte Preplaced-Placeables bleiben geschützt. Nach der XML-Neunummerierung werden die Runtime-Keys aller Knoten in den verbleibenden Fence-Preview-Unterbäumen aktualisiert.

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

## Migration vom bisherigen Punktmodell

Folgende bereits begonnene Arbeiten bleiben fachlich verwendbar:

- Erkennung und farbliche Darstellung überlagerter Abschnitte,
- unterschiedliche Umrandungsbreiten für deckungsgleiche Geometrie,
- stabilisierte Auswahl eines neu aufgebauten Gates,
- Gate-Schutz für Breite, Skalierung und X-/Z-Neigung,
- atomare XML-Transaktionen und exakte Konfliktprüfung.

Folgende Ansätze werden durch dieses Modell ersetzt:

- ein gemeinsamer Kontrollpunkt für `start/start`,
- ein gemeinsamer Kontrollpunkt für `end/end`,
- vollständige Sperre aller Seiten einer echten Dreiweg-Verzweigung,
- atomare Mehrseiten-Speicherung über die Grenzen von Zaunabschnitten hinweg,
- die Annahme, dass ein räumlicher Cluster genau einem logischen Punkt entspricht.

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

## Offene Entscheidungen

- Sichtbare Bezeichnung: `Zaunabs. ###` im Toolkit-Tree und `fenceSeries_###` im Scenegraph.
- Stabile interne Serien-ID und Verhalten nach Segment-Einfügen oder -Löschen.
- Praxistauglichkeit der zunächst verwendeten Verbindungstoleranz von 0,5 m.
- Endgültige Farbpalette ohne Gelb.
- Bedienung der Ganzzugbewegung im Toolkit-Tree und Scenegraph.
- Ob später zusätzlich eine manuelle Zusammenführungsaktion für Sonderfälle benötigt wird.

Bis zur weiteren Praxiserprobung bleibt offen, ob die Verbindungstoleranz von 0,5 m angepasst werden muss. Die automatische Suche darf unabhängig davon niemals über die aktuell verschobenen `options.movedPoints` hinaus erweitert werden.
