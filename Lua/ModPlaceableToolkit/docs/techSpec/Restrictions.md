# Aktuelle Restriktionen des ModPlaceableToolkit

## Zweck

Diese Datei inventarisiert alle fachlichen und technischen Schutzregeln, die eine sichtbare Toolkit-Aktion sperren, abbrechen oder auf einen gültigen Zustand zurücksetzen. Jede Regel nennt den konkreten Schutzgrund und den Weg zurück in einen gültigen Arbeitszustand. Interne Nachverifikationen sind keine zusätzlichen Funktionsgrenzen; sie sichern die hier beschriebenen Regeln während einer atomaren Transaktion ab.

Eine Benutzerfehlermeldung nennt zuerst den konkreten Auslöser und danach nach einem Semikolon die mögliche Abhilfe. Fehler nach einem XML-Schreibversuch melden zusätzlich, ob der automatische Rollback den Ausgangsstand wiederhergestellt hat. Geplante Änderungen werden ausschliesslich in [Tasks.md](Tasks.md) geführt.

## Allgemeine Restriktionen

| Regel | Sperre oder Begrenzung | Schutzgrund | Weg zurück in einen gültigen Zustand |
| ----- | -------------------- | ----------- | ----------------------------------- |
| Dauerhafte Daten | Dauerhaft sind `placeables.xml`, `modDesc.xml` und echte Preplaced-Nodes. Temporäre Vorschauen dürfen nicht als Map-Inhalt veröffentlicht werden. | Verhindert doppelte Objekte und unbeabsichtigte I3D-Inhalte. | Vor der Veröffentlichung `Clear All Previews` ausführen und echte Scenegraph-Änderungen separat als Map speichern. |
| Placeables-XML | Schreibende Aktionen benötigen eine eindeutig auflösbare, les- und schreibbare `placeables.xml`. | Ohne klare Zieldatei ist keine verifizierbare Transaktion möglich. | Die Map-`placeables.xml` mit `Browse XML` auswählen, Zugriffsrechte beziehungsweise Dateisperren korrigieren und die Aktion wiederholen. |
| Externe Änderungen | Weicht die Datei vom gelesenen Snapshot ab, wird der Schreibvorgang vor dem Schreiben abgebrochen. | Verhindert das Überschreiben fremder Änderungen. | `Reload XML Data` ausführen, die externen Änderungen prüfen und die eigene Änderung erneut vornehmen. |
| Backup und Nachverifikation | `placeables.xml` folgt `Preflight → Backup → Revalidate → Write → Verify`. Fehler beim Schreiben oder Verifizieren lösen den automatischen Rollback aus. | Verhindert Teiländerungen und erhält einen wiederherstellbaren Ausgangsstand. | Einen vorhandenen, beschreibbaren Backup-Ordner konfigurieren, Dateisperren beseitigen und nach Prüfung der Rollback-Meldung erneut ausführen. |
| Eindeutige Identität | Fehlende, doppelte oder über ihr Hashsuffix kollidierende generierte IDs blockieren identitätskritische Aktionen. | Verhindert Änderungen am falschen Placeable. | Fehlende IDs mit `Add Missing Unique IDs` ergänzen; Duplikate mit `Validate Data` finden, in XML beziehungsweise Scenegraph eindeutig korrigieren und neu laden. |
| Manuelles Hinzufügen | Der Add-Workflow bildet keine Spielkonfigurationen nach. | Konfigurierte Varianten besitzen fachliche Subelemente, die der Editor-Dialog nicht sicher erzeugen kann. | Die konfigurierte Variante im Spiel erzeugen und mit `Import Savegame` übernehmen. |
| Extrahierte Mods | Mod-Vorschauen und Kataloge benötigen auflösbare Dateien unter `<Extracted Mods Folder>/<ModName>/`; ZIP-Dateien werden nicht direkt verarbeitet. | GE lädt XML-, I3D- und Bilddateien aus dem Dateisystem. | Den Mod entpacken, den gemeinsamen übergeordneten Ordner konfigurieren und eine XML innerhalb des Mod-Unterordners wählen. |
| Temporäre Vorschauen | `Clear All Previews` löscht nur eindeutig mit `mptTemporary` markierte Toolkit-Nodes und fragt bei offenen Änderungen nach Speichern oder Verwerfen. | Schützt echte Preplaced-Nodes und ungespeicherte Arbeit. | Speichern oder ausdrücklich verwerfen; bei einem unmarkierten gleichnamigen Root zuerst dessen Herkunft im Scenegraph klären und den Namenskonflikt ausserhalb des Toolkits beseitigen. |
| Preplaced-Synchronität | Savegame-Import und Preplaced-Konvertierung setzen eine eindeutige Scenegraph-/XML-Zuordnung voraus. | Echte Map-Nodes und `isPreplaced`-Einträge müssen dieselbe Identität besitzen. | `Validate Data` ausführen und fehlende Gegenstücke reparieren oder verwaiste Einträge entfernen; danach XML neu laden. |
| XML-only Preplaced | Ein Preplaced-XML-Eintrag ohne Scenegraph-Node kann nicht automatisch rekonstruiert werden. | Geometrie, Parent, Position und Rotation fehlen in der XML. | Den verwaisten XML-Eintrag über `Validate Data` entfernen oder den vollständigen Scenegraph-Stand aus einer Map-Sicherung wiederherstellen. |
| Preplaced-Transform | Für echte Preplaced-Einträge werden keine `position`- oder `rotation`-Attribute geschrieben. | Der dauerhafte Transform liegt im Scenegraph. | Den echten Node im GE transformieren und die Map speichern; nur freigegebene Metadaten werden über das Toolkit synchronisiert. |
| Optionale Boolean-Werte | Fehlend, explizit `false` und explizit `true` bleiben drei verschiedene Zustände. | Verhindert erfundene Standardwerte. | Im Metadaten-Reiter den gewünschten Zustand ausdrücklich setzen oder das Attribut entfernen. |
| Mehrdeutige Pfade | Nicht eindeutig auflösbare Parent-, XML-, I3D- oder Quellenpfade werden gemeldet und nicht geraten. | Verhindert optisch oder fachlich falsche Vorschauen. | Den gemeldeten Pfad, die Map-/Mod-Quelle oder den Extracted-Mod-Ordner korrigieren und XML neu laden. |
| Dependency-Abgleich | Unbekannte Dependencies bleiben erhalten; entfernt werden nur Leerwerte, Duplikate, die eigene Map und ausdrücklich löschbare, nirgends mehr verwendete Mod-Abhängigkeiten. | Verhindert Selbstabhängigkeit, verlorene Vehicle-Abhängigkeiten und zu aggressive Bereinigung. | Referenzen in `placeables.xml` und `vehicles.xml` korrigieren; unbekannte Einträge nur nach separater fachlicher Prüfung manuell entfernen. |

