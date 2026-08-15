# Changelog

Alle fachlich relevanten Änderungen am ModPlaceableToolkit werden ab diesem Stand in dieser Datei dokumentiert.

## 2026-08-15

- **Changed:** Fencepoints, Gates, Zaunabschnitte und normale Fence-Roots aktualisieren ihre Vorschaugeometrie nach einem stabilen Transformzustand automatisch, ohne die XML zu speichern. Strukturaktionen übernehmen offene Änderungen desselben Zauns vorab über den atomaren Speicherpfad, statt die zulässige Bearbeitung pauschal zu blockieren.
- **Added:** `Reverse Fence Section` kehrt einen eindeutig gerichteten normalen Zaunabschnitt atomar um, erhält Segmentindizes und unbekannte XML-Daten und stellt Vorschau sowie Auswahl gezielt wieder her. Abschnitte mit Gates oder mehrdeutiger Topologie bleiben geschützt.
- **Fixed:** Partielle Fence-Tree-Aktualisierungen erhalten die Auswahl von Placeable, Fencepoint, Gate oder Zaunabschnitt. Gate- und Abschnittseinfügungen aktualisieren nur betroffene Einträge; ein verspäteter Auswahlauftrag überschreibt keinen zwischenzeitlichen Benutzerwechsel mehr.
- **Changed:** Fence-Preview-Roots sind wie normale Placeable-Vorschauen gesperrt, damit ein Klick auf erzeugte Geometrie den fachlichen `mptPreview_*`-Root statt einer internen Geometriegruppe auswählt.
- **Changed:** Der Gate-Dialog ist mindestens 560 Pixel hoch, löst verfügbare `$l10n_...`-Store-Namen auf und zeigt nach Möglichkeit das Store-Icon des gewählten Zauns mit Text-Fallback.
- **Changed:** `Load Selected Preview` heisst nun `Retry Selected Preview` und beschreibt damit seinen verbleibenden Zweck als gezielter Wiederherstellungspfad für fehlgeschlagene oder wieder verfügbare Quellen. Die partielle Tree-Aktualisierung bleibt erhalten.
- **Changed:** Toolkit-eigene Konsolenausgaben verwenden einheitlich das Präfix `[MPT]`.
- **Docs:** Aufgabenstand, README und die gebündelte manuelle GE-Abnahme T71 wurden aktualisiert.

## 2026-08-14

- **Fixed:** Neu eingefügte Gates und Zaunabschnitte werden im Toolkit-Tree sichtbar gemacht, indem ihre eingeklappten Zaun- beziehungsweise Abschnittseltern vor der Auswahl geöffnet werden. Beide Strukturpfade kombinieren ausserdem die sofortige Scenegraph-Auswahl des funktionierenden Fencepoint-Ablaufs mit dem verzögerten Nachlauf gegen nachgelagerte GE-Auswahlereignisse.
- **Fixed:** `Insert New Fence Section` verwendet jetzt denselben Kamera-/Terrain-Spawnpunkt wie `Add Placeable`, damit der neue 2-m-Zaunabschnitt im anvisierten sichtbaren Bereich statt am Ursprung des ausgewählten Abschnitts entsteht.
- **Fixed:** `Update Fence Preview` übergibt bei einem ausgewählten Fencepoint nur noch genau diesen Punkt an die Übernahmelogik; bei einem Gate wird ausschliesslich der notwendige Partner ergänzt. Der Einzelpunktpfad kann dadurch nicht mehr alle sonstigen beobachteten Abweichungen desselben Zauns als beispielsweise `65 moved point(s)` übernehmen und anschliessend speichern.
- **Changed:** Ein verschobener Fencepoint, ein Gate oder Zaunabschnitt kann direkt mit `Delete Segment at Point` entfernt werden. Änderungen, die ausschliesslich zum gelöschten Element gehören, werden nicht mehr unnötig vorab gespeichert; nur echte andere Änderungen desselben Placeables müssen vor dem partiellen Neuaufbau weiterhin gespeichert oder verworfen werden. `Insert Segment at Point` übernimmt vorhandene Änderungen weiterhin automatisch über den atomaren Backup-Pfad.
- **Changed:** `Delete Segment at Point` verarbeitet neben Fencepoints auch ausgewählte vollständige Gates und `fenceSeries_###`-Zaunabschnitte. Ein innerer Fencepoint wird sicher verschmolzen; bei einem Start- oder Endpunkt verschwindet der ausgewählte Randpunkt samt Randsegment, ohne den Nachbarpunkt an die alte Aussenposition zu ziehen. Gate- und Abschnittsauswahl entfernen ausschliesslich die zugeordneten XML-Segmente in einer atomaren Transaktion.
- **Added:** `Insert New Fence Section` erstellt im ausgewählten normalen Zaun einen unabhängigen Zaunabschnitt mit genau einem 2 m langen Standardsegment und selektiert dessen neuen Abschnitts-Root.
- **Changed:** Wird über `Add Mod Placeable`, `Add Placeable (Reference)` oder `Add Placeable (Import)` eine Fence-Definition gewählt, entsteht ein normaler Fence-Eintrag mit einem ersten 2-m-Zaunabschnitt statt eines leeren beziehungsweise ungeeigneten Preplaced-Eintrags.
- **Added:** Das GE-Smoke-Fixture prüft die atomare Löschung ausgewählter Gates und Zaunabschnitte sowie das Einfügen eines unabhängigen 2-m-Zaunabschnitts.

## 2026-08-13

- **Fixed:** Jeder `fenceSeries_###`-Root liegt im neutralen Zustand am Startpunkt seines Zaunabschnitts und ist entlang dessen erstem Segment um Y gedreht. Das Transform-Gizmo erscheint dadurch am bearbeiteten Abschnitt mit der passenden Orientierung statt am Start des gesamten Zauns.
- **Changed:** Zaunabschnitte erscheinen im Toolkit-Tree kompakt als `Zaunabs. ###`. Das Einklappen erfolgt erst nach dem Anhängen ihrer Fencepoints und Gates, damit der echte GE-Tree die Gruppen nicht beim weiteren Aufbau wieder öffnet.
- **Changed:** Die farbigen Zusatzlinien vollständig überlagerter Zaunabschnitte erhalten neben der bestehenden Höhentrennung einen seitlichen Versatz von je `4 cm`.
- **Fixed:** Unveränderte startverankerte Abschnitts-Roots werden mit einer kleinen Transformtoleranz und normalisierter Y-Winkeldifferenz geprüft. Gleichwertige Euler-Winkel oder Rundungsabweichungen markieren nach dem Laden nicht mehr sämtliche Abschnittspunkte als geändert.
- **Changed:** Überlagerungen werden statt einzelner Farbstriche als rechteckige Farbumrandungen mit unterschiedlicher Breite sowie Seiten- und Höhenversatz dargestellt.
- **Fixed:** Das UI-Fixture leert die native GE-Auswahl, bevor es das zuvor ausgewählte synthetische Gate und seine Preview-Nodes löscht. Dadurch bleibt kein ungültiger Auswahlverweis für den folgenden Fence-Test zurück.
- **Fixed:** Ein abweichender interner Sollwert des Abschnitts-Roots markiert nicht mehr pauschal alle zugeordneten Fencepoints als geändert. Entscheidend ist nun zusätzlich die effektiv beobachtete Weltposition jedes Punkts.
- **Changed:** Beim erneuten Öffnen des Toolkits wird ein bereits vollständig geladener Preview-Satz derselben Szene und `placeables.xml` wiederverwendet, ohne den Ladefortschritt nochmals zu starten.
- **Changed:** Ja-/Nein- und Auswahldialoge schreiben Titel, Fragetext und verfügbare Antworten zusätzlich in die GE-Konsole.
- **Fixed:** Die neutralen Translationen und Y-Rotationen der Abschnitts-Roots werden mit neun statt drei Dezimalstellen gespeichert. Koordinatenumrechnungen erzeugen dadurch über lange Zaunabschnitte keinen scheinbaren Positionsversatz mehr.
- **Fixed:** Beim Speichern werden nur noch die zuvor als bewegt erkannten Fencepoints übernommen. Eine Meldung über 21 Kandidaten kann dadurch nicht mehr nachträglich auf sämtliche 973 Punkte mehrerer Zäune anwachsen; bei Gates wird lediglich der notwendige Partnerpunkt ergänzt.
- **Fixed:** Ist beim Speichern ein `fenceSeries_###`-Node ausgewählt, werden Runtime-Key und Abschnittsindex vor dem Preview-Rebuild gesichert. Nach Cache-Reload und Tree-Aufbau werden der neue Abschnitts-Node im Scenegraph und `Zaunabs. ###` im Toolkit-Tree wieder ausgewählt. Dies gilt sowohl für `Save All Changes` als auch für den separaten Zaunpfad von `Save Selected Changes`.

## 2026-08-12

- **Changed:** Der vollständige GE-Smoke-Test bestätigte die Zaunzug-Fixtures und die bereinigte Scenegraph-Auswahl mit `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`; der vorherige native Absturz trat nicht mehr auf.
- **Fixed:** Das neue Zaunzug-Tree-Fixture leert die GE-Auswahl, bevor es seinen ausgewählten synthetischen `fenceSeries_###`-Node löscht. Dadurch bleibt kein ungültiger nativer Auswahlverweis für den folgenden Fence-Test zurück, der GE zuvor mit `0xc0000005` zum Absturz brachte.
- **Fixed:** Die Erkennung eines vollständig auf einem fremden Segment liegenden Gates übernimmt wieder alle drei Rückgabewerte von `parseVec3`. Der Hintergrundlader bricht dadurch nicht mehr bei der ersten Gate-Prüfung mit einer Subtraktion auf `nil` ab.
- **Changed:** Die Zauntopologie bildet nur noch reziprok eindeutige gerichtete `end → start`-Verbindungen als Joint. `start/start`, `end/end`, mehrdeutige Verzweigungen und räumliche Berührungen bleiben als unabhängige editierbare Segmentseiten erhalten.
- **Added:** Jeder maximale gerichtete Zaunzug besitzt einen eigenen `fenceSeries_###`-Preview-Root und erscheint im Toolkit-Tree als `Zaunzug ###`. Translation und Y-Rotation wirken ausschliesslich auf die zugeordneten Segmente; X-/Z-Neigung und Skalierung werden zurückgesetzt.
- **Changed:** `Save Selected Changes` begrenzt Übernahme und XML-Schreibgruppe bei einem ausgewählten Zaunzug auf dessen eigene Kontrollpunkte; ungespeicherte Änderungen anderer Zaunzüge bleiben ausgenommen.
- **Fixed:** Ein vollständig auf einem fremden normalen Segment liegendes Gate bildet einen eigenen Zaunzug. Seine starre Gate-Einheit und der darunterliegende normale Joint beeinflussen einander beim Verschieben und Speichern nicht.
- **Changed:** Überlagerte Teilstrecken erhalten pro beteiligtem Zaunzug eine stabile Zusatzlinie in Magenta, Orange-Rot, Grün oder Violett auf leicht unterschiedlicher Höhe; Gelb bleibt der GE-Auswahl vorbehalten.
- **Added:** Synthetische Topologie-Fixtures prüfen eindeutige Ketten, gleichgerichtete Endkontakte, Dreiweg-Verzweigungen, enthaltene Gates sowie serienbegrenzte Transformationen.

