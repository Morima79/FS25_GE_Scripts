# Aktuelle Restriktionen des ModPlaceableToolkit

## Zweck

Diese Datei beschreibt verbindliche Schutzregeln und bewusste Funktionsgrenzen. Sie ist kein Aufgaben- oder Statusbericht. Geplante Änderungen werden ausschliesslich in [Tasks.md](Tasks.md) geführt.

## Allgemeine Restriktionen

| Regel | Aktuelles Verhalten | Schutzgrund |
| --- | --- | --- |
| Dauerhafte Daten | Dauerhaft sind `placeables.xml`, `modDesc.xml` und echte Preplaced-Nodes. Temporäre Vorschauen dürfen nicht als Map-Inhalt veröffentlicht werden. | Verhindert doppelte Objekte und unbeabsichtigte I3D-Inhalte. |
| Placeables-XML | Schreibende Aktionen benötigen eine eindeutig auflösbare, les- und schreibbare `placeables.xml`. | Ohne klare Zieldatei ist keine verifizierbare Transaktion möglich. |
| Externe Änderungen | Weicht die Datei vom gelesenen Snapshot ab, wird der Schreibvorgang abgebrochen und ein Reload verlangt. | Verhindert das Überschreiben fremder Änderungen. |
| Backup und Nachverifikation | `placeables.xml` folgt `Preflight → Backup → Revalidate → Write → Verify`. Nur Fehler beim Schreiben oder Verifizieren lösen den automatischen Rollback aus. | Fehler vor dem Schreiben verändern nichts; Fehler danach stellen den gesicherten Ausgangsstand wieder her. |
| Eindeutige Identität | Fehlende, doppelte oder über ihr Hashsuffix kollidierende generierte IDs blockieren identitätskritische Aktionen. | Verhindert Änderungen am falschen Placeable. |
| Manuelles Hinzufügen | Der Add-Workflow bildet keine Spielkonfigurationen nach. | Konfigurierte Varianten besitzen fachliche Subelemente, die der Editor-Dialog nicht sicher erzeugen kann; dafür ist der Savegame-Import vorgesehen. |
| Extrahierte Mods | Mod-Vorschauen und Kataloge benötigen auflösbare Dateien im konfigurierten Extracted-Mod-Ordner. ZIP-Dateien werden nicht direkt verarbeitet. | GE lädt die benötigten XML-, I3D- und Bilddateien aus dem Dateisystem. |
| Temporäre Vorschauen | `Clear All Previews` löscht nur eindeutig markierte Toolkit-Nodes und fragt bei offenen Änderungen nach Speichern oder Verwerfen. | Schützt echte Preplaced-Nodes und ungespeicherte Arbeit. |
| Preplaced-Synchronität | Savegame-Import und Preplaced-Konvertierung setzen eine eindeutige Scenegraph-/XML-Zuordnung voraus. | Echte Map-Nodes und `isPreplaced`-Einträge müssen dieselbe Identität besitzen. |
| XML-only Preplaced | Ein Preplaced-XML-Eintrag ohne Scenegraph-Node kann nicht automatisch rekonstruiert werden. | Geometrie, Parent, Position und Rotation fehlen in der XML. |
| Preplaced-Transform | Für echte Preplaced-Einträge werden keine `position`- oder `rotation`-Attribute geschrieben. | Der dauerhafte Transform liegt im Scenegraph. |
| Optionale Boolean-Werte | Fehlend, explizit `false` und explizit `true` bleiben drei verschiedene Zustände. | Verhindert erfundene Standardwerte. |
| Mehrdeutige Pfade | Nicht eindeutig auflösbare Parent-, XML-, I3D- oder Quellenpfade werden gemeldet und nicht geraten. | Verhindert optisch oder fachlich falsche Vorschauen. |
| Dependency-Abgleich | Referenzen aus `placeables.xml` und `vehicles.xml` werden berücksichtigt. Unbekannte bestehende Dependencies bleiben erhalten; entfernt werden nur Leerwerte, Duplikate, die eigene Map und ausdrücklich löschbare, nirgends mehr verwendete Mod-Abhängigkeiten. | Verhindert Selbstabhängigkeit, verlorene Vehicle-Abhängigkeiten und zu aggressive Bereinigung. |