## Aktionsbezogene Restriktionen

| Aktion | Sperre oder Begrenzung | Schutzgrund | Weg zurück in einen gültigen Zustand |
| ------ | -------------------- | ----------- | ----------------------------------- |
| `Add Mod Placeable` | Akzeptiert nur eine Placeable-XML innerhalb eines konfigurierten entpackten Mod-Unterordners. | Nur daraus können `$moddir$<ModName>/...`, Quelle und Dependency eindeutig abgeleitet werden. | Extracted-Mod-Ordner konfigurieren und die XML unter dem passenden Mod-Unterordner auswählen. |
| `Add Preplaced Reference/Import` | Benötigt genau einen bestehenden permanenten Parent ausserhalb temporärer Toolkit-Nodes und bestehender Preplaced-Objekte sowie ein geladenes Terrain. Die Quelle muss aus Basegame oder aktueller Map stammen. | Verhindert verschachtelte Placeable-Lifecycles, temporäre Parent-Bezüge und ungültige Spawnpositionen. | Einen permanenten Map-Parent auswählen, gegebenenfalls die Map mit Terrain laden und eine Basegame- oder map-relative XML wählen. |
| Stallzaun beim Hinzufügen | Eine angebotene Standard- oder Start-/Endvariante benötigt eine vollständig auflösbare `husbandry.fence`-XML, Segment-IDs und mindestens zwei I3D-Knoten pro Abschnitt. Start-/Endstücke setzen genau einen anpassbaren Abschnitt und eine normale Panel-Definition voraus. | Ohne eindeutige Marker und Panel-Grenzen kann das Toolkit weder Gebäudeanker noch sichere minimale Stücklängen bestimmen. | Die Placeable-/Fence-XML und I3D-Mappings korrigieren; ist nur die Start-/Endvariante nicht eindeutig, Standardzaun oder `Without fence` wählen. |
| `Convert Placeable` | Akzeptiert nur ein geladenes temporäres Basegame- oder Map-Placeable mit eindeutiger Identität. Normale Fences und RiceFields bleiben ausgeschlossen; Husbandries mit Stallzaun sind zulässig. | Nur dieser Pfad kann Quelle, Scenegraph-Node und XML atomar und verlustfrei abbilden. Fence- und RiceField-Daten besitzen eigene Dauerhaftigkeitsmodelle. | Auswahl, IDs und Quelle mit `Validate Data`/Reload korrigieren; für Fences den Zaunworkflow verwenden und RiceFields XML-verwaltet lassen. |
| `Import Savegame` | Quelle und Ziel müssen verschiedene lesbare XML-Dateien ohne fehlende, doppelte oder mehrdeutige Identitäten sein; die Preplaced-Zuordnung der Map muss vorher synchron sein. | Verhindert Selbstimport, Mehrfachzuordnung und Änderungen am falschen Scenegraph-Objekt. | Die Savegame-`placeables.xml` als Quelle wählen, IDs in Quelle und Ziel bereinigen und die Map mit `Validate Data` synchronisieren. |
| `Delete Selected Object` | Benötigt eine eindeutige `uniqueId`, einen unveränderten XML-Snapshot und bei Preplaced-Objekten einen vorhandenen Scenegraph-Node. | XML-Eintrag, Preview und echter Node müssen dasselbe Objekt bezeichnen und gemeinsam entfernt oder zurückgerollt werden. | Fehlende beziehungsweise doppelte IDs bereinigen, XML neu laden und das aktuelle Objekt erneut auswählen. |
| `Save Selected Changes` | Benötigt genau eine geladene, eindeutig zugeordnete Auswahl. Normale Preview-Transforms, Preplaced-Metadaten und Fence-Daten verwenden getrennte Speicherpfade. | Verhindert, dass Scenegraph-Daten in das falsche XML-Modell geschrieben werden. | Das gewünschte Placeable, Gate, den Fencepoint oder Zaunabschnitt neu auswählen; fehlende Quellen beziehungsweise IDs korrigieren und neu laden. |
| RiceField-Vorschau | RiceFields sind sichtbar, aber als World-Space-Vorschau nicht per Placeable-Transform synchronisierbar. | Feldkonturen und Pumpen verwenden eigene Weltkoordinaten statt eines gemeinsamen Placeable-Transforms. | RiceField-Koordinaten ausdrücklich in der XML bearbeiten und danach `Reload XML Data` ausführen. |
| `Reload XML Data` und `Clear All Previews` | Bei erkannten Änderungen wird vor dem Verwerfen eine Speicher- oder Verwerfentscheidung verlangt. | Verhindert stillen Verlust von Preview-Arbeit. | Änderungen speichern, bewusst verwerfen oder die Aktion abbrechen und später erneut ausführen. |
| Fortschrittsaktionen | Es läuft höchstens eine Toolkit-Fortschrittsaufgabe gleichzeitig. | Verhindert konkurrierende Cache-, Preview- und UI-Lifecycles. | Den laufenden Vorgang abschliessen oder abbrechen und danach die nächste Aktion starten. |