## 2026-08-11

- **Docs:** Das neue Zaunzug-Zielmodell trennt räumliche Berührungen von logischen `end → start`-Verbindungen, definiert unabhängige Zaunzug-Roots und Kontrollpunkte sowie eine spätere ausdrückliche Zusammenführung kompatibler Zaunzüge.
- **Changed:** Nach dem Gate-Neuaufbau versucht das Toolkit, den neuen `gate_###`-Node über zwei GE-Draw-Zyklen auszuwählen und gegen eine verspätete Leer-Auswahl zu bestätigen. Der reale Test vom 2026-08-11 zeigt, dass das eingefügte Gate damit noch nicht zuverlässig ausgewählt wird; der Auswahl-Nachlauf bleibt ein Zwischenstand für die weitere Diagnose.
- **Fixed:** Das Gate-Smoke-Fixture erstellt seinen temporären Backup-Ordner vor der atomaren XML-Transaktion. Die Gate-Prüfung bricht dadurch nicht mehr vor ihrer eigentlichen Schreib- und Verifikationslogik mit `Could not copy source XML: nil` ab.

## 2026-08-10

- **Fixed:** Vor dem Gate-Preview-Neuaufbau wird die Auswahl wie bei den stabilen Segmentaktionen geschützt geleert. Der anschliessend neu erzeugte `gate_###`-Node kann dadurch gezielt in Toolkit-Tree und Scenegraph ausgewählt werden, ohne dass der gelöschte frühere Fencepoint die Auswahl verzögert zurücksetzt.
- **Fixed:** Die rekursive Map- und Mod-Suche verarbeitet die von `Files.getFilesRecursive` gelieferten GE-Dateieinträge über deren `path`-Feld und ignoriert Verzeichnisse. Der Katalog übergibt nicht mehr irrtümlich eine Eintragstabelle an `string.lower`.
- **Fixed:** Native XML-Handles des Gate-Katalogs werden über den bestehenden `MPTXmlTransaction.closeXml`-Pfad freigegeben. Der in GE nicht vorhandene Aufruf `deleteXMLFile` bricht den Katalog nach dem ersten erfolgreich gelesenen Fence nicht mehr ab.
- **Fixed:** Die rekursive Gate-Suche liest Fence-Kandidaten mit dem nativen XML-Handle, ohne die für Placeable-Vererbung vorgesehene `XMLFile`-Initialisierung auszulösen. Dadurch kann eine fremde XML mit `parentFile` und fehlendem GE-Basisverzeichnis den gesamten Gate-Katalog nicht mehr in `XMLFile.initInheritance` abbrechen.
- **Fixed:** Toolkit und Smoke-Test laden die nicht mehrfach ausführbaren GIANTS-Kernmodule `XMLFile`, `XMLManager` und `Files` innerhalb derselben GE-Lua-Sitzung nur noch, wenn sie noch nicht vorhanden sind. Dadurch werden deren globale Tabellen bei einem erneuten Skriptstart nicht mehr durch einen abbrechenden zweiten `source`-Aufruf unvollständig überschrieben.
- **Fixed:** Der Gate-Katalog löst `$dataS`, `$data`, `$mapdir$`, absolute und relative StoreItem-Pfade deterministisch mit dem beim Toolkit-Start gesicherten Basisverzeichnis auf. Er verwendet dafür nicht mehr das in diesem GE-Callback unzuverlässige `Utils.getFilename`; die wiederholten Abbrüche mit `attempt to concatenate nil with string` entfallen damit für den gesamten Katalogpfad.
- **Added:** `Insert Gate at Point` zeigt die verfügbaren Tore des aktuellen Zauns sowie anderer Basegame-, Map- und extrahierter Mod-Zäune in einem abbrechbaren Auswahldialog mit klarer Herkunftskennzeichnung an.
- **Added:** Ein ausgewähltes Tor ersetzt mit seiner fest definierten Breite den Anfang beziehungsweise das Ende des angrenzenden Segments. Tore des aktuellen Designs werden in den bestehenden Zaunzug eingefügt; fremde Tore entstehen als eigenes Einsegment-Fence-Placeable und ergänzen bei Mod-Quellen die erforderliche Abhängigkeit.
- **Changed:** Stallzäune bieten beim Gate-Einfügen ausschliesslich Tore ihrer eigenen Fence-Definition an. Zu kurze Segmente, Gate-Punkte, ungespeicherte Änderungen, eine während des Dialogs geänderte Auswahl und externe XML-Änderungen werden vor dem Schreiben abgelehnt.

## 2026-08-09