## Validierungsgrenzen

- Fence- und Husbandry-Fence-Segmente benötigen vorhandene, numerisch gültige Start- und Endkoordinaten.
- Die Validierung verlangt weder eine fortlaufende XML-Segmentreihenfolge noch eine lückenlose Kette. Getrennte und ungeordnet gespeicherte Läufe sind zulässig.
- Die automatische Topologie verbindet nur reziprok eindeutige `end → start`-Beziehungen innerhalb der implementierten Toleranz. Räumliche Berührung allein ist keine Verbindung.
- Mehrdeutige Beziehungen, `start/start`, `end/end` und echte Verzweigungen bleiben getrennte Kontrollpunkte.
- Fehlende oder ungültige Koordinaten werden nicht erfunden; die betroffenen Punkte bleiben gesperrt.

## Öffnen und Schliessen von Zaunabschnitten

| Regel | Aktuelles Verhalten | Begründung beziehungsweise Status |
| ----- | ------------------- | --------------------------------- |
| Auswahl | `Open/Close Fence at Point` benötigt genau einen editierbaren normalen Fencepoint. | Die ausgewählte XML-Segmentseite muss eindeutig sein. |
| Geschlossenen Abschnitt öffnen | Ein normaler Joint eines geschlossenen Abschnitts wird vorerst nur in der Vorschau in ein `end` und ein `start` geteilt. | Es werden noch keine XML-Daten geschrieben und keine Segmente umsortiert. |
| Temporäre Öffnung schliessen | Einer der beiden Randpunkte kann mit `Open/Close Fence at Point` wieder geschlossen werden, solange keine andere ungespeicherte Änderung diese temporäre Öffnung verändert hat. | Der ursprüngliche Joint wird ohne XML-Schreibzugriff wieder aufgebaut. |
| Dauerhaft offenen Abschnitt schliessen | Ein `end` darf mit einem `start` derselben offenen mehrsegmentigen Zaunserie verbunden werden. | Die frühere Sperre gegen gleiche `seriesIndex` wurde entfernt, damit ein Ring wieder geschlossen werden kann, ohne eine Einsegment-Serie auf Länge null zu falten. |
| Gate-Joint öffnen | Ein Joint, an dem ein Gate beteiligt ist, kann weiterhin nicht direkt geöffnet werden. | Die starre Gate-Einheit und ihr Partnerpunkt benötigen einen eigenen kontrollierten Öffnungspfad. |
| Stallzaun öffnen | Stallzaun-Abschnitte können nicht mit dieser Aktion geöffnet werden. | Stallzäune bleiben an den Transform- und Speicherpfad ihres Stallobjekts gebunden. |
| Ungespeicherte Änderungen vor dem Öffnen | Ein neuer temporärer Break wird nicht erzeugt, solange derselbe Fence bereits ungespeicherte Änderungen oder Transformfehler besitzt. | Dadurch wird kein zusätzlicher temporärer Zustand über einen unklaren Ausgangszustand gelegt. |

## Automatisches Einschnappen und Zusammenführen