## Validierungsgrenzen

| Regel | Sperre oder Begrenzung | Schutzgrund | Weg zurück in einen gültigen Zustand |
| ----- | -------------------- | ----------- | ----------------------------------- |
| Segmentkoordinaten | Fence- und Husbandry-Fence-Segmente benötigen vorhandene, numerisch gültige Start- und Endkoordinaten. Betroffene Punkte und eine vollständige Root-Bewegung bleiben bei ungültigen Daten gesperrt. | Das Toolkit erfindet keine Positionen oder Segmentzuordnungen. | Die gemeldeten `start`-/`end`-Werte in der XML korrigieren und `Reload XML Data` ausführen. |
| Stallzaun-Gebäudeanker | `Validate Data` vergleicht den ersten Stallzaun-`start` und letzten `end` mit den äusseren, über `husbandry.fence.sections` konfigurierten I3D-Markern bei `0,01 m` Topologietoleranz. Eine automatische Korrektur wird bei ungespeicherten Preview-Änderungen nicht ausgeführt. | Nur die äusseren XML-Segmentseiten besitzen eine eindeutige Beziehung zu den Gebäudeankern; offene Scenegraph-Änderungen dürfen beim gezielten Preview-Neuaufbau nicht verloren gehen. | Offene Änderungen zuerst speichern oder mit Reload verwerfen, erneut `Validate Data` ausführen und die gesicherte Korrektur bestätigen. |
| XML-Reihenfolge und Lücken | Eine fortlaufende XML-Segmentreihenfolge oder lückenlose Kette wird ausdrücklich nicht verlangt. | Getrennte und ungeordnet gespeicherte Läufe sind gültige Spieldaten und keine Sperre. | Keine Korrektur nötig; nur eine tatsächlich beabsichtigte Verbindung als eindeutiges `end -> start` herstellen. |
| Gerichtete Topologie | Automatisch verbunden werden nur reziprok eindeutige `end -> start`-Beziehungen innerhalb der jeweiligen Toleranz. | Räumliche Berührung allein belegt weder Richtung noch Zugehörigkeit. | Den passenden End- und Startpunkt eindeutig annähern; konkurrierende Punkte auseinanderbewegen oder einen Abschnitt vorher umkehren. |
| Mehrdeutigkeit und Verzweigung | `start/start`, `end/end`, mehrere Kandidaten und echte Verzweigungen bleiben getrennte, weiterhin bearbeitbare Kontrollpunkte. | Das Toolkit darf keine Richtung oder Verzweigung erraten. | Einen Abschnitt ausdrücklich umkehren oder die Geometrie so trennen, dass genau eine reziproke Zuordnung besteht. |