- **Fixed:** Die initiale UI-Auswertung meldet geladene Testkarte A-Objekte nicht mehr vorzeitig als `MISSING_PREVIEW`. Validierungswarnungen werden erst nach Abschluss des Hintergrund-Ladevorgangs beziehungsweise des synchronen Fallbacks ausgegeben; die reale Abnahme T67 ist erfolgreich bestanden.
- **Docs:** Die separate XML-Sortierkorrektur für Zaunsegmente und eine platzsparendere Toolbar-Struktur mit noch zu bewertenden einklappbaren Gruppen oder Tabs sind als offene Folgearbeiten festgehalten.
- **Changed:** Die reale Testkarte B-Abnahme T66 für das inkrementelle Hintergrund-Laden ist vollständig bestanden. Hauptfenster und Fortschrittsdialog wurden korrekt angezeigt; 375 Placeables, 8 Stallzäune und 137 dynamische Teile luden ohne Fehler, anschliessend bestand der bereinigte Smoke-Test mit `36 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Changed:** Das Toolkit-Hauptfenster erscheint vor dem initialen Vorschauaufbau. Placeables, dynamische Teile und Stallzäune werden danach in kleinen Paketen über den GE-Update-Loop geladen und in einem nativen Fortschrittsdialog angezeigt; der generische Fortschritts-Task kann auch von weiteren längeren Aktionen verwendet werden.
- **Changed:** Die reale Testkarte B-Abnahme für den präzisen Stallzaun-Reset ist erfolgreich: Nach dem automatischen Root-Reset wurden keine Kontrollpunkte mehr als geändert erkannt und `Clear All Previews` zeigte keinen unnötigen Speicherdialog.
- **Fixed:** Das Zurücksetzen eines intern verschobenen oder gedrehten Stallzaun-Roots bewahrt seinen Vorschau-Transform mit hoher interner Genauigkeit. Dadurch werden entfernte Kontrollpunkte nach dem Reset nicht mehr durch Rundungsabweichungen als verschoben übernommen und `Clear All Previews` fragt nicht fälschlich nach deren Speicherung.
- **Changed:** Die reale Testkarte B-Abnahme T64 für das automatische Zurücksetzen sämtlicher gesperrter Zaun-Transforms ist vollständig bestanden.
- **Changed:** Abgelehnte Zaun-Transforms werden automatisch auf den letzten gültigen Vorschauzustand zurückgesetzt. Gate-Breitenänderungen, verzogene Gate-Endpunkte, Gate- und Zaun-Skalierungen sowie Ganzzaunbewegungen bei ungültiger Segmentkette bleiben nicht mehr im Scenegraph stehen; zulässige Translation und Y-Rotation bleiben bei einer isolierten Skalierungs- oder Neigungskorrektur erhalten. Eine erfolgreich restaurierte Gate-Breite oder -Skalierung wird als Warnung gemeldet und lässt `Update Fence Preview` weiterlaufen, statt den bereits korrigierten Vorgang fälschlich als Fehler zu beenden.
- **Changed:** Die reale Testkarte B-Abnahme T63 für terrainausgerichtete Stallzaun-Roots und Kontrollpunkte, unveränderte XML-Höhen, Punkt- und Stallbewegungen sowie Gate-Drehungen um einen positionsgleichen Endpunkt ist vollständig bestanden.
- **Fixed:** Ein Gate kann um einen unveränderten Endpunkt gedreht und gespeichert werden. Die Gate-Prüfung validiert weiterhin das vollständige Partnerpaar und seine konstante Breite, verlangt aber nicht mehr fälschlich, dass der positionsgleiche Drehpunkt selbst als geändert gespeichert wird.
- **Fixed:** Der interne Preview-Root eines Stallzauns und seine Nicht-Gate-Kontrollpunkte liegen in der Vorschau auf Terrainhöhe statt auf einer abweichenden rohen XML-Y-Höhe. Eine gespeicherte XML-Koordinate wird dadurch allein nicht verändert; echte Punkt- und Stallbewegungen werden als Delta zur visuellen Ausgangsposition übertragen.
- **Changed:** Die reale Testkarte B-Abnahme T62 für reihenfolgeunabhängige Zauntopologie, getrennte grosse Lücken sowie Segmentbearbeitung an nicht aufeinanderfolgenden XML-Segmenten ist vollständig bestanden.
- **Fixed:** Die Zauntopologie wird unabhängig von der Reihenfolge der Segmentelemente in der XML aus räumlich passenden Start-/Endseiten aufgebaut. Der Cache ordnet zusammenhängende Läufe topologisch, behält aber die originalen XML-Indizes für Speichern sowie Segmentbearbeitung; echte grosse Lücken bleiben getrennte editierbare Laufgrenzen und mehrdeutige Verzweigungen gesperrt.
- **Changed:** Einfügen und Löschen unterstützen auch Joints, deren angrenzende Segmente in der XML nicht direkt aufeinanderfolgen. Die Auswahlwiederherstellung verwendet dafür die räumliche Zielposition statt einer angenommenen Listenposition.
- **Changed:** Die reale Testkarte B-Abnahme T61 ist vollständig bestanden. Partieller Preview- und Toolkit-Tree-Neuaufbau, Auswahl, Gate-Jump, Statusfarben sowie Clear-, Load-, Save-, Boolean- und Segmentaktionen funktionierten wie vorgesehen. Der abschliessende Smoke-Test bestand mit `35 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- **Changed:** `Clear All Previews` aktualisiert nach Speichern oder Verwerfen nur die vorhandenen Tree-Roots und entfernt gezielt deren Zaun-Unterbäume. Ein vollständiger Toolkit-Tree-Neuaufbau entfällt im Erfolgsfall.
- **Changed:** `Load Selected Preview`, `Save Selected Changes` und die optionalen Boolean-Aktionen aktualisieren den betroffenen Tree-Eintrag partiell. Konvertieren und Löschen behalten wegen ihrer tatsächlichen Root-, Parent- und Indexänderungen den strukturellen Neuaufbau.
- **Changed:** Segment-Einfügen und -Löschen ersetzen im Toolkit-Tree nur noch den Unterbaum des betroffenen normalen oder eingebetteten Stallzauns und stellen danach die Fencepoint-Auswahl wieder her.
- **Fixed:** Stall-Roots verwenden wieder die normale grüne Objekt-Statusfarbe. Nur geladene normale Zaun-Roots und Zaun-Unterknoten sind braun; nach `Clear All Previews` werden nicht geladene normale Zäune wie andere ungeladene Objekte gelb.
- **Fixed:** Das Segment-Smoke-Fixture verwendet für einen restaurierten Joint die durch die neue Vorgänger-Semantik tatsächlich entstandene Mittelpunktposition. Der produktive XML-Konfliktschutz bleibt unverändert streng.
- **Changed:** `Jump Fence Points` steuert neben einzelnen Fencepoints nun auch Gates, da beide zur Zaunbearbeitung gehören. Beim Aktivieren gilt der sofortige Kamerasprung ebenfalls für ein bereits ausgewähltes Gate.
- **Changed:** `Insert Segment at Point` teilt an einem inneren Joint das davorliegende Segment. Dadurch lässt sich beispielsweise zwischen `gate_002` und `fencePoint_004_joint` ein Punkt einfügen, indem `fencePoint_004_joint` ausgewählt wird; Startpunkte teilen weiterhin das erste und Endpunkte das letzte Segment.
- **Changed:** Geladene normale Fence-Roots, die Stallzaun-Untergruppe `Fence`, Fencepoints und Gates verwenden im Toolkit-Tree exakt dasselbe helle Braun wie die Buttons der Gruppe `Fence Editing`.
- **Changed:** `Update Fence Preview` baut den Toolkit-Tree bei unveränderter Punktstruktur nicht mehr neu auf. Nach dem gezielten Geometrieaufbau werden nur die ersetzten `gate_###`-Node-Referenzen im bestehenden Tree aktualisiert.
- **Added:** `Jump to` springt beim Aktivieren sofort zur aktuellen Auswahl. Der neue pro Map gespeicherte Schalter `Jump Fence Points` kann Kamerasprünge für Zaunelemente separat deaktivieren, während Placeables und Parent-Gruppen weiterhin automatisch eingerahmt werden.
- **Changed:** `Insert Segment at Point` unterstützt neben inneren Joints auch offene Start- und Endpunkte. Es teilt dort das erste beziehungsweise letzte Segment am Mittelpunkt und selektiert den neu entstandenen Joint.
- **Changed:** Nach dem Einfügen oder Löschen eines Zaunsegments wird nur noch der betroffene Cacheeintrag aus dem verifizierten Transaktionsergebnis aktualisiert und die Geometrie samt Kontrollpunkten dieses normalen oder eingebetteten Stallzauns neu aufgebaut. Alle anderen Vorschauen und deren ungespeicherte Änderungen bleiben erhalten; die Konsole bestätigt den partiellen Neuaufbau mit dem Runtime-Schlüssel des Zauns.
- **Changed:** Die Toolbar bündelt `Update Fence Preview`, `Insert Segment at Point` und `Delete Segment at Point` in der eigenen hellbraunen Gruppe `Fence Editing`.
- **Changed:** Die reale Testkarte B-Abnahme T60 ist vollständig bestanden. Einfügen und Löschen von Segmenten an inneren Joints sowie offenen Start- und Endpunkten funktionierte bei normalen und eingebetteten Stallzäunen einschliesslich Backups, Preview-Neuaufbau und Auswahlwiederherstellung. Der letzte Joint übernahm beim Löschen eines Endpunkts wie vorgesehen dessen bisherige Aussenposition und wurde zum neuen Endpunkt; der symmetrische Startfall verhielt sich entsprechend. Der abschliessende Smoke-Test bestand mit `35 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- **Added:** `Delete Segment at Point` führt auch die beiden verbundenen Randsegmente an einem editierbaren Start- oder Endpunkt zusammen. Der angrenzende Joint übernimmt die Position des gelöschten äusseren Punkts und wird beim Preview-Neuaufbau zum neuen Start- beziehungsweise Endpunkt; einzelne beziehungsweise isolierte Randsegmente bleiben geschützt.
- **Changed:** Stallzäune verwenden für eindeutige offene Start-, End- und Unterbruchpunkte dieselbe editierbare Punktlogik wie normale Zäune. Die Stallzaun-Sonderbehandlung sperrt weiterhin den internen Preview-Root und eine unabhängige Ganzzaunbewegung, nicht mehr jedoch einzelne eindeutige Segmentenden.
- **Fixed:** Nach der Scenegraph-Neuindexierung behalten normale und Stallzaun-Joints ihre Punktart. Die Segmentaktionen erkennen einen editierbaren Nicht-Gate-Joint zusätzlich über seine beiden aufeinanderfolgenden Segmentseiten und lehnen ihn nicht mehr wegen eines zuvor verlorenen internen `kind`-Werts ab.
- **Added:** An einem selektierten editierbaren Nicht-Gate-Joint kann das angrenzende Segment atomar am Mittelpunkt geteilt oder der Joint durch Zusammenführen zweier gleichartiger Segmente entfernt werden. Beide Aktionen erstellen ein XML-Backup, erhalten unbekannte Segmentattribute und Unterelemente, bauen die Vorschauen neu auf und selektieren den neuen beziehungsweise nächstgelegenen verbleibenden Steuerpunkt.
- **Changed:** Strukturelle Zaunbearbeitungen werden bei ungespeicherten Änderungen, Gates, offenen oder gesperrten Punkten sowie unterschiedlichen Segmentdefinitionen sicher abgelehnt.

## 2026-08-08

- **Changed:** Die realen Testkarte B-Abnahmen T58 und T59 sind vollständig bestanden. Normale und Stallzaun-Gates, getrennte Läufe, Auswahl, Transformationen, Schutzpfade, atomarer Save, Konfliktschutz und Reload wurden bestätigt; der abschliessende Smoke-Test bestand mit `34 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- **Changed:** Stallzaun-Gates verwenden jetzt dieselbe vollständige bewegliche `gate_###`-Einheit wie normale Gates. Nur der Stallzaun-Root und reine Zaun-Start/-Endpunkte behalten die stallspezifische Bewegungssperre. Ein durch eine räumliche Lücke abgesetztes Gate bleibt eine vollständige Gate-Einheit; andere Stallzaun-Laufgrenzen bleiben gesperrt.
- **Fixed:** Die Topologieerkennung verbindet auf 1 cm tolerierte Segmentübergänge, ohne die millimetergenaue Änderungs- und Speichererkennung zu lockern. Dadurch bleibt das um 1 mm abweichende `GATE4m` von `placeableeff6e01b78f032571f46e517b065e8f6` eine vollständige Gate-Einheit, während die 26,3 bis 69,1 cm grossen Unterbrüche des Testkarte B-Schweinestalls getrennte Läufe bleiben.
- **Fixed:** Der XML-Konfliktschutz merkt sich bei einem toleriert verbundenen Kontrollpunkt die ursprüngliche Endkoordinate des vorherigen und die ursprüngliche Startkoordinate des folgenden Segments getrennt. Dadurch blockiert ein bereits in der Map vorhandener 1-mm-Unterschied Reload oder Clear nicht mehr fälschlich als externe Koordinatenänderung; echte externe Änderungen bleiben geschützt.
- **Fixed:** Der Smoke-Test erkennt ausdrücklich, wenn `Test.lua` neuer als das bereits im GE geladene `MPTFencePreview`-Modul ist, und fordert dann einen vollständigen Toolkit-Script-Neustart statt irreführend einen verlorenen XML-Ausgangswert zu melden.
- **Fixed:** Das Gate-Tree-Fixture prüft die bestehende Fencepoint-Auswahl, bevor es das simulierte Punktmodell durch ein vollständiges Gate ersetzt. Dadurch scheitert der Smoke-Test nicht mehr an einem bereits absichtlich entfernten Tree-Eintrag.
- **Fixed:** Normale `newFence`-Einträge behandeln jede durch eine räumliche Lücke getrennte Segmentfolge als eigenen Zaunzug mit editierbaren offenen Enden. Dadurch bleiben Gates am Ende eines Teilstücks und vollständig isolierte Gates als starre `gate_###`-Einheit verschiebbar und um Y drehbar; Stallzaun-Grenzen bleiben gesperrt.
- **Fixed:** Der Toolkit-Tree zeigt ein editierbares Gate deckungsgleich zum Scenegraph genau einmal als `gate_###` statt als zwei überlappende Gatepoints. Auswahl und Wiederherstellung werden in beiden Richtungen über die Gate-Segmentnummer synchronisiert.
- **Changed:** Der reale GE-Nachtest bestätigte die Totcode-Bereinigung, gemeinsame Preview-/Preplaced-Indexierung und T56 mit `34 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.
- **Changed:** Preview- und Preplaced-Neuindexierung teilen einen vollständigen Scenegraph-Durchlauf. Ausserdem entfallen ein doppelter Cache-Reload nach `Sync Selected` und wiederholte fehlgeschlagene Modtitel-Auflösungen für denselben Mod.
- **Removed:** Nicht mehr erreichbare Zaun-Transformhelfer sowie die seit dem atomaren Sofortspeichern unbenutzte Pending-ID-Queue mit Map-Save-Hook wurden entfernt. Der weiterhin aktive atomare Preplaced-Reparaturpfad erhielt eine neutrale Bezeichnung.
- **Fixed:** Der statische Referenzcheck trennt Produktionsaufrufe von ausdrücklich freigegebenen Testexporten, erfasst auch exportierte lokale Helfer und meldet korrekte Quelldateizeilen.
- **Added:** Die linke Toolbar zeigt den aktuellen Mapnamen ohne Präfix und fett direkt über `Data`, damit parallel geöffnete Toolkit-Fenster eindeutig unterscheidbar sind.
- **Fixed:** Die Testfixtures legen verschachtelte Mod-Verzeichnisse stufenweise an und vergleichen abwesende optionale Metadaten bei ansonsten identischen Werten. Extern gelöschte optionale Preplaced-Metadaten werden auch dann aus dem Scenegraph entfernt, wenn im Cache noch ein älterer Direktwert vorhanden ist.
- **Changed:** Sämtliche Einstellungen einschliesslich Fensterposition/-grösse, Dialogposition und `Jump to` werden pro Map gespeichert. Fenstergeometrie und Dialogposition bleiben dabei kompakte XML-Attribute. Vor jedem Schreiben wird der aktuelle Profilbestand erneut eingelesen, sodass zwei GE-Instanzen beim Speichern verschiedener Maps nicht mit veralteten Profillisten arbeiten.
- **Fixed:** `Lua/Testing/Test.lua` leitet den gesamten Lauf auf eine kopierte temporäre Einstellungsdatei um. Test-Backuppfade und andere temporäre Werte können dadurch das echte Mapprofil, insbesondere den Testkarte B-`backupFolder`, nicht mehr überschreiben.
- **Changed:** Zwei abschliessende GE-Smoke-Läufe bestätigten die vollständigen Mapprofile, kompakten Positionsattribute, isolierten Testsettings und Metadatenkorrekturen mit jeweils `34 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** `xmlFilename` eines echten Preplaced-Scenegraph-Nodes bestimmt die Quellenart neu. Unpräfigiertes `data/...` wird dort als Basegame-Pfad behandelt; `$moddir$...` übernimmt Modname und Mod-Root auch dann, wenn der zugehörige `isPreplaced`-XML-Eintrag selbst keinen Dateinamen enthält. Dadurch laden die drei Testkarte A-Basegame-Placeables und die sechs Testkarte C-Produktionsdefinitionen wieder ohne verdoppelte I3D-Unterpfade.
- **Added:** Eigener Toolbar-Abschnitt für `boughtWithFarmlandOverwrite` direkt zwischen `Delete Selected Object` und `canBeDeletedOverwrite`. Checkbox sowie `Add / Update Attribute` und `Delete Attribute` verwalten den optionalen Drei-Zustandswert transaktional an Scenegraph-Node und XML-Eintrag.
- **Changed:** Die Toolbar ist breit genug für die vollständige Bezeichnung `boughtWithFarmlandOverwrite`; die Mindestbreite der Pfadfelder bleibt unverändert geschützt.
- **Fixed:** `Jump to` fokussiert bei einem Zaun- oder Hecken-Preview-Root dessen Anker am ersten Segmentstart statt der Bounding-Box aller Segmente. Dadurch springt die Kamera bei über die ganze Map verteilten Heckenläufen nicht mehr zur weit entfernten Gesamtmitte.
- **Changed:** `boughtWithFarmlandOverwrite` verwendet wie `canBeDeletedOverwrite` einen optionalen Drei-Zustands-Wert. Fehlt das XML-Attribut, wird beim Laden kein Scenegraph-Benutzerattribut und insbesondere kein angenommener Standardwert `true` erzeugt; explizites `false` und `true` bleiben erhalten.
- **Fixed:** Unveränderte Testkarte B-Vorschauen ohne `boughtWithFarmlandOverwrite` werden beim Reload nicht mehr fälschlich als geänderte Metadatensätze erkannt.
- **Fixed:** Fence-Definitionen dürfen für Pole und Panels direkte numerische I3D-Nodepfade verwenden. Dadurch werden die Hecken-Segmente der Testkarte B-Abhängigkeit vollständig aufgebaut, statt irreführend als Definitionen ohne Panels protokolliert zu werden.
- **Fixed:** Die Transformvalidierung ignoriert physikalische Quaternion-Abweichungen bis zur halben Einheit der gespeicherten Rotationspräzision. Dadurch erzeugt GE-Rundungsrauschen nahe ±90 Grad keine falschen `TRANSFORM_CHANGED`-Warnungen; sichtbare Änderungen ab der zweistelligen Speicherpräzision bleiben erkennbar.
- **Fixed:** Unpräfigierte `data/...`-I3D-Pfade aus Mod- und Map-XML-Dateien werden gegen den jeweiligen Quell-Root aufgelöst; nur Basegame-Quellen und explizite `$data...`-Pfade verwenden das Spielverzeichnis. Dadurch können die Ziel-Dateien der 41 betroffenen Testkarte B-I3D-Referenzen geladen werden.
- **Fixed:** Mehrere getrennte `newFence`- oder `husbandryFence`-Läufe innerhalb eines Placeables gelten nicht mehr als gebrochene Segmentkette. Die Validierung meldet weiterhin unlesbare Start- oder Endkoordinaten. Getrennte normale Zaungrenzen sind editierbare offene Enden; reine Stallzaun-Laufgrenzen bleiben gesperrt, während vollständige Gate-Segmente beweglich bleiben.
- **Changed:** Normale Zaun-Einträge und vollständige `[STALL]`-Nodes mit Stallzaun werden bei jedem Aufbau des Toolkit-Trees initial zugeklappt. Dadurch bleiben grosse Maps mit vielen Placeables übersichtlich. Reine Tree-Refreshes können einen Fencepoint wiederherstellen; `Reload XML Data` selektiert nach dem vollständigen Preview-Neuaufbau bewusst nur den zugehörigen Zaun beziehungsweise Stall. Der reale T54-Lauf bestätigte dieses Verhalten.
- **Changed:** Die Einstellungen werden pro Map gespeichert. Die Zuordnung verwendet zuerst den normalisierten vollständigen Map-I3D-Pfad und zusätzlich `modDesc.maps.map#id`, damit das Profil nach einer Pfadänderung erhalten bleibt. Bisherige globale Werte werden bewusst nicht migriert.
- **Added:** Ein isoliertes XML-Roundtrip-Fixture prüft getrennte vollständige Map-Profile, die Wiederherstellung über `map#id` nach einer Pfadänderung und den Scene-Pfad-Fallback ohne Map-ID.
- **Changed:** Die visuelle T52-Sequenz bestätigte vollständige kurze, mehrzeilige, lange sowie pfad- und ID-lastige Dialoge, relative Positionierung und korrektes Weiterschalten nach `OK`, `Confirm`, `Cancel` und `X`. Nach dem abschliessenden GE-Neustart startete auch das Toolkit wieder vollständig ohne neuen Lua-Laufzeitfehler; offen bleibt nur ein zusätzlicher echter langer Toolkit-Fehler- oder Sicherheitsdialog.
- **Fixed:** Ein eigenes `MPTDialog`-Modul ersetzt die uneinheitlich skalierten GE-Standarddialoge des Toolkits. Informations-, Fehler- und Ja/Nein-Dialoge verwenden nun dieselbe Innenbreite und umbrechen auch lange Pfade sowie `uniqueId`s kontrolliert, damit kein Text am Fensterrand abgeschnitten wird. Sie erscheinen standardmässig zentriert über dem aktuellen Toolkit-Fenster; ein manuell veränderter relativer Versatz wird gemeinsam gespeichert, während die Grösse inhaltsabhängig bleibt.
- **Fixed:** Beim Schliessen eines Toolkit-Dialogs über `X` wird das Fenster mit Reentrancy-Schutz explizit geschlossen und dessen Callback erst nach zwei vollständigen GE-Draw-Durchläufen ausgeführt. Dadurch ist das alte Fenster vollständig entfernt, bevor ein Callback den nächsten Dialog einer Sequenz öffnet.
- **Added:** `Lua/Testing/TestMPTDialogs.lua` zeigt sechs kurze, mehrzeilige, lange und pfadlastige Informations- und Bestätigungsdialoge nacheinander zur visuellen GE-Kontrolle an. Der Smoke-Test prüft zusätzlich die verlustfreie Umbruchlogik.
- **Added:** `Validate Data` gleicht echte Preplaced-Scenegraph-Objekte und `isPreplaced`-Einträge der Map-`placeables.xml` bidirektional über die vollständige `uniqueId` ab. Eigene Fehlercodes unterscheiden fehlende Scenegraph-Objekte, fehlende XML-Einträge, fehlende Scenegraph-IDs und doppelte Scenegraph-IDs.
- **Added:** Fehlt zu einem echten Preplaced-Scenegraph-Objekt der XML-Eintrag, kann `Validate Data` ihn mit Backup aus `uniqueId` und den unterstützten Benutzerattributen rekonstruieren. `No` löscht stattdessen das verwaiste Scenegraph-Objekt. Fehlt umgekehrt das Scenegraph-Objekt, wird nur das gesicherte Löschen des nicht rekonstruierbaren XML-Eintrags angeboten.
- **Changed:** `Import Savegame` lädt den Map-Cache vor der Analyse neu und sperrt den Import bei einer Preplaced-Asynchronität. Der Abgleich wird unmittelbar vor dem Schreiben wiederholt; die vorhandenen Prüfungen auf fehlende und doppelte XML-`uniqueId`s bleiben vorgeschaltet.
- **Changed:** `Validate Data` lädt den XML-Cache vor jedem Scan automatisch neu. Externe Änderungen werden dadurch ohne vorgängigen Klick auf `Reload XML Data` erkannt; vorhandene Preview-Nodes werden dabei nicht neu aufgebaut oder gelöscht.
- **Added:** Die Smoke-Fixtures prüfen alle vier blockierenden Preplaced-Synchronisationsfälle, einen korrekt zugeordneten Eintrag, die XML-Rekonstruktion mit Metadaten und Backup, beide sicheren Löschrichtungen und den automatischen Cache-Refresh vor dem Scan.
- **Changed:** Die realen T50- und T51-Abnahmen bestätigten sämtliche Preplaced-Befunde, beide Reparaturrichtungen, Import-Sperren und die Erkennung externer XML-Änderungen ohne manuellen Reload. Der abschliessende Smoke-Test bestand mit `32 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im zugehörigen Logabschnitt traten keine Lua-Laufzeitfehler auf.

## 2026-08-07

- **Changed:** Der reale GE-Nachtest bestätigt den gezielten Stallzaun-Reload, die korrekte Map-Klassifikation des importierten `nl1622_2000`-Silos, den unveränderten Import echter externer Mods sowie den Dependency-Abgleich. Der Smoke-Test bestand mit `31 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten GE-Log traten keine neuen Lua-Laufzeitfehler auf.
- **Fixed:** Nach der Konvertierung eines Stalls wird dessen erhaltener `husbandryFence` gezielt unter dem neuen Preplaced-Stall nachgeladen, ohne weitere Stallzäune anzufassen.
- **Fixed:** Der Savegame-Import erkennt `$moddir$`-Placeables als Map-Inhalt, wenn der relative Quelldateipfad im aktuellen Map-Mod-Root existiert. Solche Einträge verlieren `modName`, erhalten einen map-relativen `filename`-Wert und behalten ihren vollständigen XML-Unterbaum; echte externe Mods bleiben unverändert.
- **Changed:** Basegame- und Map-Ställe mit `husbandryFence` dürfen zu Preplaced-Placeables konvertiert werden; der Stallzaun bleibt als unveränderte XML-Konfiguration erhalten. Mod-Ställe, normale Zäune und Reisfelder bleiben ausgeschlossen.
- **Changed:** Die T48-GE-Prüfungen einschliesslich der nachgeholten Map-Placeable-Konvertierung mit map-relativem `xmlFilename` wurden ohne Fehler bestätigt. Offen bleibt nur der später ergänzte Map-Stall-Fall mangels geeignetem Testobjekt.
- **Added:** `Convert Placeable` wandelt ein ausgewähltes einfaches Basegame- oder Map-Placeable nach Bestätigung in ein echtes referenziertes Preplaced-Objekt unter `preplacedPlaceables` um. Der aktuelle Preview-Transform beziehungsweise der XML-Transform, die vorhandene `uniqueId` und unterstützte Metadaten bleiben erhalten.
- **Changed:** Die Konvertierung ändert innerhalb der gemeinsamen atomaren Backup-, Konflikt-, Rollback- und Nachverifikationslogik nur die erforderlichen Attribute des betroffenen XML-Eintrags. Vorhandene Sub-Elemente und unbekannte Attribute bleiben unverändert erhalten.
- **Changed:** `Delete Selected Object` ist orange hervorgehoben und durch einen zusätzlichen Abstand von den vorherigen Aktionen getrennt.
- **Added:** Smoke-Fixtures prüfen die Konvertierbarkeit, die atomare XML-Umwandlung, den Erhalt vorhandener Sub-Elemente und unbeteiligter Einträge sowie die Löschbutton-Darstellung.