| Regel | Aktuelles Verhalten | Begründung beziehungsweise Status |
| ----- | ------------------- | --------------------------------- |
| Sichtbarer Zeitpunkt | Nach sechs stabilen Frames aktualisiert die automatische Vorschau den Zaun und zeigt das Einschnappen an. | XML bleibt bis `Save Selected Changes` oder `Save All Changes` unverändert. |
| Horizontale Toleranz | Der euklidische Abstand in X/Z darf höchstens `0,5 m` betragen. | X/Z bilden die horizontale Bodenebene. |
| Höhe | Der Y-Abstand wird bei der Kandidatensuche nicht begrenzt. | Die Vorschau zeigt sofort, ob der resultierende Zaun auf dem Terrain sinnvoll aussieht. Beim Snap werden alle XYZ-Koordinaten des Zielpunkts übernommen. |
| Richtung | Automatisch verbunden wird nur `end -> start`. | Dadurch bleibt die Segmentrichtung eindeutig. |
| Gleiche Serie | Start und Ende derselben offenen mehrsegmentigen Serie dürfen verbunden werden. | Dies ermöglicht das Wiederschliessen eines geöffneten Rings, ohne eine einzelne kurze Zaunlatte versehentlich auf Länge null zu falten. |
| Andere Serie | Randpunkte verschiedener Serien desselben Fence-Placeables dürfen verbunden werden. | Nach dem Speichern entsteht eine gemeinsame Serie. |
| Reziproke Eindeutigkeit | Beide Seiten müssen innerhalb der Toleranz genau den jeweils anderen kompatiblen Kandidaten besitzen. | Mehrdeutige Verzweigungen werden nicht automatisch geraten. |
| Aktuelle Bewegung | Nur ein im aktuellen Vorschau- oder Speichervorgang bewegter, freigegebener Randpunkt löst den Snap aus. | Vorhandene kleine Lücken bleiben unangetastet. |
| Gegenpunkt mit fremder ungespeicherter Änderung | Ein nicht zum aktuellen Speichervorgang gehörender, bereits veränderter Gegenpunkt wird ausgeschlossen. | Teilweises Speichern darf keine fremde Vorschauänderung übernehmen. |
| Festes Ziel | Ist nur eine Seite bewegt, übernimmt sie alle XYZ-Koordinaten des unveränderten Gegenpunkts. Sind beide Seiten bewegt, bleibt der gerichtete Start massgebend. | Der gespeicherte Joint erhält exakt gleiche Segmentseiten. |
| XML-Struktur | Zusammenführen löscht keine Segmente, ändert keine Segmentindizes und vereinfacht keine Geometrie. | Die Aktion ändert nur die betroffenen `start`-/`end`-Koordinaten. |
| Gleiches Fence-Design über zwei Placeables | Zwei normale Fence-Placeables werden nur zusammengeführt, wenn beide auf dieselbe aufgelöste Fence-XML zeigen und eine reziprok eindeutige bewegte `end -> start`-Verbindung bilden. | Segment-IDs gelten innerhalb derselben Fence-Definition; reine Namens- oder Koordinatengleichheit genügt nicht. |
| Ziel und Quelle | Das Placeable mit mehr Segmenten bleibt erhalten; bei Gleichstand entscheiden mehr Gates und danach die `end`-Seite. Segmente des entfernten Eintrags werden je nach Verbindungsseite vorangestellt oder angehängt; dessen vollständiger Root-Eintrag wird danach entfernt. | Der grössere beziehungsweise fachlich reichere Eintrag behält seine dauerhafte Identität und Root-Metadaten. Die gerichtete `end -> start`-Reihenfolge bleibt deterministisch; Root-Metadaten des entfernten Eintrags werden nicht übertragen. |
| Gleichzeitige Änderungen | Ein Fence-Placeable-Merge wird nicht mit unabhängigen Placeable-Transform-, Metadaten- oder fremden Fence-Änderungen in derselben Transaktion kombiniert. | Eine XML-Neunummerierung darf keine nicht zugehörige Änderung auf einen verschobenen Schlüssel anwenden. Solche Änderungen sind zuerst separat zu speichern. |

## Gate-Restriktionen