## Öffnen und Schliessen von Zaunabschnitten

| Regel | Sperre oder Begrenzung | Schutzgrund | Weg zurück in einen gültigen Zustand |
| ----- | -------------------- | ----------- | ----------------------------------- |
| Auswahl | `Open/Close Fence at Point` benötigt genau einen editierbaren normalen Joint-, Start- oder Endpunkt. | Die ausgewählte XML-Segmentseite muss eindeutig sein. | Einen editierbaren Punkt des gewünschten normalen Abschnitts auswählen und die Aktion erneut ausführen. |
| Geschlossenen Abschnitt öffnen | Nur ein normaler Nicht-Gate-Joint eines geschlossenen Abschnitts kann in der Vorschau in `end` und `start` geteilt werden. | Es werden noch keine XML-Daten geschrieben oder Segmente umsortiert; Gate-Einheiten benötigen einen eigenen atomaren Öffnungspfad. | Für einen normalen Ring einen Nicht-Gate-Joint wählen. Einen Gate-Joint geschlossen lassen oder das vollständige Gate verschieben. |
| Temporäre Öffnung schliessen | Eine unveränderte temporäre Öffnung kann ohne XML-Schreibzugriff wieder geschlossen werden. Andere offene Änderungen am selben Fence blockieren diesen Rückbau. | Der ursprüngliche Joint kann nur aus seinem unveränderten Ausgangszustand sicher rekonstruiert werden. | Andere Änderungen speichern oder mit Reload verwerfen und danach einen der beiden Randpunkte erneut auswählen. |
| Dauerhaft offenen Abschnitt schliessen | Ein `end` darf mit einem `start` derselben offenen mehrsegmentigen Zaunserie verbunden werden. | Eine Einsegment-Serie darf nicht versehentlich auf Länge null gefaltet werden. | Den eindeutigen Gegenpunkt innerhalb `0,5 m` bringen und speichern; eine Einsegment-Serie zuerst verlängern. |
| Stallzaun öffnen | Stallzaun-Abschnitte können nicht mit dieser Aktion geöffnet werden. | Stallzäune bleiben an den Transform- und Speicherpfad ihres Stallobjekts gebunden. | Die Husbandry-Fence-Struktur in ihrer Quelle ändern oder einen normalen Fence für einen frei öffnungsfähigen Abschnitt verwenden. |
| Ungespeicherte Änderungen vor dem Öffnen | Ein neuer temporärer Break wird nicht über ungespeicherte Änderungen oder Transformfehler desselben Fence gelegt. | Zwei verschiedene temporäre Zustandsmodelle dürften beim Neuaufbau nicht vermischt werden. | Die bestehenden Änderungen speichern oder mit `Reload XML Data` verwerfen und danach den geschlossenen Joint öffnen. |