## 2026-08-06

- **Changed:** `Clear All Previews` löscht ohne ungespeicherte Änderungen direkt. Bei Änderungen fragt genau ein Dialog, ob vor dem Löschen gespeichert werden soll; `Yes` speichert und löscht, `No` verwirft und löscht. Ein optionaler Completion-Callback erhält nach dem tatsächlichen Abschluss das Ergebnis.
- **Changed:** Die UI bezeichnet `modExtractFolder` als `Extracted Mod Folder`, verwendet `Select Mod Folder` und zeigt nach der Auswahl einen tatsächlichen Mod-Unterordner als Beispiel in Status und Konsole.
- **Docs:** Die nicht benötigte Empfehlung für eine zusätzliche Dependency-Bestätigung wurde entfernt; der bestehende konservative, gesicherte Abgleich bleibt unverändert.
- **Changed:** Die reale T46-Abnahme bestätigte die Skalierungs- und Laufzeitoptimierungen auf der Testkarte ohne wahrnehmbare Regression; Öffnen, Reload, Validate und Clear wirkten subjektiv eher schneller. Der Smoke-Test endete mit geladenen Vorschauen bei `29 bestanden, 0 fehlgeschlagen, 1` erwartetem Skip und nach dem Clear bei `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Reload meldete `50 geladen, 44 vorhanden, 0 fehlgeschlagen`, Clear entfernte `50` temporäre Vorschauen, und im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.
- **Changed:** Preview-Indexierung und Runtime-Key-Neuzuordnung verwenden pro Refresh denselben Scenegraph-Fundbestand; Validierung und Clear vermeiden ebenfalls redundante vollständige Preview-Traversierungen.
- **Changed:** Preplaced-Scenegraph-Zuordnung verwendet Indizes für `uniqueId` und normalisierte XML-Dateinamen statt einer vollständigen Kandidatensuche pro XML-Eintrag. Vorhandene Stallzaun-Vorschauen werden direkt über den Runtime-Key-Index gefunden.
- **Changed:** Cache-Reloads prüfen jedes Mod-Verzeichnis nur einmal, merken auch fehlende Mod-Titel negativ und verwenden bereits aufgelöste Placeable-Definitionen im selben Ladezyklus erneut. Der initiale Preview-Load vermeidet einen unmittelbar vorausgehenden doppelten Index-Refresh.
- **Changed:** Die per Frame gezeichnete Umrandung eines verschobenen Zauns transformiert Segmentkoordinaten direkt numerisch und vermeidet temporäre Segmenttabellen sowie Formatierungs- und erneute Parse-Schritte.
- **Added:** Das Cache-Fixture prüft, dass mehrere Einträge desselben Mods nur eine Verzeichnisabfrage auslösen und trotzdem einzeln als fehlend markiert werden.
- **Changed:** Zwei reale GE-Smoke-Läufe bestätigten die Fehlerkorrekturen: mit geladenen Vorschauen `29 bestanden, 0 fehlgeschlagen, 1` erwartungsgemäss übersprungen und nach dem Clear `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Der rootlose eingebettete Clear-Pfad entfernte genau eine temporäre Vorschau, und im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.
- **Fixed:** `Clear All Previews` erreicht eingebettete Stallzaun-Vorschauen auch dann, wenn kein globaler temporärer Preview-Root existiert; der echte Stall-Parent bleibt erhalten.
- **Fixed:** Der XML-Handle aus `getPreplacedConfigEntries()` wird nach dem Einlesen zuverlässig geschlossen.
- **Fixed:** Cache-Issues und daraus abgeleitete Statusbefunde werden pro Fehlercode und XML-Runtime-Eintrag nur einmal ausgegeben; doppelte IDs bleiben pro betroffenem Eintrag sichtbar.
- **Added:** Smoke-Fixtures prüfen den rootlosen Clear-Aufrufer, den Preplaced-Konfigurationsscan und die exakten Anzahlen für `MISSING_UNIQUE_ID`, `DUPLICATE_UNIQUE_ID` und `MISSING_MOD`.
- **Changed:** Der Testlauf nach Entfernung der unveröffentlichten Legacy-Root-Kompatibilität wurde vom Benutzer erfolgreich bestätigt; eine konkrete Testanzahl wurde nicht gemeldet.
- **Removed:** Die unveröffentlichte Kompatibilitätslogik für den alten Scenegraph-Root `ModPlaceables` wurde aus Preview-Traversierung, Validierung, Tests und aktueller Dokumentation entfernt.