| Regel | Aktuelles Verhalten | Begründung beziehungsweise Status |
| ----- | ------------------- | --------------------------------- |
| Gate am Serienrand | Ein Gate am Start oder Ende einer mehrsegmentigen normalen Serie darf einschnappen. | Beim Verschieben des Gate-Rands folgt die vollständige starre Gate-Einheit. |
| Stationäres Gate als Ziel | Ein bewegter normaler Randpunkt darf auf einen stationären kompatiblen Gate-Rand einschnappen. | Der Gate-Endpunkt bleibt fest; der normale Punkt übernimmt dessen XYZ-Koordinaten. |
| Direkt benachbarte Gates | Zwei Gates desselben Fence-Placeables dürfen direkt `end -> start` verbunden sein und bleiben in einer gemeinsamen Serie. | Der gemeinsame XML-Joint erhält zwei deckungsgleiche gate-lokale Handles, damit beide starren `gate_###`-Einheiten ein vollständiges Partnerpaar behalten. |
| Gate-Breite | Beide Gatepunkte müssen ihren ursprünglichen Abstand mit weniger als `2 mm` Abweichung behalten. | Das Gate darf nicht gestreckt oder gestaucht werden. |
| Gate-Transformation | Translation und Y-Rotation sind erlaubt; Skalierung sowie X-/Z-Neigung werden abgelehnt oder zurückgesetzt. | Die im Fence-XML definierte Gate-Geometrie bleibt gültig. |
| Isoliertes Gate | Ein Gate als eigenständige Einsegment-Serie wird nicht automatisch mit einer anderen Serie verbunden. | Dieser Sonderfall bleibt vorerst bewusst getrennt. |
| Überlagertes Gate | Ein vollständig auf einem fremden Segment liegendes Gate bleibt eine unabhängige Serie. | Das Trägersegment darf beim Verschieben des Gates nicht verändert werden. |
| Fremdes Gate-Placeable | Ein Gate aus einer anderen Fence-Definition bleibt ein eigenes Fence-Placeable und wird nicht zu einer gemeinsamen XML-Serie vereinigt. | Segment-IDs gelten nur innerhalb ihrer zugehörigen Fence-Definition. |
| Stallzaun-Gate | Stallzäune akzeptieren nur Gates ihres eigenen Designs. | Fremde Segment-IDs dürfen nicht in die Husbandry-Fence-Struktur geschrieben werden. |

## Transform- und Speicherrestriktionen

| Regel | Aktuelles Verhalten | Begründung beziehungsweise Status |
| ----- | ------------------- | --------------------------------- |
| Zaunabschnitt-Root | Translation und Y-Rotation sind erlaubt. Skalierung sowie X-/Z-Neigung werden zurückgesetzt. | Alle Segmentseiten bleiben in einer berechenbaren lokalen Ebene. |
| Normaler Fence-Root | Der vollständige normale Zaun darf gemeinsam verschoben und um Y gedreht werden. | Alle zugehörigen Serien werden atomar übernommen. |
| Stallzaun-Root | Der interne Stallzaun-Root und gesperrte Randpunkte dürfen nicht unabhängig bewegt werden. | Nur das Stallobjekt besitzt den vollständigen Transform. |
| Ungültige Koordinaten | Kontrollpunkte mit fehlenden oder ungültigen Segmentkoordinaten bleiben gesperrt. | Das Toolkit erfindet keine Positionen oder Segmentzuordnungen. |
| Begrenzte Punktmenge | Ein Vorschau- oder Speichervorgang darf nur die tatsächlich ausgewählten beziehungsweise erkannten Bewegungspunkte und notwendige Gatepartner übernehmen. | Unbeteiligte Zaunabschnitte bleiben byteinhaltlich unverändert. |
| Atomare Speicherung | Vor jedem XML-Schreibzugriff werden Konfliktprüfung, Backup, Schreiben und Nachverifikation gemeinsam ausgeführt. | Bei einem Fehler bleibt die vorherige XML-Datei wiederherstellbar. |
| Auswahl nach Neuaufbau | Ein verschwindender Randpunkt wird anhand seiner angrenzenden Segmentseite dem neuen Joint zugeordnet. | Scenegraph- und Toolkit-Tree-Auswahl bleiben nachvollziehbar. |

## Bewusst entfernte Einschränkungen

- Die Verbindung ist nicht mehr auf unterschiedliche Zaunserien beschränkt.
- Der Höhenunterschied Y zählt nicht mehr zur 0,5-m-Verbindungstoleranz.
- Das Einschnappen wird nicht mehr erst beim Speichern sichtbar, sondern bereits durch die automatische Vorschauaktualisierung.
- Eine temporär geöffnete, unveränderte Stelle kann ausdrücklich wieder geschlossen werden.

## Weiterhin offene Vereinfachungen

- Gate-Joints besitzen noch keinen eigenen sicheren Öffnungspfad.
- Isolierte Einsegment-Gates werden noch nicht ausdrücklich mit einer normalen Serie gekoppelt.
- `start/start` und `end/end` erfordern weiterhin eine vorgängige ausdrückliche Umkehrung eines Zaunabschnitts.
- Die Toleranz von `0,5 m` ist noch nicht als Einstellung verfügbar.