## Automatisches Einschnappen und Zusammenführen

| Regel | Sperre oder Begrenzung | Schutzgrund | Weg zurück in einen gültigen Zustand |
| ----- | -------------------- | ----------- | ----------------------------------- |
| Sichtbarer Zeitpunkt | Nach sechs stabilen Frames zeigt die automatische Vorschau den Snap; XML bleibt bis zum Speichern unverändert. | Der Benutzer kann das Ergebnis vor dem Schreibzugriff prüfen. | Bei ausbleibender Aktualisierung die Bewegung abschliessen oder `Update Fence Preview` verwenden. |
| Horizontale Toleranz | Der euklidische Abstand in X/Z darf höchstens `0,5 m` betragen; Y wird nicht begrenzt. | X/Z bilden die horizontale Bodenebene, während die Vorschau einen unplausiblen Höhenverlauf sichtbar macht. | Den bewegten Randpunkt horizontal näher bringen und das sichtbare XYZ-Ergebnis vor dem Speichern prüfen. |
| Richtung | Automatisch verbunden wird nur `end -> start`. | Dadurch bleibt die Segmentrichtung eindeutig. | Einen falsch gerichteten Abschnitt mit `Reverse Fence Section` umkehren. |
| Gleiche Serie | Start und Ende derselben offenen mehrsegmentigen Serie dürfen verbunden werden; eine isolierte Einsegment-Serie nimmt nicht teil. | Ein Ring kann geschlossen werden, ohne ein Einzelsegment auf Länge null zu falten. | Eine Einsegment-Serie zuerst verlängern oder mit einer ausdrücklich unterstützten Strukturaktion bearbeiten. |
| Andere Serie | Randpunkte verschiedener Serien desselben Fence-Placeables dürfen verbunden werden. | Nach dem Speichern entsteht eine gemeinsame gerichtete Serie. | Genau einen kompatiblen End- und Startpunkt innerhalb der Toleranz positionieren. |
| Reziproke Eindeutigkeit | Beide Seiten müssen genau den jeweils anderen kompatiblen Kandidaten besitzen. | Mehrdeutige Verzweigungen werden nicht automatisch geraten. | Konkurrierende Randpunkte auseinanderbewegen, bis genau ein reziprokes Paar verbleibt. |
| Aktuelle Bewegung | Nur ein im aktuellen Vorschau- oder Speichervorgang bewegter, freigegebener Randpunkt löst den Snap aus. | Vorhandene kleine Lücken bleiben unangetastet. | Den beabsichtigten Randpunkt im aktuellen Vorgang ausdrücklich bewegen. |
| Gegenpunkt mit fremder ungespeicherter Änderung | Ein bereits anderweitig veränderter Gegenpunkt wird aus einem partiellen Speichervorgang ausgeschlossen. | Teilweises Speichern darf keine fremde Vorschauänderung übernehmen. | Die fremde Änderung zuerst separat speichern oder verwerfen und danach die Verbindung erneut herstellen. |
| Festes Ziel | Ist nur eine Seite bewegt, übernimmt sie XYZ des unveränderten Gegenpunkts; sind beide bewegt, bleibt der gerichtete Start massgebend. | Der gespeicherte Joint benötigt exakt gleiche Segmentseiten. | Bei einem unerwünschten Ziel eine Seite zurücksetzen und nur die gewünschte Seite bewegen. |
| XML-Struktur | Ein Serien-Snap löscht keine Segmente, ändert keine Segmentindizes und vereinfacht keine Geometrie. | Unbekannte Segmentdaten bleiben unverändert. | Für eine strukturelle Bereinigung eine ausdrückliche Strukturaktion oder kontrollierte XML-Bearbeitung verwenden. |
| Gleiches Fence-Design über zwei Placeables | Ein automatischer Placeable-Merge benötigt zwei normale, nicht-preplaced Fence-Placeables mit derselben aufgelösten Fence-XML und einer reziprok eindeutigen bewegten `end -> start`-Verbindung. | Segment-IDs gelten nur innerhalb derselben Fence-Definition; reine Namens- oder Koordinatengleichheit genügt nicht. | Dasselbe Design verwenden, IDs/Quellen eindeutig machen und nur die beiden vorgesehenen Randpunkte verbinden. |
| Ziel und Quelle | Das segmentreichere Placeable bleibt erhalten; bei Gleichstand entscheiden mehr Gates und danach die `end`-Seite. Root-Metadaten der Quelle werden nicht übertragen. | Die dauerhafte Zielidentität und Segmentreihenfolge bleiben deterministisch. | Gewünschte Root-Metadaten vor dem Merge am voraussichtlichen Ziel pflegen oder die Segment-/Gate-Verteilung bewusst wählen. |
| Gleichzeitige Änderungen | Ein Placeable-Merge wird nicht mit unabhängigen Placeable-Transform-, Metadaten- oder fremden Fence-Änderungen kombiniert. | XML-Neunummerierung darf keine unbeteiligte Änderung auf einen verschobenen Schlüssel anwenden. | Diese Änderungen zuerst separat speichern; danach ausschliesslich den beabsichtigten Merge ausführen. |