## 2026-08-05

- **Changed:** Der abschliessende T43-Nachtest bestätigte nach der Fixture-Korrektur alle `30` Smoke-Tests ohne Fehler oder übersprungene Tests. Zusammen mit den zuvor erfolgreichen manuellen Stallzaun-, Gate-, Reset- und Selected-Save-Prüfungen ist T43 vollständig abgenommen.
- **Fixed:** Der ausgewählte Stall-Speichertest verwendet die vom Testläufer aufgelöste Toolkit-Klasse statt des im lokalen GE-Skript-Namespace nicht verfügbaren globalen Namens. Damit prüft das Fixture den Auswahlfilter ohne `attempt to index nil with 'filterUnsavedPreviewChanges'`.
- **Fixed:** X-/Z-Neigungen kompletter `gate_###`-Nodes und des Stallobjekts werden vor Update, Unsaved-Prüfung oder Speichern automatisch auf `0 / Y / 0` normalisiert; Position und physisch ermittelte Y-Rotation bleiben erhalten.
- **Changed:** `Save Selected Changes` speichert beim ausgewählten Stallobjekt dessen Transform und Metadaten zusammen mit allen zugehörigen Stallzaun-Verschiebungen in derselben atomaren XML-Transaktion. Die Auswahlbegrenzung verhindert dabei das Mitspeichern anderer veränderter Placeables oder Zäune.
- **Fixed:** Über `Import Savegame` neu übernommene Tierhaltungen mit `husbandryFence` verwenden nun ihr geladenes temporäres Placeable als Parent der Stallzaun-Vorschau; ein echtes Preplaced-Scenegraph-Match ist dafür nicht mehr erforderlich.
- **Fixed:** Die reine Segmentketten-Validierung akzeptiert die in realen Spielständen beobachtete Rundungsabweichung von bis zu knapp einem Zentimeter. Die millimetergenaue Erkennung tatsächlicher Punktänderungen bleibt unverändert, und getrennte Koordinaten werden beim Gesamttransform nicht zusammengezogen.
- **Fixed:** Preview-Indexierung und Runtime-Key-Neuzuordnung traversieren auch temporäre Placeable-Vorschauen weiter, damit darin eingebettete Stallzaun-Vorschauen über ihren eigenen Runtime-Key gefunden, nach XML-Indexverschiebungen neu zugeordnet, gespeichert und entfernt werden können.
- **Changed:** Stallzaun-Vorschauen werden als ausgeschlossene temporäre Unterhierarchie direkt am zugehörigen Stallobjekt erstellt. Verschieben und Y-Drehen des Stallobjekts transformiert dadurch Stall und Zaun gemeinsam; die resultierenden Weltkoordinaten aller Start-, End- und Verbindungspunkte werden über den bestehenden atomaren Fence-Speicherpfad übernommen.
- **Fixed:** Der interne Stallzaun-Preview-Root sowie gesperrte Start-, End-, Gate- und Unterbruchpunkte bleiben einzeln geschützt. Zulässig ist nur der geerbte Gesamttransform des Stallobjekts; direkte Root-Manipulationen werden auf den gespeicherten lokalen Transform zurückgesetzt.
- **Changed:** Normale Gates besitzen einen auswählbaren starren `gate_###`-Transform mit Geometrie und beiden Kontrollpunkten. Das komplette Gate kann verschoben oder um die Y-Achse gedreht werden, während Skalierung, Neigung und Breitenänderungen weiterhin abgelehnt werden.
- **Fixed:** Vorschau-Indexierung, gezieltes Löschen und `Clear Preview Nodes` berücksichtigen nun auch temporäre Hilfsvorschauen ausserhalb des globalen Toolkit-Roots.

## 2026-08-04