## Gate-Restriktionen

| Regel | Sperre oder Begrenzung | Schutzgrund | Weg zurück in einen gültigen Zustand |
| ----- | -------------------- | ----------- | ----------------------------------- |
| Gate am Serienrand | Nur ein Gate am Start oder Ende einer mehrsegmentigen normalen Serie darf automatisch einschnappen. | Beim Verschieben muss die vollständige starre Gate-Einheit mitsamt Partnerpunkt folgen können. | Das Gate als Serienrand einer mehrsegmentigen normalen Serie verwenden oder die Struktur vorher mit normalen Segmenten erweitern. |
| Stationäres Gate als Ziel | Ein bewegter normaler Randpunkt darf auf einen stationären kompatiblen Gate-Rand einschnappen. | Der feste Gate-Endpunkt bewahrt Breite und Gate-Transform. | Den normalen Randpunkt bewegen; das stationäre Gate nicht gleichzeitig verändern. |
| Direkt benachbarte Gates | Zwei Gates desselben Fence-Placeables dürfen direkt `end -> start` verbunden sein. | Zwei deckungsgleiche lokale Handles erhalten beide vollständigen starren Gate-Einheiten. | Beide Gates im selben Design und Placeable eindeutig gerichtet anordnen. |
| Gate-Breite | Beide Gatepunkte müssen ihren ursprünglichen Abstand mit weniger als `2 mm` Abweichung behalten. | Das Gate darf nicht gestreckt oder gestaucht werden. | Die vollständige `gate_###`-Einheit verschieben oder um Y drehen; eine direkte Endpunktverschiebung wird zurückgesetzt. |
| Gate-Transformation | Translation und Y-Rotation sind erlaubt; Skalierung sowie X-/Z-Neigung werden zurückgesetzt. | Die im Fence-XML definierte Gate-Geometrie bleibt gültig. | Skalierung auf `1 1 1` und X-/Z-Rotation auf den erwarteten Wert zurücksetzen; danach erneut aktualisieren oder speichern. |
| Isoliertes Gate | Ein eigenständiges Einsegment-Gate wird nicht automatisch mit einer anderen Serie verbunden. | Ohne normales Nachbarsegment fehlt ein sicherer Partner- und Ownership-Pfad. | Das Gate getrennt lassen oder zuerst innerhalb desselben Designs einen normalen mehrsegmentigen Zusammenhang herstellen. |
| Überlagertes Gate | Ein vollständig auf einem fremden Segment liegendes Gate bleibt eine unabhängige Serie. | Das Trägersegment darf beim Verschieben des Gates nicht verändert werden. | Das Gate an einen echten Serienrand verschieben oder bewusst als unabhängige Überlagerung belassen. |
| Fremdes Gate-Placeable | Ein Gate aus einer anderen Fence-Definition bleibt ein eigenes Fence-Placeable. | Segment-IDs gelten nur innerhalb ihrer Fence-Definition. | Für eine gemeinsame Serie ein Gate des aktuellen Designs wählen; ein fremdes Gate getrennt positionieren. |
| Stallzaun-Gate | Stallzäune akzeptieren nur Gates ihres eigenen Designs. | Fremde Segment-IDs dürfen nicht in die Husbandry-Fence-Struktur geschrieben werden. | Im angebotenen Katalog ein Gate des aktuellen Stallzaun-Designs wählen. |
| Gate einfügen | Der gewählte Randabschnitt muss mindestens der Gate-Breite entsprechen. Ein fremdes Gate benötigt zusätzlich ein verbleibendes normales Segment im bisherigen Fence-Placeable. | Ein Gate darf nicht gestaucht werden; beim fremden Design müssen beide Placeable-Strukturen gültig bleiben. | Ein kürzeres Gate wählen, das Segment verlängern oder vor einem fremden Gate ein weiteres normales Segment ergänzen. |