- **Changed:** Normale `newFence`-Vorschauen können als Ganzes verschoben und um die Y-Achse gedreht werden. Einzelpunkt- und Ganzzaun-Speicherung verwenden denselben direkten Pfad: aktuelle Weltpositionen der erlaubten Steuerpunkt-Nodes werden ohne erneute Transformberechnung den angrenzenden XML-Segmentseiten zugeordnet.
- **Fixed:** Das Speichern baut die Vorschaugeometrie nicht mehr neu auf und verändert weder Position noch Rotation des `mptPreview_*`-Roots oder seiner Steuerpunkt-Nodes; eine reine Root-Transformation wird zudem nicht als Einzelbewegung aller `*_joint`-Punkte behandelt.
- **Fixed:** Die Gate-Sicherheitsprüfung akzeptiert bei einer Ganzzaun-Drehung unterschiedliche Endpunkt-Verschiebevektoren, sofern die tatsächliche Gate-Breite unverändert bleibt; einzeln bearbeitete Gates benötigen weiterhin denselben Versatz an beiden Endpunkten.
- **Fixed:** Verschobene oder rotierte gesperrte Start-, End-, Gate- und Unterbruchpunkte eines Stallzauns werden beim Aktualisieren der Vorschau und vor dem Speichern automatisch auf ihren gültigen Modelltransform zurückgesetzt.
- **Fixed:** `Update Fence Preview` baut die Geometrie nun auch ohne verschobenen Steuerpunkt neu auf; nach erfolgreichem Fencepoint-Speichern wird die sichtbare Geometrie ebenfalls aus dem gespeicherten Modell aktualisiert.
- **Fixed:** Ganzzaun-Drehungen werden aus der tatsächlichen Vorwärts- und Aufwärtsrichtung des Preview-Roots statt aus der mehrdeutigen GE-Eulerdarstellung gelesen. Äquivalente `-180 / Y / -180`-Darstellungen spiegeln deshalb weder die blaue Umrandung noch blockieren sie Gates; nach der Übernahme wird der Root als `0 / Y / 0` kanonisiert.
- **Fixed:** Jeder Fencepoint speichert seine lokale Sollposition direkt am Node. Dadurch werden unveränderte Punkte nach Reload, Speichern oder vor dem Löschen nicht mehr durch eine erneute Welt-/Lokalberechnung als verschoben erkannt.
- **Fixed:** Der Fence-Smoke-Test vergleicht den physisch ermittelten Y-Drehversatz mit derselben millimetergenauen Toleranz wie die Laufzeitlogik statt mit einer ungeeigneten `1e-6`-Grenze.
- **Fixed:** Unzulässige X-/Z-Rotationen normaler Zaunroots werden vor Update, Speichern, Clear, Delete und Reload automatisch auf `0 / Y / 0` zurückgesetzt; Position und gültige Y-Rotation bleiben erhalten und statt eines Aktionsfehlers wird höchstens eine Konsolenwarnung ausgegeben.
- **Fixed:** Position, Rotation und Skalierung eines versehentlich transformierten Stallzaun-Preview-Roots werden gemeinsam auf den zuletzt gültigen Vorschauzustand zurückgesetzt, bevor gesperrte Kontrollpunkte und ungespeicherte Änderungen ausgewertet werden.
- **Fixed:** `Reload XML Data` erkennt ungespeicherte Preview-Änderungen vor dem Löschen der Vorschauen und bietet Speichern oder eine separate Verwerfbestätigung an.
- **Changed:** Der dritte reale T42-Teillauf bestätigte fast alle normalen Zaunpfade; offen blieben der Stallzaun-Root-Reset, der stille Reload-Verlust und ein Smoke-Test mit `29 bestanden, 1 fehlgeschlagen, 0 übersprungen`. Der Test erwartete noch die inzwischen unerwünschte Ablehnung einer X-Neigung.
- **Fixed:** Physisch geneigte Start-, Joint-, Gate- und Endpunkt-Nodes werden vor Update, Speichern und Unsaved-Prüfungen auf ihre gespeicherte erwartete Rotation zurückgesetzt; die Punktposition bleibt dabei unverändert.
- **Changed:** `Save Selected Changes` speichert ausgewählte Fencepoint- und Ganzzaun-Änderungen direkt mit Backup, Status- und Konsolenausgabe, ohne eine zusätzliche Ja/Nein-Speicherbestätigung.
- **Fixed:** Das synthetische Fence-Sicherheitstest-Fixture löst beim Geometrie-Refresh keine zufällig gleichlautende Runtime-ID aus der echten Karte mehr auf. Dadurch entfällt die rote, trotz bestandenem Test erzeugte Meldung für die nicht existente `$data/placeables/wholeFence.xml`.
- **Changed:** Zwei aktuelle reale Smoke-Testläufe bestanden mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`; vor der Fixture-Korrektur enthielt das Log weiterhin die unnötige rote `wholeFence.xml`-Auflösungsmeldung.
- **Changed:** Der finale T42-Nachtest bestätigte alle normalen und Stallzaun-Transformpfade, den Joint-X-/Z-Reset und den direkten Fence-Save. Der abschliessende Smoke-Test bestand sauber mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`; die rote `wholeFence.xml`-Fixture-Meldung trat nicht mehr auf.

## 2026-08-03

- **Changed:** Stallzaun-Vorschauen verwenden denselben lokalen Root- und `fenceGeometry`-Aufbau wie normale Zäune; nur ihre bestehenden Bearbeitungs- und Ganzzaun-Verschiebungssperren bleiben unterschiedlich.
- **Changed:** Der GE-Nachtest bestätigte den einheitlichen Stallzaun-Preview-Aufbau, die weiterhin wirksamen Bearbeitungssperren und den Smoke-Test mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** `fencePoint_*_joint`- und `fencePoint_*_start`-Transforms übernehmen die korrekte lokale Pole-Ausrichtung und aktualisieren sie nach dem Verschieben erneut, ohne die sichtbare Pole-Rotation doppelt anzuwenden.
- **Fixed:** Normale `mptPreview_*`-Zaunroots übernehmen Position und Rotation des ersten Segments; `fenceGeometry` verwendet echte lokale Koordinaten und bleibt deshalb bei `0 0 0` statt die Root-Position mit negativen Werten zu kompensieren.
- **Changed:** Der GE-Nachtest bestätigte die Rotation der `fencePoint_*_joint`-Transforms ohne neue Fehler.
- **Changed:** Die manuelle GE-Prüfung bestätigte zusätzlich Startpunkt- und Preview-Root-Rotation sowie die lokale `fenceGeometry`-Position `0 0 0`; das synthetische Fencepoint-Test-Fixture bildet die dafür erforderliche Parent-Hierarchie nun korrekt ab.
- **Changed:** Zwei Wiederholungsläufe des vollständigen GE-Smoke-Tests bestanden nach der Fixture-Korrektur mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

## 2026-08-02

- **Changed:** T39 bestätigte das Entfernen extern gelöschter optionaler Attribute beim XML-Reload, den Erhalt ungespeicherter Preview-Transforms beim gezielten Löschen sowie die anschliessende Nachbarauswahl im Toolkit-Tree; der Smoke-Test bestand mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- **Added:** Eigener Toolbar-Abschnitt für `canBeDeletedOverwrite` mit Wert-Checkbox sowie Aktionen zum Hinzufügen/Aktualisieren und zum Entfernen an Scenegraph-Node und XML-Eintrag.
- **Changed:** `canBeDeletedOverwrite` ist für sämtliche Placeables ein optionaler Drei-Zustandswert; explizites `false` bleibt erhalten, ein fehlendes XML-Attribut wird nicht automatisch als Benutzerattribut angelegt und vorhandene Scenegraph-Wertänderungen werden weiterhin synchronisiert.
- **Fixed:** Beim Start und bei `Reload XML Data` übernimmt ein eindeutig zugeordnetes Preplaced-Placeable den vollständigen optionalen `canBeDeletedOverwrite`-Zustand aus der XML; extern entfernte Attribute bleiben nicht mehr im Scenegraph zurück.
- **Fixed:** `Delete Selected Object` entfernt nur noch die betroffene Vorschau und zugehörige Hilfsvorschauen. Andere temporäre Nodes behalten ungespeicherte Transforms; ihre durch die XML-Löschung verschobenen Runtime-Schlüssel werden über `uniqueId` neu zugeordnet.
- **Changed:** Nach erfolgreichem Löschen wählt der Toolkit-Tree bevorzugt den nächsten sichtbaren Nachbareintrag aus; beim letzten Eintrag wird der vorherige gewählt.
- **Fixed:** Eindeutig zugeordnete Preplaced-Nodes übernehmen fehlende offizielle Attribute zuerst aus ihrem XML-Eintrag, bevor nur noch nicht zugeordnete `Placeable.onCreate`-Roots Standardwerte erhalten; dadurch wird insbesondere `boughtWithFarmlandOverwrite="true"` korrekt geladen.
- **Fixed:** Die Nachverifikation vollständiger Metadatenspeicherungen behandelt ein explizites `canBeDeletedOverwrite="false"` nicht mehr als fehlenden Wert, sodass das Speichern vor `Clear Preview Nodes` nicht mehr fälschlich abbricht und zurückrollt.
- **Changed:** Der GE-Nachtest bestätigte die vollständige Preplaced-Attributergänzung, beide Metadaten-Speicherpfade, die vollständige `customImage`-Elementlöschung und die korrigierte Zaunauswahl.
- **Fixed:** `customImageFilename` wird auch bei echten Preplaced-Placeables über den zentralen Metadatenpfad in `Save Selected Changes` und `Save All Changes` gespeichert; ein leerer Wert entfernt den vollständigen `<customImage/>`-Knoten und die Nachverifikation prüft dessen Abwesenheit, während Preplaced-Transforms unangetastet bleiben.
- **Fixed:** Beim Aufheben der GE-Auswahl wird der interne Placeable- und Fencepoint-Auswahlzustand geleert, sodass ein zuvor ausgewählter Zaun nicht blau markiert bleibt.
- **Changed:** Beim Laden ergänzt das Toolkit an Preplaced-Roots immer den vollständigen offiziellen GIANTS-Attributsatz, auch ohne passenden Eintrag in `placeables.xml`; fehlende Bezüge erhalten editierbare Standardwerte und vorhandene Werte bleiben unverändert.
- **Changed:** Der GE-Nachtest bestätigte den `vehicles.xml`-Abgleich und die konservative Dependency-Bereinigung; der vollständige Smoke-Test bestand mit `29 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** Der Dependency-Abgleich berücksichtigt zusätzlich die benachbarte `vehicles.xml`, bewahrt sonstige unbekannte bestehende Abhängigkeiten und entfernt nur noch explizit identifizierte, nicht mehr benötigte reine Placeable-Dependencies sowie Duplikate und die eigene Map-Mod-Dependency.

## 2026-08-01

- **Added:** PowerShell-Packskript mit strikter Release-Dateiliste und Nachverifikation für das veröffentlichungsfähige Prefab-ZIP ergänzt.
- **Added:** Veröffentlichungsfähige `prefabDesc.xml` mit deutscher und englischer Benutzerbeschreibung sowie eigenem Prefab-Icon ergänzt.
- **Added:** Eigenes, für 16 × 16 Pixel optimiertes Toolbar-Icon erzeugt und direkt in den Metadaten des Hauptskripts hinterlegt.
- **Docs:** Fehlende Kurzbeschreibung in den Metadaten des Hauptskripts ergänzt.
- **Added:** Automatisierten statischen Referenzcheck für öffentliche Toolkit-Funktionen mit expliziter Allowlist für dynamische UI-Callbacks und GE-Hooks ergänzt.
- **Docs:** Feature-Transfer-Analyse und Implementationsplan eindeutig als historische Grundlagen gekennzeichnet; Statusbericht und Testcheckliste bleiben die einzigen Quellen für den aktuellen Funktions- und Teststatus.

## 2026-07-31

- **Changed:** Der GE-Nachtest bestätigte die drei kleinen Lade- und UX-Anpassungen vollständig; zwei Smoke-Testläufe bestanden mit `28 bestanden, 0 fehlgeschlagen, 0 übersprungen` und ohne neue Lua-Laufzeitfehler.
- **Changed:** Reine Erfolgs- und Ergebnisfenster durch Statuszeile und Konsolenausgabe ersetzt; Sicherheitsbestätigungen, die Preplaced-Parent-Bestätigung und echte Fehlerdialoge bleiben erhalten.
- **Changed:** Beim Hinzufügen eines Preplaced-Placeables wird bei Auswahl eines bestehenden Preplaced-Nodes oder eines seiner Kinder automatisch dessen Parent selektiert und im Bestätigungsdialog ausgewiesen.
- **Fixed:** Geladene Placeables und bestehende Preplaced-Objekte blenden die Hilfs-Nodes `aiSpline`, `pipeEffect` und `pipeEffectSmoke` rekursiv aus.
- **Changed:** `Save All Changes` schreibt Placeable-Transforms, Metadaten und Fencepoints in einer einzigen XML-Transaktion mit genau einem Backup, einem Schreib-Handle, einem Save und vollständiger Nachverifikation.
- **Added:** Das neue Modul `MPTXmlTransaction.lua` zentralisiert Snapshots, Backups, Konfliktprüfungen, XML-Schreibvorgänge, Restore und Nachverifikation für Creator, Savegame-Import, Delete sowie die übrigen Placeables-Schreibpfade.
- **Fixed:** Fehlgeschlagene Schreib- oder Nachverifikationsschritte stellen die ursprüngliche `placeables.xml` automatisch aus dem Transaktionsbackup wieder her; Fencepoints gelten erst nach erfolgreicher Abschlussprüfung als gespeichert.
- **Changed:** Gemeinsame Leerwertprüfung und Toolkit-Zustandsinitialisierung zusammengeführt; der Smoke-Test prüft zusätzlich atomare Mehrfachänderungen, einen einzelnen Save und den automatischen Rollback.
- **Changed:** Der GE-Nachtest bestätigte eine atomare Real-Map-Transaktion mit zwei Placeable-Transforms, einem Fencepoint und genau einem Backup. Der vollständige Smoke-Test bestand mit `27 bestanden, 0 fehlgeschlagen, 0 übersprungen`; ein unveränderter Folgesave schrieb nichts erneut.

## 2026-07-30

- **Docs:** Den vollständig bestandenen Real-Map-Regressionstest mit `deletedNodes`, Backups, Fehlerisolation, Clear, Map-Save, GE-Neustart, Abschlussvalidierung und sauberem XML-Diff dokumentiert.
- **Removed:** Vier nachweislich unreferenzierte Altmethoden aus Transform-Sync, Preview-Suche und optionalen XML-Helfern entfernt.
- **Docs:** README an aktuelle Installation, Settings-Datei, Speicherschaltflächen und Validierungsbezeichnung angepasst; veraltete offene Nachtest-Hinweise korrigiert und Optimierungsvorschläge dokumentiert.
- **Changed:** Die Codebereinigung mit erfolgreichem `Save All Changes` und dem GE-Smoke-Testresultat `26 bestanden, 0 fehlgeschlagen, 0 übersprungen` abgenommen.
- **Fixed:** Das GE-Smoke-Testskript entfernt seine Dateien, Unterordner und direkt im GE-AppData-Verzeichnis angelegten `mpt*`-Testordner nach dem Lauf vollständig.
- **Changed:** Den spezifischeren Modulordner `MPTModules` anstelle von `Modules` eingeführt und alle Loader- sowie Dokumentationspfade angepasst.

## 2026-07-29

- **Fixed:** Debug-OBBs ignorieren `dynamicallyLoadedPart`-Dekorationen und umfassen nur die eigentliche Placeable-Geometrie; Namenslabels verwenden kontrastreiche weisse Schrift und einen gleichmässig schwarzen Overlay-Hintergrund mit 80 Prozent Deckkraft sowie zusätzlichem unteren Innenabstand. Eine mip-kompilierte DDS verhindert die PNG-Raw-/Mip-Warnungen im GE-Log.
- **Fixed:** `Jump to` besitzt eine klar sichtbare hellblaue Hintergrundfläche; die UI-Auswahllogik behandelt einen im synthetischen Smoke-Test nicht vorhandenen Preview-Index sicher.
- **Fixed:** Debug Draw verwendet bei Zäunen die bestehende terrainadaptive cyan-blaue Segmentumrandung, unterdrückt ungeeignete Positionslinien für Zäune und RiceFields, zeichnet echte Preplaced-Stallgebäude mit OBB und beschriftet Boxen mit dem sichtbaren Placeable-Namen.
- **Fixed:** Debug Draw übernimmt alle drei XML-Positionswerte explizit und übergibt den nativen GE-Zeichenfunktionen keine unvollständigen Koordinaten mehr.
- **Added:** Optionales Debug-Rendering zeigt OBB, Placeable-Namen, Auswahlhervorhebung und die Abweichung zwischen XML- und aktueller Position für geladene Toolkit-Gebäude.
- **Added:** Die persistierte Checkbox `Jump to` rahmt bei einer Toolkit-Auswahl optional das gewählte Objekt mit der GE-Kamera ein, ohne die Auswahlsteuerung zu verändern.
- **Fixed:** Erfolgreiches Hinzufügen, Importieren und Löschen erzeugt neben der Statuszeile nur noch eine detaillierte Konsolenausgabe.
- **Fixed:** Schreibende Smoke-Tests verwenden eigene temporäre Backup-Ordner und lösen keine Aufbewahrungsbereinigung im konfigurierten Benutzerordner mehr aus.
- **Changed:** `Update Dependencies` ergänzt fehlende und entfernt ungenutzte, doppelte sowie die eigene Map-Mod-Dependency.
- **Changed:** Nach dem Löschen eines Mod-Placeables werden die Dependencies abgeglichen und nicht mehr benötigte Mod-Einträge entfernt.

## 2026-07-28

- **Added:** `Delete Selected Object` entfernt das ausgewählte Placeable nach Bestätigung, Backup, Konfliktprüfung und vollständiger Nachverifikation aus der Map-XML. Bei Preplaced-Placeables wird zusätzlich der reale Scenegraph-Node gelöscht.
- **Fixed:** Die Backup-Aufbewahrung dedupliziert Dateipfade, sortiert Zeitstempel und numerische Suffixe und löscht exakt nur die über zehn hinausgehenden ältesten Backups; das neue Backup bleibt immer geschützt.
- **Changed:** Nach einem erfolgreichen Savegame-Import werden fehlende Mod-Abhängigkeiten in der `modDesc.xml` aktualisiert. Der Bestätigungsdialog unterscheidet aktuelle Map-, Map-only-, Savegame- und Import-Einträge.
- **Fixed:** `age`, `price` und `farmId` werden beim Savegame-Import auch aus verschachtelten Sub-Tags wie `productionPoint.storage` entfernt.

## 2026-07-27

- **Added:** Die Toolbar-Aktion `Import Savegame` ergänzt nach Bestätigung und Backup alle anhand ihrer `uniqueId` fehlenden Placeables aus einer Savegame-`placeables.xml`. XML-Teilbäume werden rekursiv kopiert und bestehende sowie importierte Einträge danach verifiziert.
- **Changed:** Der Savegame-Dateidialog führt einen eigenen zuletzt verwendeten Pfad; `Browse XML` bleibt separat erhalten. Fehlende oder doppelte `uniqueId`s blockieren den Import vor jedem Schreibzugriff. `age`, `price` und `farmId` werden nicht übernommen; importierte Einträge erhalten `boughtWithFarmlandOverwrite="true"`.
- **Fixed:** Referenzierte und importierte Preplaced-Placeables können nicht mehr unter temporären Toolkit-Nodes, bestehenden Preplaced-Nodes oder deren untergeordneten Nodes erstellt werden.

## 2026-07-26

- **Fixed:** Die Ausrichtung statischer `dynamicallyLoadedParts` wird relativ zum Ziel-`linkNode` übernommen. XML-Rotationen werden wie GIANTS-`VECTOR_ROT` von Grad nach Radiant umgerechnet, sodass beispielsweise `rotation="0 90 0"` nicht mehr als `5156.62` Grad im Scenegraph erscheint.
- **Changed:** Neu aufgebaute temporäre Preview-Attribute werden für eine lesbare alphabetische GE-Anzeige in `mpt01_*` für editierbare XML-Metadaten, `mpt02_*` für Identität und Zuordnung sowie `mpt99_*` für Herkunft gruppiert.
- **Changed:** Echte Preplaced-Nodes behalten alle von GIANTS verwendeten Benutzerattributnamen ohne Toolkit-Präfix.
- **Changed:** XML-relevante Benutzerattribute temporärer Mod-Placeables werden zentral und typisiert angelegt sowie bei `Save Selected Changes`, `Save All Changes`, Clear und Close mit dem passenden `placeables.xml`-Eintrag abgeglichen; Identitäts- und Herkunftsattribute bleiben davon ausgeschlossen.
- **Fixed:** Neue Mod-Placeables schreiben `boughtWithFarmlandOverwrite="true"` sofort in ihren XML-Eintrag. Boolean-Werte `false`, leere optionale Strings und `farmId=-1` werden beim Speichern aus der XML entfernt, während die editierbaren Benutzerattribute im Scenegraph erhalten bleiben.
- **Fixed:** Temporäre Mod-Placeables erhalten das editierbare Scenegraph-Benutzerattribut `boughtWithFarmlandOverwrite` auch ohne vorhandenen XML-Wert mit dem Standardwert `true`; ein ausdrücklich gespeichertes `false` bleibt erhalten.
- **Fixed:** Transformänderungen um genau einen gespeicherten Tausendstel-Schritt, beispielsweise `71.803` auf `71.802`, werden anhand des dreistelligen Speicherformats erkannt; Rotationen verwenden entsprechend eine halbe Tausendstelgrad-Schwelle.
- **Changed:** Bei jedem Placeable-Transform-Sync werden die gültigen Positionen und Rotationen aller XML-Einträge in derselben gesicherten Speicheroperation auf ein einheitliches Format mit drei Dezimalstellen normalisiert; die fachliche Änderungszählung umfasst weiterhin nur tatsächlich geänderte Transforms und ein identischer Folgesync bleibt unverändert.
- **Changed:** Echte UI-Aktionsfehler verwenden eine zentrale Ausgabe, die Statuszeile und `printError` gemeinsam und ohne zusätzliche normale Konsolenzeile aktualisiert; Creator-, Unique-ID-, Reload-, Auswahl-, Preview-, Sync-, Clear- und Fence-Fehlerpfade wurden darauf vereinheitlicht.
- **Added:** `RiceField`-Einträge werden aus ihren Weltkoordinaten gelesen und als schreibgeschützte Vorschau mit sichtbarer Pumpen-I3D am Mittelpunkt und in Ausrichtung der ersten Feldkante positioniert; die ausgewählte Feldkontur wird auf `worldHeight` dargestellt.
- **Changed:** `RiceField`-Vorschauen sind von Transformvalidierung und generischer Scenegraph-zu-XML-Synchronisation ausgeschlossen, da ihre Feldpunkte nicht relativ zum Placeable-Transform gespeichert sind.
- **Removed:** Den redundanten `fenceSelection`-Hilfsnode entfernt; der Toolkit-Tree wählt den am ersten Segmentstart liegenden Fence-Wrapper direkt aus.
- **Changed:** Fence-Preview-Wrapper liegen am `start`-Punkt des ersten Segments; Geometrie und Fencepoints verwenden intern relative Koordinaten, während die absoluten XML-Koordinaten unverändert bleiben.
- **Added:** Normale `newFence`-Zäune können über ihren Preview-Wrapper vollständig verschoben werden; alle Segmentpunkte werden über den bestehenden konfliktgeprüften Backup-Workflow in `placeables.xml` gespeichert. Stallzäune sowie Rotation und Skalierung des Wrappers bleiben ausgeschlossen.
- **Added:** Zusammenhängende `newFence`- und Stallzaun-Segmente werden auf übereinstimmende innere `end`-/`start`-Koordinaten geprüft und bei Abweichungen als konkrete Validierungsfehler markiert.
- **Added:** Der Wert aus `<customImage filename="..." />` wird als GIANTS-kompatibles String-Benutzerattribut `customImageFilename` an temporäre Vorschauen, Zaunvorschauen und bestehende Preplaced-Placeables übernommen.
- **Added:** Statische I3D-Dateien aus `dynamicallyLoadedParts` werden als nicht speicherbare Visualisierungsgruppen am jeweiligen Placeable geladen; Effekt-I3Ds werden gefiltert und fehlerhafte Parts blockieren die übrigen Einträge nicht.
- **Fixed:** Das Abbrechen des Dateidialogs für `Add Placeable (Reference)` und `Add Placeable (Import)` öffnet keine leere Fehlermeldung mehr.
- **Fixed:** Die drei `Add Placeable`-Dateidialoge speichern und verwenden ihr zuletzt gewähltes Verzeichnis statt des vollständigen XML-Dateinamens; bereits gespeicherte XML-Pfade werden beim Laden bereinigt.

## 2026-07-25

- **Added:** `Save All Changes` speichert verschobene Fencepoints aus mehreren normalen Zäunen und Stallzäunen gemeinsam, unabhängig von der aktuellen Auswahl.
- **Changed:** Verschobene Fencepoints werden beim Speichern automatisch in die Vorschau übernommen; `Update Fence Preview` bleibt als optionaler visueller Zwischenschritt erhalten.
- **Fixed:** `Clear All Previews` erkennt ungespeicherte Transforms und Fencepoints, bietet alle Änderungen direkt zum Speichern an und verlangt vor dem Verwerfen eine zweite Bestätigung.
- **Fixed:** Beim Schliessen bietet das Toolkit erkannte Transform- und Fencepoint-Änderungen zum direkten Speichern an; der anschliessende Cache-Refresh greift nicht auf das geschlossene Fenster zu und eine Warnung erscheint nur beim Ablehnen der Speicherabfrage.
- **Fixed:** `Reload XML Data` läuft nach externen XML-Änderungen mit pausierter Auswahl, verwirft keine alten Node-Referenzen im Toolkit und stellt eine weiterhin gültige Auswahl erst nach dem vollständigen Preview-Aufbau wieder her.
- **Changed:** Speichern vor `Clear All Previews` schreibt nur tatsächlich erkannte Transformänderungen statt pauschal alle geladenen Vorschauen.
- **Changed:** Nach bewusstem Löschen des temporären Preview-Roots erzeugen dessen nicht geladene Einträge keine einzelnen `MISSING_PREVIEW`-Warnungen; echte Preplaced-Nodes werden neu indexiert.
- **Changed:** `TRANSFORM_CHANGED` nennt Auslöser, XML-/Scenegraph-Werte sowie Positions- und Winkeldifferenz; Quaternion-Rundungsrauschen unter `0.1°` wird ignoriert.
- **Fixed:** Bereits vorhandene Fence-Previews registrieren beim erneuten Öffnen des Toolkits ihren cyan-blauen Draw-Listener wieder.
- **Fixed:** Transformvalidierung vergleicht Rotationen als Quaternionen, damit äquivalente Euler-Darstellungen wie `270°` und `-90°` keine falsche `TRANSFORM_CHANGED`-Warnung erzeugen.
- **Fixed:** Scenegraph → Toolkit behält für Fencepoints die originale UITree-Pointer-ID, statt einen ungültigen String an `setSelectedItem()` zu übergeben.
- **Fixed:** Scenegraph-Auswahl wird über einen änderungsbasierten Selection-Monitor synchronisiert, da der native `ON_SELECTION_CHANGED`-Hook bei manueller GE-Auswahl nicht ausgelöst wird.
- **Added:** Auswahl von Placeables, untergeordneter Geometrie, Fencepoints und Preplaced-Parent-Gruppen wird vom Scenegraph zurück in den Toolkit-Tree synchronisiert.
- **Changed:** Echte Preplaced-Placeables werden im Toolkit-Tree nach ihrer direkten Scenegraph-Transformgroup gruppiert; die Parent-Zeile ist ebenfalls mit dem Scenegraph gekoppelt.
- **Changed:** Temporäre `mptPreview_*`-Nodes verwenden den kompakten Placeable-Namen aus dem Toolkit statt I3D- oder Runtime-Namen.
- **Fixed:** Der Toolkit-Tree stellt nach jedem Refresh den zuletzt ausgewählten Placeable- oder Fencepoint-Node über Runtime-Schlüssel und Punktindex wieder her.
- **Fixed:** `Save Selected Changes` lässt Position und Rotation echter Preplaced-Placeables unverändert, synchronisiert aber weiterhin `boughtWithFarmlandOverwrite` aus dem Scenegraph in den bestehenden XML-Eintrag.
- **Changed:** Erfolgsfenster von `Save Selected Changes` entfernt; Status und Konsole nennen stattdessen die tatsächlich gespeicherten Metadaten beziehungsweise Transformwerte.
- **Added:** Konfigurierbaren `Backup folder` als dritte Pfadangabe im Toolkit-Fenster ergänzt; ohne eigene Auswahl wird das Verzeichnis der aktiven Map-`placeables.xml` verwendet.
- **Changed:** Alle schreibenden Placeables-Workflows verwenden das zentrale Backup-Handling; pro gewähltem Backup-Ordner bleiben höchstens zehn `placeables_bak_*.xml` erhalten.
- **Fixed:** `Browse XML` leitet aus dem sichtbaren Feld `Map placeables XML` ein gültiges Startverzeichnis ab und speichert `lastPlaceableConfig` als Verzeichnis.
- **Fixed:** Fehler beim Hinzufügen werden genau einmal mit `printError` in die GE-Konsole geschrieben und danach ohne zweite schwarze Konsolenzeile im Status und Dialog angezeigt.
- **Changed:** Der Toolkit-Tree behält die Reihenfolge der Einträge aus `placeables.xml` bei.
- **Changed:** Die Dateidialoge verwenden getrennte Startpfade: Mod zuletzt/Extract-Ordner/Map, Preplaced zuletzt/Map/Game-`data` und Browse XML zuletzt/Verzeichnis der angezeigten `placeables.xml`/Map.
- **Changed:** Erfolgreiches Hinzufügen wird ohne zusätzliches Erfolgs-Popup in Statuszeile und Konsole gemeldet; die doppelte Bestätigung nach der Mod-XML-Auswahl entfällt, während Parent- und Fehlerdialoge erhalten bleiben.
- **Fixed:** Bei neuen Preplaced-Placeables wird `boughtWithFarmlandOverwrite="true"` zusätzlich zum Scenegraph-Attribut in den neuen `placeables.xml`-Eintrag geschrieben.
- **Fixed:** Referenzierte und importierte Preplaced-Placeables werden wie Mod-Placeables sofort mit vorherigem Backup in `placeables.xml` gespeichert.
- **Fixed:** Neu hinzugefügte Placeables werden nach dem Cache- und Tree-Refresh automatisch im Toolkit-Tree und Scenegraph ausgewählt.
- **Changed:** `boughtWithFarmlandOverwrite` wird bei neuen Preplaced-Placeables standardmässig auf `true` gesetzt.
- **Added:** Drei getrennte Aktionen für neue Mod-Placeables sowie referenzierte und importierte Preplaced-Placeables ergänzt.
- **Added:** Sicherheitsabfrage für den ausgewählten Scenegraph-Parent vor der Erstellung eines Preplaced-Placeables ergänzt.
- **Changed:** Der Mod-Placeable-Dialog startet mit der zuletzt ausgewählten XML oder dem Verzeichnis der entpackten Mods und ergänzt den neuen XML-Eintrag mit vorherigem Backup.
- **Removed:** Redundanten Toolbar-Button `Select Map XML` entfernt; die XML-Auswahl bleibt über `Browse XML` verfügbar.
- **Added:** Changelog für das ModPlaceableToolkit eingeführt.
- **Changed:** Toolbar als linke Seitenleiste mit vertikalen Aktionsgruppen und unten angeordneten Hilfsaktionen umgesetzt.
- **Fixed:** Fenstergeometrie für das neue Seitenleisten-Layout kalibriert, sodass gespeicherte Breite und Höhe beim erneuten Öffnen erhalten bleiben.