## Transform- und Speicherrestriktionen

| Regel | Sperre oder Begrenzung | Schutzgrund | Weg zurück in einen gültigen Zustand |
| ----- | -------------------- | ----------- | ----------------------------------- |
| Zaunabschnitt-Root | Translation und Y-Rotation sind erlaubt. Skalierung sowie X-/Z-Neigung werden zurückgesetzt. | Alle Segmentseiten bleiben in einer berechenbaren lokalen Ebene. | Skalierung `1 1 1` und nur die gewünschte Y-Rotation verwenden. |
| Normaler Fence-Root | Der vollständige normale Zaun darf nur bei gültigen Segmentkoordinaten gemeinsam verschoben und um Y gedreht werden. | Alle zugehörigen Serien müssen atomar in dieselbe Welttransformation überführt werden können. | Ungültige Koordinaten in XML korrigieren, neu laden und danach den vollständigen normalen Fence bewegen. |
| Stallzaun-Root | Der interne Stallzaun-Root und gesperrte Randpunkte dürfen nicht unabhängig bewegt werden. | Nur das Stallobjekt besitzt den vollständigen dauerhaften Transform. | Für eine Gesamtbewegung das Stallobjekt verschieben; nur freigegebene innere Punkte beziehungsweise vollständige Gates separat bearbeiten. |
| Begrenzte Punktmenge | Ein Vorschau- oder Speichervorgang übernimmt nur die tatsächlich ausgewählten beziehungsweise erkannten Bewegungspunkte und notwendige Gatepartner. | Unbeteiligte Zaunabschnitte bleiben byteinhaltlich unverändert. | Weitere Änderungen in einem separaten Vorgang auswählen und speichern. |
| Atomare Speicherung | Konfliktprüfung, Backup, Revalidierung, Schreiben und Nachverifikation werden gemeinsam ausgeführt. | Bei einem Fehler bleibt die vorherige XML-Datei wiederherstellbar. | Die gemeldete Quelle des Abbruchs beheben, den Rollback-Status prüfen, XML neu laden und erneut speichern. |
| Auswahl nach Neuaufbau | Ein verschwindender Randpunkt wird anhand seiner angrenzenden Segmentseite dem neuen Joint zugeordnet. | Scenegraph- und Toolkit-Tree-Auswahl bleiben nachvollziehbar. | Falls die gespeicherte Seite nicht mehr existiert, den neu aufgebauten Zaun im Tree erneut auswählen. |

Stallzaun- und Gate-Schutzregeln wurden bei dieser Inventur nicht gelockert. Ihre gültigen Bearbeitungen sind bereits an atomare Speicherpfade gebunden; neue Ausnahmen benötigen weiterhin einen eigenen realen GE-Nachweis.

## Bewusst entfernte Einschränkungen

- Zulässige offene Änderungen blockieren `Insert Segment`, `Insert Gate`, `Insert New Fence Section` und `Reverse Fence Section` nicht mehr pauschal. Der betroffene Fence wird zuerst atomar gespeichert und die Auswahl über stabile Segmentseiten beziehungsweise den Serienschlüssel wiederhergestellt.
- Das unmittelbar zu löschende Zaunelement wird nicht mehr vorsorglich gespeichert. Andere offene Änderungen desselben Placeables bleiben über den partiellen Speicher- und Neuaufbaupfad geschützt.
- Das letzte Segment eines normalen temporären Fence-Placeables wird nicht mehr als unlöschbar gemeldet; die Aktion löscht stattdessen das vollständige Fence-Placeable atomar. Stallzäune und echte Preplaced-Placeables bleiben von dieser Ausnahme ausgeschlossen.
- Ein Zaunabschnitt mit Gate kann umgekehrt werden, weil Start und Ende jedes vollständigen Segment-Teilbaums atomar getauscht werden.
- Die Verbindung ist nicht mehr auf unterschiedliche Zaunserien beschränkt.
- Der Höhenunterschied Y zählt nicht mehr zur 0,5-m-Verbindungstoleranz.
- Das Einschnappen wird nicht mehr erst beim Speichern sichtbar, sondern bereits durch die automatische Vorschauaktualisierung.
- Eine temporär geöffnete, unveränderte Stelle kann ausdrücklich wieder geschlossen werden.

Die aktuelle Quellprüfung fand keine weitere Sperre, deren Schutzgrund durch die vorhandenen atomaren Speicher-, Identitäts- oder Wiederherstellungspfade entfallen ist. Insbesondere bleiben die Parent-, Preplaced-, Stallzaun-, Gate-, Mehrdeutigkeits- und Quelldatenregeln auf den jeweils gefährlichen Fall begrenzt.

## Weiterhin offene Vereinfachungen

- Gate-Joints besitzen noch keinen eigenen sicheren Öffnungspfad.
- Isolierte Einsegment-Gates werden noch nicht ausdrücklich mit einer normalen Serie gekoppelt.
- `start/start` und `end/end` erfordern weiterhin eine vorgängige ausdrückliche Umkehrung eines Zaunabschnitts.
- Die Toleranz von `0,5 m` ist noch nicht als Einstellung verfügbar.

Diese Punkte sind fehlende Erweiterungen und keine pauschalen Sperren eines bereits sicheren Arbeitsablaufs.

## Prüfgrundlage

Die Inventur wurde gegen alle Produktionsmodule unter `MPTModules`, die sichtbaren Aktionen in `ModPlaceableToolkit.lua`, die technischen Spezifikationen und die registrierten Smoke-Tests in `Lua/Testing/Test.lua` abgeglichen. Der Test `Restriction messages name the recovery path` prüft exemplarisch die Rückweg-Hinweise für Mod-Quellen, ID-Kollisionen, Gate-Kontext, Gate-Joints, nicht passende Zaunränder und die Savegame-Quelle.

Statische Prüfungen belegen Meldungstexte und Guard-Zweige. Das tatsächliche Verhalten von Auswahl, automatischem Reset, Dialogen und atomarem Schreiben bleibt getrennt im GIANTS Editor zu prüfen; `Reload XML Data` ersetzt nach Lua-Änderungen keinen vollständigen Toolkit- oder GE-Neustart.

