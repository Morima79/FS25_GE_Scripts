# Manuelle Testcheckliste – ModPlaceableToolkit

Hier stehen aktuelle GE-Prüfungen und ihre Ergebnisse. Abgeschlossene Fälle stehen in den Archiven [T01–T76](Archive/ManualTestChecklist_T01-T76.md) und [T77–T87](Archive/ManualTestChecklist_T77-T87.md). Neue Prüfnummern werden fortlaufend vergeben.

## T88 – Vollständige Gate-Auswahl nach Segment-Neunummerierung und Zaun-Merge

Status **bestanden auf fd4b25e**

Beide Fälle bestanden am 19. Dezember 2026 für den damaligen Stand. Dieser Regressionstest prüft sie nach der Zentralisierung des Vorschau-Neuaufbaus und der Laufzeitschlüssel erneut. Die Ausgangsdaten und Ergebnisse stehen in der [T86-Abnahme](Archive/ManualTestChecklist_T77-T87.md#t86--gate-auswahl-nach-save-selected-changes-erhalten).

### Vorbereitung

- [x] GE mit dem aktuellen Toolkit vollständig neu starten.
- [x] Eine separate Test-XML mit Zauneinträgen desselben Designs und einen eigenen Backup-Ordner verwenden. Die Prüfsumme der ursprünglichen Map-XML festhalten.

### Segment-Neunummerierung

- [x] In einem Zaun mit vier Segmenten zwei Gates so zusammenschieben, dass das normale Zwischensegment beim Speichern entfällt. Das vollständige Gate am bisherigen dritten Segment auswählen und `Save Selected Changes` ausführen.
- [x] Im XML drei verbleibende Segmente und die Entfernung des vorgesehenen Zwischensegments bestätigen.
- [x] Prüfen, dass Scenegraph und Toolkit-Baum das vollständige Gate am neuen Segmentindex als `gate_002` auswählen. Unbeteiligte Zauneinträge bleiben unverändert.

### Zaun-Merge

- [x] Das vollständige Gate eines Einsegment-Zauns an das passende Ende eines normalen Zauns desselben Designs mit zwei Segmenten einrasten lassen und `Save Selected Changes` ausführen.
- [x] Im XML drei Segmente am Ziel, dessen unveränderte `uniqueId` und die Entfernung des Quell-Eintrags bestätigen.
- [x] Prüfen, dass nach dem Vorschau-Neuaufbau das vollständige `gate_003` am dritten Segment des Zielzauns in beiden Ansichten ausgewählt ist.

### Abschluss

- [x] In beiden Fällen die Auswahl nach dem nächsten GE-Update kontrollieren. Sie bleibt am vollständigen Gate und springt nicht auf einen internen `gatePoint_###`.
- [x] Transaktionsbackups, XML-Diffs und den GE-Logabschnitt prüfen. Die Prüfsumme der ursprünglichen Map-XML erneut vergleichen.
- [x] GE-Version, Toolkit-Commit, Testdaten und Ergebnisse hier festhalten.

### Ergebnis vom 20. Dezember 2026

GIANTS Editor 10.0.14 wurde vollständig neu gestartet und lud das Toolkit aus dem Repository auf Commit `fd4b25e`. Die isolierte Kartenkopie verwendete die drei `fence02`-Zauneinträge der T86-Ausgangs-XML und einen separaten Backup-Ordner.

- **Segment-Neunummerierung bestanden.** Die lokale Z-Position von `gate_003` wurde von 4 auf 2 m geändert. Beim Speichern entfiel das zweite Segment. Der Zaun enthielt danach drei statt vier Segmente. Das vollständige `gate_002` war im Scenegraph und Toolkit-Baum auch nach weiteren GE-Updates ausgewählt. Die beiden Merge-Testeinträge waren im XML unverändert.
- **Zaun-Merge bestanden.** Das vollständige `gate_001` des Einsegment-Zauns rastete nach einer Verschiebung um 0,6 m in negativer Z-Richtung am Zielzaun ein. Nach dem Speichern hatte der Zielzaun drei Segmente und dieselbe `uniqueId`. Der Quell-Eintrag war entfernt. Das 2-m-Gate schloss exakt an das Zielsegment an und blieb als vollständiges `gate_003` in beiden Ansichten ausgewählt.
- Beide Backups entsprachen dem jeweiligen XML-Zustand vor dem Speichern. Das GE-Log bestätigte beide Auswahlwiederherstellungen. Beim Zusammenziehen meldete die Vorschau die erwartete Zwischenlänge null für das entfernte Segment. Der Testabschnitt enthielt keine Laufzeitfehler. Die SHA-256-Prüfsumme der ursprünglichen Map-XML blieb unverändert.

## T89 – Benutzerattribute der Zaunvorschau

**Abgeschlossen am 27. Dezember 2026 auf `d4242cd`** – GE 10.0.14, isolierte Kartenkopien und eigene Test-XML. Die Prüfungen liefen per Lua im Editor, teilweise mit sichtbarem Toolkit und über mehrere Frames.

### Ergebnisse

- [x] LearningMap mit separaten Fixtures für `fence02` und `horseBarnBig`. Auf `7050ef0` bestanden 51 Tests, nach der Attributbereinigung mit explizitem Vorschau-Update 61. Die Karte selbst lieferte keine Zäune oder Ställe.
- [x] Testkarte nach GE-Neustart mit Auswahlschutz und direktem Speichern. Das GE-Log meldete `[MPT TEST] Finished: 63 passed, 0 failed, 0 skipped`. Geprüft wurden unter anderem alte und neue Attribute, Rücksetzen der Skalierung, Punkt- und Serienauswahl nach Sortierung, Mehrfachauswahl, XML-Konflikte und Rollback.
- [x] Alle 23 normalen und 8 Stallzäune der Karte einzeln aufgebaut und erneut indiziert. Keine offenen Änderungen. Beide Speicherwege mit jeweils 380 Einträgen geprüft. Stall 103 und 112 bewegt, Stallzaun 103 neu verankert, Gate bei 52 und Punkt im Zaun 13 mit 1019 Segmenten verschoben. Nach erneutem Laden war jeweils nur der bearbeitete Eintrag geändert. Beide Speicherwege ergaben fachlich dieselbe XML. Die Terrainhöhe der 63 geprüften Punkte ohne Gate an den beiden Ställen wich um weniger als 0,01 mm ab. Vor der unten dokumentierten Korrektur wichen die aus XML-Koordinaten berechneten Gatelängen nach der Stallbewegung um bis zu 1,1 mm vom Ausgangswert ab (Stall 103, 4,3500 m vor und 4,3511 m nach der Bewegung). Eine als ungültig markierte Stallzaunkette blockierte die Bewegung.
- [x] Für direkt benachbarte Gates und geschlossene Serien waren zusätzliche Testeinträge nötig. Im sichtbaren Toolkit beide Speicherwege mit direktem Speichern, explizitem Update und Merge geprüft. Nach weiteren Frames stimmten GE-Auswahl und Toolkit-Baum überein. Beim Entfernen des Füllsegments war `gate_002` ausgewählt, nach Wiedereinfügen und beim separaten Merge `gate_003`. Nach Reload wurden die Gates erneut aufgelöst. Der Reload wählte den übergeordneten Eintrag.
- [x] Nach Reload im Baum `gate_002` ausgewählt, den Namen im GE-Attributfenster bestätigt und dort die lokale Z-Position von 2 auf 4 geändert. Die automatische Vorschau fügte genau ein Panel ein. Nach Klick auf `Save Selected Changes` enthielt die XML zwei 2-m-Gates und ein 2-m-Zwischensegment. Die Auswahl wechselte auf `gate_003`.
- [x] Reload mit zwei ungespeicherten Zaunpunkten im sichtbaren Dialog abgebrochen. Beide Änderungen blieben erhalten. Beim zweiten Versuch verworfen und neun Vorschauen neu geladen. Die XML-Prüfsumme blieb unverändert.
- [x] Geschlossene Serie ohne Bewegung geöffnet, ohne XML-Änderung gespeichert und explizit oder per Vorschau-Bereinigung geschlossen. Bei 0,51 m horizontal und 0,35 m Höhenversatz blieb die Serie offen. Nach Annäherung und Vorschau-Update liess sie sich wieder schliessen.

### Direktes Speichern bei Doppel-Gates

Auf der LearningMap trat einmal nach dem Schreiben von XML und Backup ein nativer Lesefehler in `editor.exe` auf (`0xc0000005`, Offset `0x29ec8a`). Für die Gegenprobe `GATE_2m`, `SEGMENT`, `GATE_2m`, `SEGMENT` entlang X bei 0, 2, 4, 6 und 14 m anlegen (Y = 68, Z = −200). Das vollständige `gate_003` um −2 m auf X verschieben und direkt speichern. Mit beiden Speicherwegen wiederholen.

Auf der Testkarte trat der Absturz auch auf `7050ef0` und vor dem Schutz nicht erneut auf. In vier von vier instrumentierten Fällen blieb jedoch die ID des gelöschten Gates ausgewählt, obwohl `entityExists` bereits falsch lieferte. Bei Mehrfachauswahl entfernte `removeSelection` im Test den Wrapper und liess das Gate ausgewählt. Der Schutz baut die Auswahl vor dem Löschen ohne das alte Gate neu auf. Die Regressionstests prüfen den Zwischenzustand und die wiederhergestellte Auswahl. Ein kausaler Nachweis für den früheren nativen Absturz fehlt.

### R09 – Einschnappen nach temporärer Öffnung

- [x] Auf einer neuen isolierten Kopie der Testkarte drei geschlossene Vierecke in der Test-XML ergänzt. Den Joint zwischen Segment 4 und 1 öffnen und eine Seite horizontal um 0,49 m und vertikal um 0,35 m verschieben. Vor der Korrektur blieben bei beiden Speicherwegen fünf Punkte, weil der Snap die XML-Änderung aufhob und der Neuaufbau ausblieb.
- [x] Mit der Korrektur liefern `Save Selected Changes` und `Save All Changes` sofort und nach 16 weiteren Frames vier Punkte, eine geschlossene Serie und keine offenen Änderungen. Scenegraph und Toolkit-Baum wählen denselben Joint. Die Test-XML bleibt bytegleich.
- [x] Ohne Bewegung bleiben die getrennten Punkte verfügbar. Bei genau 0,50 m schliesst das Vorschau-Update die Öffnung, bei 0,51 m speichert der Test einen offenen Zaun. Vor der Korrektur bestanden zwei der fünf neuen Fälle, danach alle fünf. GE 10.0.14 meldete insgesamt `68 passed, 0 failed, 0 skipped`.

### R09 – Öffnen und Verschieben im selben Frame

- [x] Auf einer neuen Kopie der Testkarte den gewählten Endpunkt oder den neu ausgewählten Startpunkt direkt nach dem Öffnen um 0,49 m horizontal und 0,35 m vertikal verschieben. Zwischen Öffnen und Bewegung keinen Vorschauzyklus ausführen. Vor der Korrektur übernahm die Automatik die verschobene Position als Ausgangswert und führte kein Update aus.
- [x] Nach fünf stabilen Frames bleibt das Update aus, nach sechs erfolgt es genau einmal. Bei 0,49 m entsteht ein gemeinsamer Joint. Bei 0,51 m bleibt ein Punkt zur Speicherung vorgemerkt. Ohne Bewegung bleibt die Öffnung erhalten. Der gezielte GE-Test ergab vor der Korrektur sechs von neun, danach neun von neun bestandene Fälle. Die vollständige Suite in GE 10.0.14 meldete `72 passed, 0 failed, 0 skipped`.
- [x] Im sichtbaren Toolkit drei geschlossene Vierecke in einer separaten XML neben den Einträgen der Testkarte 52, 103 und 112 geladen. Öffnen und Verschieben jeweils im selben Draw-Callback ausgeführt. Nach zehn Frames hatten die beiden bewegten Abschnitte vier Punkte, keine offenen Änderungen und denselben Joint in Scenegraph und Baum ausgewählt. Die unberührte Öffnung hatte fünf Punkte und liess sich explizit schliessen. Nach Reload waren alle drei Abschnitte geschlossen. Die Test-XML blieb bytegleich.

### Gatelängen nach Stallbewegung

- [x] Auf einer isolierten Kopie der Testkarte mit GE 10.0.14 den Stall 103 um 0,25 m in X und 0,05 m in Z verschieben und um 0,005 rad um Y drehen. Auf `131e22f` stieg die Länge des Gates in Segment 2 von 4,350000 m auf 4,351056 m. Das Gate endet in der XML bei Z = 753,961 m, der gemeinsame Kontrollpunkt verwendete den Panelstart bei 753,960 m. Die Rundung der beiden verschobenen Endpunkte auf drei Nachkommastellen verursachte eine weitere Abweichung.
- [x] Regressionstest mit der Geometrie von Stall 103, drei aufeinanderfolgenden Bewegungen und anschliessender Drehung nahe dem Gate-Anfang. Die Längenabweichung muss unter 0,001 mm bleiben. Die Panels müssen verbunden bleiben. Auch bei rund 0,5 mm Verschiebung am Drehpunkt müssen beide Gate-Enden zum Speichern vorgemerkt sein.
- [x] Alle acht Stallzäune (103, 112, 113, 114, 157, 158, 159 und 166) über `Save Selected Changes` und `Save All Changes` speichern und neu laden. Bei 103 und 112 pro Speicherweg vier Durchläufe mit derselben XML. Die fünf Gatelängen aus den gespeicherten XYZ-Koordinaten mit der Ausgangsdatei vergleichen. Die grösste Abweichung am Ende der Messreihen betrug weniger als 0,000002 mm. Beide Speicherwege ergaben dieselben Daten. Von 380 Einträgen änderte sich jeweils nur der bewegte Stall. Die vollständige GE-Suite meldete `73 passed, 0 failed, 0 skipped`.

### Manuelle Nachprüfung vom 27. Dezember 2026

**Damals noch offen.** GE 10.0.14, Stand `e0c7adb`, vollständige isolierte Kopie der Testkarte. Separate XML mit Stall 103 (`horseBarnMedium`, 13 Segmente) und 26 künstlichen `fence02`-Einträgen, eigener Backup- und Einstellungspfad. Die zwei Gruppen S und A beginnen mit derselben Geometrie, räumlich um 200 m versetzt. Nach vier Zusammenführungen verblieben 23 Einträge. Beim ersten Kartenstart vor dem Toolkit-Aufruf meldete Windows einen Absturz in `nvoglv64.dll` (0xc0000005). Der zweite Start gelang.

Gizmo, Attributfelder, Toolkit-Baum und Schaltflächen wurden im sichtbaren GE bedient. Lua bereitete die Auswahl, kombinierte Transformationen und Grenzfälle vor und protokollierte Welt- und Lokalwerte, Knoten-IDs und Baumindizes. Die folgenden Messungen unterscheiden einen Bedienversuch von einem per Lua gesetzten Ausgangszustand. Die früheren 73 Smoke-Tests sind ein separater Nachweis.

#### Befunde des ersten Durchlaufs

1. **R02/R05 – Doppelte Verschiebung des Serienanfangs.** Drei Panels in XML-Reihenfolge X = 20 → 28, 0 → 8, 8 → 12, Y = 68. Bei Z = −242 und −442 im Toolkit-Baum unter Abschnitt 002 `fencePoint_003_start` auswählen. Im Attributfenster «Z verschieben» lokal von 0 auf 1 setzen, die automatische Vorschau abwarten und direkt auf `Save Selected Changes` bzw. `Save All Changes` klicken. Beide Male war vor dem Klick Welt-X = 1 und lokal Z bereits wieder 0. Danach stand in XML und Szene X = **2** statt 1. Die Auswahl selbst war richtig auf `fencePoint_001_start` umgestellt. Die Eingabe erfolgte ohne vorgängiges Enter. Als Gegenprobe blieb ein Joint nach der Änderung von 8 auf 7 bei 7. Nach dem Neustart den Serienanfang bei Z = −454 im Scenegraph wählen und dieselbe Eingabe mit Enter bestätigen. Am selben Knoten (ID 213014) wechselte das Wertepaar (Welt-X, lokal Z) von (1, 0) über (2, 1) auf (2, 0). Die Verdopplung erfolgte bereits bei Enter vor dem Speichern. Die XML enthielt danach `2.000 68.000 -454.000`.
2. **R05 – Auswahlverlust beim expliziten Gate-Update.** Am Einzelgate zwischen zwei Panels per Lua die Kombination aus R06 setzen. `Update Fence Preview` korrigierte die Skalierung und baute das Gate neu auf. Anschliessend meldete `Save Selected Changes` «Selected preview is not loaded». Erst der spätere Gesamtspeichervorgang schrieb das Gate. Nach dem abgewehrten Seitenwechsel am Doppel-Gate meldete ein zweites Update «Select one fence or fence control point first». Die automatische Wiederherstellung bei T88 funktionierte.
3. **R06 – Verzerrung nach explizitem Serien-Update.** Geometrie wie bei R02. Abschnitt 002 gleichzeitig um +0,25 m in X und +0,10 m in Z versetzen, lokal um (0,07, 0,03, −0,05) rad drehen und auf (1,5, 2, 1,7) skalieren. `Update Fence Preview`, dann selektiv speichern. Der Root zeigte wieder Einheitsskalierung und keine X/Z-Neigung, aber die Längen 8 und 4 m wurden **13,6004 und 6,7998 m**. Das Ende lag bei Y = 66,544 statt 68. Bei identischer Vorgabe und direkter Gesamtverarbeitung ohne vorheriges explizites Update blieben rund 8 und 4 m bei Y = 68 erhalten.
4. **R08 – Zweiter Schreibvorgang nach Neuverankerung.** Stallzaunabschnitt 001 um +0,21 m in X und +0,08 m in Z versetzen, Y-Winkel um 0,003 rad erhöhen und selektiv speichern. Danach am Wrapper die kombinierte Änderung aus R06 setzen und alles speichern. Der Wrapper kehrte auf die neue lokale Referenz zurück, dennoch schrieb GE **11 Zaunpunkte**. Zum Beispiel änderte sich das Ende von Segment 7 von `471.094 55.856 813.471` auf `470.947 55.856 813.652`. Bei der Wiederholung ohne Wrapper-Eingriff blieb der zweite Save ohne Änderungen. Nach erneuter Verankerung per Gesamtspeicherung bewirkte der Wrapper-Reset zunächst keinen Schreibvorgang, danach meldete die Automatik drei bewegte Punkte. Die Ursache ist noch zu isolieren.
5. **R06/R08 – Gate bei Abschnittsbewegung.** Beim ersten selektiven Speichern des gedrehten Stallzaunabschnitts stieg die aus den XML-Endpunkten berechnete Gatelänge von 4,350000 auf 4,351019 m. Nach zwei weiteren Abschnittsänderungen waren es 4,351175 m. Die anschliessenden Bewegungen des gesamten Stalls erhielten diese Länge. Die frühere Abnahme für Bewegungen des Stall-Parents gilt nicht für direkte Abschnittsänderungen.

#### Bestandene Teilprüfungen

- **R02/R03.** Nach dem Sortieren blieb der Joint bei X = 7 über beide Speicherwege als `fencePoint_002_joint` statt `fencePoint_004_joint` ausgewählt. Bei `Delete Segment at Point` am zweiten Abschnitt blieben ausschliesslich der rechte Abschnitt und dessen offene Änderung X = 20 → 28,25 erhalten. Beide Transaktionsstände wurden verglichen.
- **R04/T88.** Beide Speicherwege entfernten das kollabierte Panel und wählten das vollständige `gate_002`. Beim Anhängen das 2-m-Gate per Gizmo von X = 16,8 in den Fangbereich ziehen. Beide Ziele behielten ihre ID und enthielten 0 → 8 → 16 → 18 mit ausgewähltem `gate_003`. Beim Voranstellen an das umgekehrt gespeicherte Ziel entstand 0 → 10 → 18 → 26. `Insert New Fence Section` fügte am Ziel einen separaten 2-m-Abschnitt ein. Der zweite Voranstellfall endete selektiv am Joint X = 10. Eine gemeinsame Speicherung des Merges mit fremden Änderungen wurde erwartungsgemäss abgewiesen.
- **R07/R08.** Direkte Eingriffe am Wrapper wurden zurückgesetzt. Der Stall-Root blieb bei beiden Speicherwegen ausgewählt. X/Z-Neigung entfiel, Position und Y-Drehung blieben erhalten. Beim ersten Stall-Save wurden an 22 fremden Testeinträgen ausschliesslich Zahlenformate normalisiert. Bei absichtlich ungültig markierter Stallzaunkette blockierten beide Schaltflächen die Bewegung. Die XML blieb bytegleich und die lokale Bindung erhalten.
- **R09.** Das bewegte Ende bei X = −0,25 mit zwei Kandidaten bei X = 0 und 0,20 m Unterschied in Z blieb getrennt. Das Log meldete die Mehrdeutigkeit. `Open/Close Fence at Point` öffnete den Joint 1 → 2 eines Vierecks. Beim Schliessen des Toolkits wurde eine temporäre Öffnung ohne XML-Änderung geschlossen.
- **R10/T85.** Nach dem Trennen per Attributfeld entstand genau ein 2-m-Panel zwischen zwei 2-m-Gates. Das Überqueren des direkt benachbarten Gates wurde mit Warnung blockiert. Die gemeinsam um 0,35 m verschobenen Gates behielten den Anschluss ohne Füllsegment. Die Einzelgates erhielten kein zusätzliches Panel.
- **Neustart und Seitenwechsel.** Nach Speichern der Kartenkopie und Neustart des GE luden alle 23 Einträge ohne Fehler. Das getrennte Doppel-Gate hatte genau ein Füllpanel zwischen `gate_001` und `gate_003`, das gemeinsam bewegte Paar weiterhin `gate_001` und `gate_002`. Beide Anhängeziele enthielten `gate_003`. Das Viereck war mit vier Punkten geschlossen, die konkurrierenden Abschnitte blieben getrennt. Beim Versuch, `gate_001` über das vorhandene Panel und Gate 3 zu bewegen (lokal Z von 0 auf 8), erschien eine Warnung. Position und Auswahl wurden wiederhergestellt.

#### Nachtest des Serienanfangs am 27. Dezember 2026

- [x] **Befund 1 (R02/R05) behoben.** Die automatische Vorschau verlegte den Serienursprung. Der Punkt stand danach lokal wieder auf 0. Die bisherige Prüfung vor dem Geometrieaufbau erfasste diesen Wechsel nicht. GE übernahm beim Bestätigen oder Verlassen des Felds die alte 1 erneut. Bei geänderter lokaler Punktposition aktualisiert das Toolkit die Attributanzeige jetzt im selben Frame.
- [x] GE 10.0.14 nach Neustart mit frischer isolierter Kopie der Testkarte, 27 von 27 Einträgen geladen. Lua wählte die Testpunkte aus und protokollierte die Positionen. Im GE-Feld «Z verschieben» jeweils 1 eingeben und die automatische Vorschau abwarten. Bei Z = −242 blieben nach Enter und `Save Selected Changes` genau 1 m in Szene und XML. Bei Z = −442 ergab `Save All Changes` ohne Enter ebenfalls 1 m. Eine zweite bewusste Eingabe am selben Anfang mit direktem `Save Selected Changes` ergab insgesamt 2 m. Der Joint blieb bei X = 8 m. Die übrigen 25 XML-Einträge blieben beim Vergleich der geparsten Elemente unverändert.
- [x] Sechs gezielte GE-Regressionstests für Start, Joint und Ende mit beiden Speicherwegen bestanden, keine Fehler oder übersprungenen Tests. Der neue Startfall prüft die sofortige Aktualisierung und lädt die gespeicherte XML erneut. Die vollständige Suite wurde für diesen Nachtest nicht wiederholt.

#### Nachtest der Befunde 2 bis 5 am 27. Dezember 2026

GE 10.0.14, Code bis `3f8ca87`, neue isolierte Kopie der Testkarte mit eigener XML, eigenen Einstellungen und separatem Testverzeichnis. Die vollständige GE-Suite ergab im ersten Lauf 75 bestandene und zwei fehlgeschlagene Tests. Nach der Korrektur der Winkelsetzung und der Unterscheidung von Rundungsfehlern und eigenständigen Gatebewegungen ergab der Neustart **77 bestanden, 0 fehlgeschlagen, 0 übersprungen**. Alle 27 Testeinträge und der Stallzaun wurden geladen.

Die kombinierten Transformationen und die Auswahl wurden in GE per Lua vorbereitet. Am Einzelgate wurden die Schaltflächen für Vorschau und selektives Speichern bedient. Die weiteren Abläufe riefen die Toolkit-Funktionen der Oberfläche per Lua im laufenden GE auf. Der XML-Vergleich ergab Änderungen an den beiden Einzelgates, den beiden Testzäunen für die Abschnittsbewegung und Stall 103. Die übrigen 22 Einträge blieben unverändert.

- [x] **2 · Gate-Auswahl.** Der explizite Neuaufbau stellt die Auswahl nach der Aktualisierung des Baums anhand des Gate-Segments wieder her. Beide Speicherwege erhielten `gate_002`. Nach dem abgewehrten Seitenwechsel am Doppel-Gate gelang ein zweites Update ohne Neuauswahl. Beide Male stand das richtige Gate bei X = 2. Die separat gedrehten 2-m-Einzelgates massen mit den auf Millimeter gerundeten XML-Koordinaten 1,9997025 m.
- [x] **3 · Abschnittsgeometrie.** Die Vorschau liest die Weltkoordinaten erst nach dem Entfernen von Neigung und Skalierung. Mit der Kombination aus dem Erstbefund ergaben explizites Update mit selektivem Speichern und direktes Gesamtspeichern dieselben Längen von 7,999601 und 4,000800 m bei Y = 68. Der separate 8-m-Abschnitt blieb unverändert.
- [x] **4 · Stallzaun nach Neuverankerung.** Beim Setzen der Weltrotation verlor der GE nahe einer lokalen Vierteldrehung die kleine Winkeländerung. Das Toolkit setzt den Winkel relativ zum Stall und liest die Richtung über die lokale Vorwärtsachse. Drei Vergleiche nach Abschnittsbewegung und anschliessendem Wrapper-Eingriff ergaben jeweils bytegleiche XML-Dateien vor und nach dem zweiten Speichern. Beide Speicherwege und der Reset mit anschliessender Wartezeit wurden geprüft. Null ausstehende und null bewegte Stallzaunpunkte.
- [x] **5 · Gate im Stallzaun.** Die Abschnittsbewegung verwendet die beiden tatsächlichen Gate-Endpunkte und neun Nachkommastellen. Der zuvor als Bewegung erkannte Rundungsfehler von rund 0,1001 mm beim Wechsel zwischen Welt- und lokalen Koordinaten entfällt. Bei drei aufeinanderfolgenden Bewegungen des Abschnitts 001 von Stall 103 betrug die grösste absolute Längenabweichung vom 4,35-m-Gate weniger als 0,000001 mm. Beide anschliessenden Panels waren nach jedem Speichern verbunden.

### Bedienprüfung auf der Testkarte am 27. Dezember 2026

GE 10.0.14, Stand `4e86bff`, neue vollständige Kartenkopie mit eigener XML, Einstellungen und Backups. Von 36 Einträgen waren 35 künstliche `fence02`-Zäune. Stall 103 stammte aus der Karte. Die SHA-256-Prüfsummen von `map.i3d`, `placeables.xml` und `modDesc.xml` des Originals blieben unverändert.

- [x] **[T85](Archive/ManualTestChecklist_T77-T87.md#t85--lücke-zwischen-getrennten-doppel-gates-füllen) · Beide Panelenden.** Im GE am zweiten Abschnitt lokal X von −1 auf 0 setzen. Innerhalb eines Eintrags sowie mit jeweils einem ausgelagerten Gate am Anfang oder Ende rasteten beide Seiten ein. Selektiv, gesamt und selektiv gespeichert. Übrig blieben `Inside`, `Left` und `Back`, jeweils Gate – Panel – Gate mit Z = −300 → −298 → −290 → −288 m. Nach Reload 34 geladene Einträge, kein Ladefehler. Pro Fall eine Serie und zwei unterschiedliche vollständige Gate-Knoten an Segment 1 und 3.
- [x] **R04/T88 · Auswahl nach dem Zusammenführen.** Pro Zeile beide Richtungen mit umgekehrt gespeicherten Zielsegmenten. Die sechs Quellfälle über `Save Selected Changes`, die sechs Zielfälle über `Save All Changes` im Toolkit gespeichert. Im ersten Fall X von 0 auf 1 im GE gesetzt. Für die übrigen elf Fälle stellte Lua die Auswahl und den Kontakt her. Nach dem Neuaufbau gehörten alle zwölf Auswahlen zum richtigen Ziel. XML-Kontrolle ergab je drei gerichtete Segmente mit identischen XYZ-Anschlüssen, alle Ziel-IDs T0 bis T11 erhalten, alle Quell-IDs S0 bis S11 entfernt. 22 Einträge verblieben.

| Vor dem Speichern | Nach Anhängen | Nach Voranstellen |
| --- | --- | --- |
| Quellpunkt oder Zielpunkt | `fencePoint_003_joint` | `fencePoint_002_joint` |
| Quellgate | `gate_003` | `gate_001` |
| Zielgate | `gate_002` | `gate_002` |
| Quellserie oder Zielserie | `fenceSeries_001` | `fenceSeries_001` |

- [x] **R05 · Auswahlwechsel bei wartender Wiederherstellung.** Ein Testskript forderte pro Frame für die ausgewählte Serie von T11 die reguläre Zwei-Frame-Wiederherstellung an, solange die Auswahl unverändert blieb. Nach 59 Anforderungen im Scenegraph auf `gate_002` von T9 geklickt. Im ersten und zwölften Frame danach blieb das Gate ausgewählt, jeweils ohne wartenden Auftrag. Der Klick war manuell, das Zeitfenster gezielt vorbereitet.
- [x] **R06 · Abschnitt über Attributfelder.** Am zweiten Abschnitt von `SSeries` lokal X = 0,25 und Z = −19,9 m, Drehungen 4°, 1,72°, −2,86° und Skalierung 1,5 / 2 / 1,7 nacheinander eingegeben. Die Automatik entfernte Neigungen und Skalierung zwischen den Eingaben. Das explizite Update meldete null weitere Bewegungen. Nach selektivem Speichern war der Abschnitt als Serie 001 ausgewählt. Die beiden Panels massen 7,999601 und 4,000800 m bei Y = 68. Der getrennte Abschnitt X = 20 → 28 blieb unverändert.
- [x] **R05/R06 · Einzelgate.** Am vollständigen `gate_002` in `SSingle` lokal Z von 8 auf 8,1 m gesetzt. Nach dem Neuaufbau über die GE-Felder X-Neigung 4° und später Z-Skalierung 1,7 gesetzt. Beides wurde jeweils nach sechs stabilen Frames zurückgesetzt. Der neue Gate-Knoten blieb bei X = 8,1 m ausgewählt. Nach einer vorübergehenden Unterbrechung der Fensterbedienung das explizite Update erneut ausgelöst und selektiv gespeichert. Beide Anschlüsse lagen bei X = 8,100 und 10,100 m. Die Gate-Auswahl blieb erhalten.
- [x] **R07/R08 · Wrapper nach Neuverankerung.** Nach dem unten beschriebenen Gesamtspeichern am Stallzaun-Wrapper lokal Z von −4,246 auf −4 m, Rotation X auf 4°, Y auf −88° und Skalierung X auf 1,5 nacheinander gesetzt. Die Vorschau stellte die Referenz bei Welt-X = 403,883 m wieder her. Erneutes Gesamtspeichern meldete keine Änderungen, SHA-256 der XML unverändert.
- **R09 · Viereck.** `SSquare` am Joint 1 → 2 geöffnet. Ohne Bewegung meldeten beide Speicherwege keine Änderungen, die XML blieb bytegleich. Die Vorschau blieb mit fünf Punkten offen. Erst `Open/Close Fence at Point` stellte vier Joints und die Auswahl von Joint 002 wieder her. Erneut geöffnet und das Ende auf X = 9 statt 8 m verschoben. Das Schliessen wurde zuerst wegen der offenen Änderung und nach selektivem Speichern wegen 1 m Abstand abgewiesen. Bei X = 8,49 und Y = 69 m rastete das Ende nach sechs Frames bei X = 8 und Y = 68 m ein. Explizites Schliessen und Gesamtspeichern ergaben wieder die vier ursprünglichen gerichteten Segmente und den ausgewählten Joint 002.

#### Neuer Befund bei Stall 103

**R05/R08 fehlgeschlagen.** Unter `mptPreview_horseBarnMedium Fence` den Abschnitt `fenceSeries_001` wählen. Im GE-Feld «X verschieben» einmal `0.21` eingeben, die automatische Vorschau abwarten und mit Tab bzw. Enter bestätigen. Lua wählte nur den Ausgangsknoten und protokollierte die Transformation. Die Eingabe und beide Speichervorgänge erfolgten über die Oberfläche.

| Durchlauf | Welt-X vorher | Nach sechs Frames | Nach Bestätigung und in der XML |
| --- | ---: | ---: | ---: |
| Tab, selektiv speichern | 404,723 m | 404,513 m | 404,303 m |
| Nach Reload, Enter, alles speichern | 404,303 m | 404,093 m | 403,883 m |

Jeweils derselbe Knoten innerhalb eines Laufs (225100 bzw. 239415). Die Vorschau setzte lokal X auf 0 zurück. Beim Bestätigen sprang es erneut auf 0,21 m, bevor die Automatik es wieder auf 0 setzte. Bereits vor dem Speichern war die Verschiebung doppelt. Beide Male wurden 14 Zaunpunkte gespeichert. Die XML und die aufeinanderfolgenden Backups bestätigen 42 statt 21 cm pro Eingabe. Das Gate blieb 4,35 m lang und an beiden Seiten verbunden.

#### Nachtest der beiden Bedienbefunde am 27. Dezember 2026

GE 10.0.14, Stand `9dd07e4`, neue isolierte Kopie der Testkarte mit eigenen Einstellungen, Backups und Test-XML. Die GE-Suite vor dem Laden der Vorschauen ergab **79 bestanden, 0 fehlgeschlagen, 0 übersprungen**. Anschliessend wurden 26 künstliche Zäune und Stall 103 mit seinem 13-teiligen Zaun geladen. Lua wählte die Ausgangsknoten und protokollierte die Werte. Die Eingaben und Schaltflächen wurden im GE bedient.

- [x] **R05/R08 · Stall 103.** Bisher prüfte das Toolkit die lokalen Abschnittswerte vor der Neuverankerung. Seit `dd11ddc` vergleicht es sie nach der Vorschau und aktualisiert geänderte Felder im selben Frame. Für jeden Lauf mit derselben frischen XML an Abschnitt 001 einmal lokal X = 0,21 m eingegeben. Nach sechs stabilen Frames stand lokal X auf 0 und Welt-X auf 404,513 statt 404,723 m. Tab mit selektivem Speichern und Enter mit Gesamtspeichern behielten exakt diese 21 cm Verschiebung bei. Beide XML-Ergebnisse waren bytegleich, beide Backups entsprachen der Ausgangsdatei. Nur Stall 103 änderte sich. Die 14 gespeicherten Punkte erhielten beide Anschlüsse und die Gatebreite von 4,35 m.
- [x] **R09 · Unbewegte Öffnung.** Die Speicherwege kehrten ohne XML-Änderung vor dem Neuaufbau zurück. Seit `9dd07e4` schliessen sie die temporäre Öffnung auch ohne Schreibvorgang. `SSquare` zweimal am Joint 1 → 2 geöffnet. Beide Speicherwege stellten jeweils vier statt fünf Punkte und `fencePoint_002_joint` her. Bei gleichzeitig geöffnetem `SSquare` und `ASquare` schloss selektives Speichern nur `ASquare` am Joint 2 → 3. Gesamtspeichern schloss danach `SSquare`. Die Auswahl blieb an Joint 003 von `ASquare`. XML-Prüfsumme und Anzahl der Backups blieben unverändert.
- [x] **Isolation.** Die Prüfsummen der ursprünglichen `placeables.xml`, `map.i3d` und `modDesc.xml` sowie der regulären Toolkit-Einstellungen blieben unverändert.

### Manuelle Bedienkombinationen auf der Testkarte · 27.12.2026

GE 10.0.14, Stand `41a6a39`. Frische Kartenkopie mit separater XML, Einstellungen und Backups. 23 künstliche Zäune und der originale Pferdestall 103 mit 13 Zaunsegmenten geladen. Auswahl, Bewegungen und Speichern über Toolkit, Scenegraph und GE-Attribute. Der Lua-Beobachter protokollierte nur die Auswahl und ihre Werte. Die Automatik lief zwischen den Feldeingaben weiter. Die Kombinationen erfolgten ohne Zwischenspeichern. Gleichzeitige Änderungen im selben Frame deckt der frühere Lua-Lauf ab.

#### R04 – Zehn von elf Kontakten bestanden

Je Paar zwei umgekehrt abgelegte Zielsegmente und ein Quellsegment. Am gewählten Knoten lokal X von 0 auf 1 m gesetzt und die Vorschau abgewartet. Bei allen zehn erfolgreichen Kontakten blieb genau das Ziel mit drei sortierten Segmenten und zwei deckungsgleichen Anschlüssen erhalten. Die Quelle entfiel. Die Auswahl am Ziel wurde nach dem letzten ausstehenden Auswahl-Frame kontrolliert.

| Paar | Bewegung | Richtung | Speichern | Auswahl danach |
| --- | --- | --- | --- | --- |
| 1 | Quelle, Endpunkt 002 | voranstellen | selektiv | Joint 002 |
| 2 | Quelle, Gate 001 | anhängen | selektiv | Gate 003 |
| 3 | Quelle, Gate 001 | voranstellen | selektiv | Gate 001 |
| 4 / 5 | Quelle, Abschnitt 001 | anhängen / voranstellen | selektiv | jeweils Abschnitt 001 |
| 6 | Ziel, Endpunkt 003 | anhängen | alle, erneut selektiv | **Fehler**, Endpunkt 003 statt Joint 003 |
| 7 | Ziel, Startpunkt 001 | voranstellen | alle | Joint 002 |
| 8 / 9 | Ziel, Gate 001 / 002 | anhängen / voranstellen | alle | jeweils Gate 002 |
| 10 / 11 | Ziel, Abschnitt 001 | anhängen / voranstellen | alle | jeweils Abschnitt 001 |

Bei Paar 2 reagierte das Fenster zeitweise nicht. Erst der erneute Klick speicherte den Merge. Kein Absturz und kein doppelter Merge.

**Paar 6 reproduzieren.** Bei Y = 68 m liegt T6 auf X = 99 mit Z = −292 → −290 und −300 → −292 in dieser XML-Reihenfolge. S6 liegt auf X = 100 mit Z = −290 → −288. Am `fencePoint_003_end` von T6 lokal X = 1 eingeben. In Frame 9474 lag Welt-X bei 100. Trotz gemeldetem Einrasten stand es in Frame 9480 wieder auf 99. Die lokale Y-Rotation wechselte dabei auf 0,4636 rad und in Frame 9487 zurück auf 0. Bei erneuter Auswahl und Eingabe derselbe Ablauf in Frames 18276, 18282 und 18289. Beide Speicherwege meldeten keine Änderungen. T6 und S6 blieben getrennt.

#### R06 bis R08 – Gate und Stallzaun

- **Gate bestanden.** Bei `SSingle/gate_002` lokal X = 0,25 m, danach Z = 8,104 m und Y-Drehung = 1,72° eingegeben. Die Automatik korrigierte die beobachtete X-Neigung von −0,2094 rad, die Z-Neigung von −2,86° und die Z-Skalierung von 1,7. Nach jedem Neuaufbau blieben die verschobene Position und die lokale Y-Drehung von rund 0,0298 rad erhalten. Selektiv zwei Punkte gespeichert. Beide Anschlüsse stimmten überein, Breite aus den auf Millimeter gerundeten Koordinaten 1,999725 m. Gesamtspeichern danach bytegleich.
- **Stallabschnitt bestanden.** Abschnitt 001 lokal um X = 0,21 m und Z = 0,08 m verschoben. Drehungen X/Y/Z = 4° / 0,172° / −2,86° und Skalierungen 1,5 / 2 / 1,7 nacheinander eingegeben. Neigungen und Skalierungen wurden zurückgesetzt. Gesamtspeichern übernahm 14 Punkte mit Welt-X/Z des Ankers bei 404,513 / 759,692 m und beiden Gate-Anschlüssen. Gatebreite 4,3499999997 m. Abschnitt 001 blieb ausgewählt.
- **Stallzaun-Wrapper fehlgeschlagen.** Nach diesem Speichern im Scenegraph `mptPreview_horseBarnMedium Fence` gewählt. Lokal Z = −4,5 m, Rotation X/Y/Z = 4° / −88° / 3° und Skalierung X = 2 nacheinander eingegeben. Z kehrte auf −4,876 m zurück. Bereits beim Zurücksetzen der X-Neigung (Frames 26109 → 26115) wechselte die lokale Y-Rotation von −1,5678 auf −1,5681 rad. Die Vorschau meldete zwei bewegte Punkte. Selektives Speichern schrieb beide Gate-Endpunkte einschliesslich der Anschlüsse in Segment 1–3 unerwartet neu. Die Breite stieg auf **4,3510194208 m** (+1,019 mm). Das Backup entsprach dem Stand vor den Wrapper-Eingaben. Weiteres Gesamtspeichern blieb bytegleich. Beim Schliessen erschien keine Warnung zu ungespeicherten Punkten.

Die Prüfsummen der ursprünglichen `map.i3d`, `placeables.xml`, `modDesc.xml` und der regulären Toolkit-Einstellungen blieben unverändert.

### Nachprüfung und Abschluss von T89

GE 10.0.14, isolierte Kopie der Testkarte mit eigener XML, Einstellungen und Backups. Für beide Merge-Läufe dieselbe Ausgangs-XML mit T6, S6 und Pferdestall 103 verwendet.

- **R04 bestanden (`7161612`).** Beim Aktualisieren der Attributfelder nach der automatischen Drehung konnte der GE den alten X-Wert zurückschreiben. Die Korrektur schützt die Verschiebung während dieses Aufrufs. Endpunkt per Testskript ausgewählt, lokal X = 1 direkt im GE eingegeben. Zuerst selektiv gespeichert und nach einem Neustart mit zurückgesetzter XML über «Save All Changes» wiederholt. Beide Male blieb Welt-X bei 100 m. T6 enthielt drei Segmente in der Reihenfolge Z = −300 → −292 → −290 → −288 m. S6 entfiel. Ausgewählt war `fencePoint_003_joint` bei X = 100 m.
- **R07/R08 – Ursache.** Die Automatik übernahm nach einer zurückgewiesenen Wrapper-Eingabe erneut Szenenpunkte. Dabei konnten auf Millimeter gerundete Gate-Koordinaten die präzisen Werte ersetzen. Im Vergleichslauf mit Lua-Eingaben änderten sich beim Zurücksetzen der Y-Drehung zwei Punkte. Beim Speichern stieg die Gatebreite auf 4,3510194208 m. Nur Segment 1–3 änderten sich. Ein erster Schutz nur bei erkanntem Reset bestand den Lua-Lauf, scheiterte aber mit Tab. Beim Verlassen der Felder übernahm der GE zusätzlich Z = −4,876000 statt −4,876007 m und einen Winkel von −1,567794486 statt −1,567800208 rad. Beide Abweichungen unterschritten die Toleranz und lösten wieder einen Neuaufbau aus.
- **R07/R08 bestanden (`d4242cd`).** Nach Neustart die XML nach dem Merge verwendet. Lua hat den Abschnitt wie oben bewegt, die 14 Punkte gespeichert und den Wrapper ausgewählt. Dann die fünf Eingaben direkt in den GE-Feldern wiederholt (Z = −4,5 m, Drehungen 4° / −88° / 3°, Skalierung X = 2). Mit Tab gewechselt, nach dem Aktualisieren der Attribute Rotation X und Z erneut angeklickt. Das Protokoll bestätigte jede Eingabe und die Rückkehr zur Referenz von −1,567800208 rad. Ohne echte Stallbewegung entfällt bei der automatischen Korrektur die erneute Übernahme der Punkte. Selektives und anschliessendes Gesamtspeichern meldeten keine Änderungen. Die XML blieb jeweils bytegleich (SHA-256 `22C0DAF157D121E228B92FF3D8EE4BBE904E3BB72084392B66ED9DC031A4CD2F`). Beide Anschlüsse stimmten exakt überein. Gatebreite 4,3499999997 m.

**T89 abgeschlossen.** 80 GE-Tests bestanden, keine Fehler oder übersprungenen Tests. Referenzprüfung bestanden. Die Prüfsummen der drei Originaldateien und der regulären Toolkit-Einstellungen blieben unverändert.

## T90 – Modellkoordinaten für Zaunpunkte und Gates

**Bestanden am 27.12.2026** mit GE 10.0.14 auf einer isolierten Kopie der Testkarte. Implementierung in `d2aaf21` und `e25d277`, Nachprüfung mit `93ec2d8`. Eigene Test-XML, Einstellungen und Backups. Auswahl, Bewegungen und Speichern per Lua im laufenden GE ausgelöst. Kopieren, Einfügen und Eingabe direkt im Toolkit geprüft. Das zusätzliche Einfügefeld existierte nur in der Testkopie.

- **Bedienung.** Das Fenster öffnete sich mit 1110 × 980 Pixeln. Deaktivierte Felder liessen sich im ersten Versuch nicht markieren. Die korrigierten Felder lassen sich markieren und setzen Eingaben sofort zurück. Eine eingegebene 9 änderte den kleinen Zaunpunkt bei `8 68 -215` nicht. Mit Strg+A, Strg+C und Strg+V liessen sich sowohl `-689.313 63.203 -561.989` als auch später der Einzelwert `-689.063` exakt übertragen. Abwählen leerte beide Feldgruppen.
- **Grosser Zaun.** Bei 1061 Kontrollpunkten blieb die Anzeige für Punkt 510 über 10 000 wiederholte Aktualisierungen stabil. Gesamtspeichern ohne Bewegung liess die XML bytegleich. Der Regressionstest prüft das Ausbleiben erneuter Feldschreibvorgänge. Keine FPS-Messung. Nach +0,25 m auf X und Gesamtspeichern war derselbe Punkt als Nummer 367 ausgewählt. Beide angrenzenden Segmente enthielten `-689.063 63.203 -561.989`.
- **Pferdestall 103.** Punkt 1 zeigte Modell-Y 55.907 bei Szenen-Y 55.9066162109375. Beim Gate 002 lieferte der gemeinsame Kontrollpunkt zunächst Z 753.960. Das Gate-Segment selbst liefert korrekt 753.961. Nach +0,25 m auf X und +0,03 rad um Y zeigte die Vorschau `404.973 55.907 758.311` und `404.842 55.907 753.962`. Nach selektivem Speichern stimmten Gate und beide Nachbaranschlüsse exakt damit überein.
- **Kleiner Zaun.** Endpunkt von X 16 auf 16,8 m verschoben. Nach automatischem Anschluss und Gesamtspeichern blieb der gemeinsame Punkt ausgewählt. Die Anzeige enthielt Gate-Start `16.8 68 -215` und Ende `18.8 68 -215`. Die XML enthielt den zusammengeführten Zaun.

Die abschliessende XML beider Vergleichsläufe war bytegleich (SHA-256 `7BBB9F963B81397FF20B1F5F1A08FF16164888E90D7D68EAAB19E1A6E9AD3179`).

## T91 – Scrollposition bei partiellen Tree-Aktualisierungen

**Bestanden am 27.12.2026** mit `93ec2d8` im selben GE-Testaufbau. Punkt 510 auswählen, manuell in die Mitte scrollen und die drei Aktualisierungen per Lua auslösen. Nach jedem Schritt Auswahl sowie erste und letzte sichtbare Zeile vergleichen.

- **Vorher.** Bereits die reine Beschriftungsaktualisierung wählte die Zaunwurzel im Tree, obwohl im GE Punkt 510 ausgewählt blieb. Beim Aktualisieren des darüberliegenden Stallzauns verschwand Punkt 510 aus dem Ausschnitt. Beim Neuaufbau des eigenen Zauns rückte er an den unteren Rand.
- **Nachher.** Bei `refreshEntry(zaun, false)`, `refreshEntry(stall, true)` und `refreshEntry(zaun, true)` blieben die sichtbaren Zeilen 492 bis 529 und die Auswahl 510 unverändert. Die Beschriftungsaktualisierung vermeidet eine erneute Wurzelauswahl. Bei gleicher Struktur aktualisiert das Toolkit die Datenverweise der bestehenden Zeilen.
- **Abgrenzung.** Echte Strukturänderungen wie Merge oder Neusortierung können den sichtbaren Bereich ändern. Hier zählt die Wiederherstellung des logischen Punkts wie bei T90.

81 GE-Tests bestanden, 0 fehlgeschlagen, 0 übersprungen. Die Prüfsummen von `placeables.xml`, `map.i3d`, `modDesc.xml` und den regulären Toolkit-Einstellungen blieben unverändert. Die isolierte Kopie wurde entfernt.

## T92 Placeable-Details

**Fachlich abgeschlossen am 28.12.2026.** [Abnahmeergebnis und Grenzen](#t92--ergebnis-der-abnahme-auf-qhd). Die folgenden Teilprüfungen sind chronologisch dokumentiert.

**Teilabnahme am 27.12.2026.** [Prüfmatrix](PlaceableDetailSpezifikation.de.md#prototyp-und-regressionstests) mit GIANTS Editor 10.0.14 und FS25 1.26.0.0. Vollständige isolierte I3D der Testkarte mit eigener Toolkit-Konfiguration, separaten Backups und einer auf sechs Einträge reduzierten XML. Der Kiosk ohne passenden Scenegraph-Knoten blieb bewusst als Negativfall enthalten. Eine Leuchte wurde nur in der Kopie zum echten Preplaced konvertiert. Für das Spiel wurden fünf Einträge, eigene Mod-Kopien und ein leeres Testprofil verwendet.

| Fall | Ausgeführt und beobachtet | Noch zu prüfen |
| --- | --- | --- |
| GE-01 | Bei 1110 × 980 den Namen eines Brunnens eingetippt, zur Pumpe und zurück gewechselt, Entwurf gespeichert. GE-Auswahl per Lua mit Stallzaunkind, Zaunpunkt 510, Mehrfachauswahl und Abwahl sperrt das Formular. | Filter, Gruppen, Aufklappzustand, Scrollposition, schmale Startbreite, lange Pfade und drei DPI-Stufen. |
| GE-02 | Beide Schalter am Preplaced per GE-Lua jeweils auf false, true und nicht gesetzt gespeichert und am Node zurückgelesen. Die UI initialisiert die Auswahl nullbasiert, liest sie einsbasiert. | Alle Übergänge per Maus mit Reload und gezieltem Abgleich bei unveränderter XML. |
| GE-03 | Name, Übersetzungsschlüssel und Farm-ID 0 im Preplaced-XML ohne Dateiname und Transforms gespeichert. Nach Entfernen der temporären Vorschauen I3D gespeichert und erneut geöffnet. Bild als offizielles Attribut geschrieben, Hinweis zum Speichern der Karte gesehen. | Alle entfernten Attribute nach weiteren Ladezyklen prüfen. |
| GE-04 | Im echten DDS-Dialog das Map-Icon gewählt, erneut geöffnet und abgebrochen. Entwurf blieb erhalten. Speichern ergab `$mapdir$/icon_<TestMap>.dds`. Grenzen, fehlende Datei und Typ zusätzlich per Lua geprüft. | PNG, Quell-Mod, Legacy-Startordner und Negativfälle im nativen Dialog. |
| GE-05 | Ein ergänztes leeres Bildelement überstand die Namensänderung, ausdrückliches Entfernen gelang. Nachträglich hinzugefügtes Attribut blockierte den Lua-Test vor dem Schreiben. | Unbekannte Attribute, Kinder und externe Bearbeitung mit echten XML-Handles wiederholen. |
| GE-06 | Detail-Save liess die Verschiebung des Pferdestalls um 0,5 m offen. Auswahl speicherte danach eine Transformation und 14 Punkte. Bei zwei Entwürfen speicherte die Auswahl nur den ersten, danach Alle den zweiten. | Gleichzeitige Gate- und Formularänderung sowie Merge-Konflikt manuell prüfen. |
| GE-07 | Reload abgebrochen und einen Entwurf verworfen, dabei Dialogantworten per Callback simuliert. Fünf temporäre Vorschauen entfernt, echter Node blieb erhalten. | Speichern, Abbrechen und Verwerfen für Reload, XML-Wechsel, Leeren und Schliessen vollständig durchklicken. |
| GE-08 | Kiosk ohne Treffer gesperrt. Doppelte ID und Identitätswechsel in Lua blockiert. | Doppelte Nodes, generierte IDs und Zieltausch bei geöffnetem Dialog in GE. |
| GE-09 | Ein injizierter Wechsel von `mpt01_displayName` nach Backup stoppte vor dem Schreiben. Nach Rücknahme gelang derselbe Entwurf. | Fehler beim Schreiben, Verifizieren, Wiederherstellen und Editor-Abgleich in GE einzeln provozieren. |
| GE-10 | Grosser Zaun mit 1061 Punkten, Stall und Abwahl im GE. | Vollständige Liste, RiceField, wiederholte partielle Aktualisierungen und Laufzeitmessung. |
| FS-01 | Neue Spielstände mit ZIP und Ordner, danach geändertes Preplaced-Bild im Ordner-Spielstand erneut geladen und gespeichert. Details unten. | Preplaced im ZIP mit korrigierter Quelle, Bild allein aus der I3D, PNG und Sichtkontrolle im regulären Spielmenü. |

**Bildwirkung im Spiel.** Die Pfade wurden für die Spielproben direkt in der Test-XML vorgegeben. Ein Testskript prüfte den von `getImageFilename` gelieferten Pfad, die Textur und das Erzeugen eines Overlays. Map-Icon, Pferdehof und `$moddir$FS25_MeadowFence_placeables/icon_meadowFence.dds` funktionierten gepackt und entpackt. FS25 speicherte auch `$mapdir$/` als `$moddir$<Kartenname>/`. Entpackt kamen vier gültige Texturen einschliesslich Leuchte zurück. Nach Austausch von Bakery gegen CowFarm nur im Spielstand lud FS25 das geänderte Bild trotz unveränderter I3D. Es gab keine neuen Bildladefehler. Neue Basegame-Bildpfade bleiben zurückgestellt.

**Separater Konvertierungsbefund.** Die konvertierte Leuchte erzeugte im ZIP zwei Ladefehler. Das I3D-Attribut `xmlFilename` begann mit `data/placeables/…`. FS25 suchte im Kartenpaket. In der entpackten Gegenprobe gelang das Laden mit `$data/placeables/…`. Die Korrektur betraf nur die Testkarte. Dieser Befund betrifft die Objektquelle und ist unabhängig vom Bildpfad. [Korrektur und Nachtest](#konvertierung-von-basegame-objekten)

**Automatisierung.** 20 Gruppen in [PlaceableDetailRegression.lua](PlaceableDetailRegression.lua) mit Lua 5.4, davon elf am Prototyp. Die Produktivtests prüfen unter anderem die Zusammenführung, den Abbruch vor dem Schreiben, den Backup-Pfad bei fehlgeschlagener Wiederherstellung und die Wiederholung der Projektion ohne zweiten XML-Commit. Die Tests verwenden XML-Doubles. Im frischen GE-Prozess bestanden 81 Tests einschliesslich Gate- und Merge-Pfaden, 0 fehlgeschlagen, 0 übersprungen. Die Altbedienung für optionale Attribute bleibt bis zur Prüfung von Zaun und RiceField erhalten.

**Nachtest im frischen Editor.** Der erste Versuch mit nachgeladenem Code im laufenden GE überschrieb den injizierten Fremdwert. Nach explizitem Neuladen des Detailmoduls und erneut nach vollständigem GE-Neustart stoppte die zweite Prüfung mit `Scenegraph changed before write: displayName`. Die erneute Speicherung nach Konfliktauflösung hinterliess keinen offenen Entwurf. Der Neustart bestätigte auch das Bakery-Bild aus der gespeicherten I3D. Nach dem Wechsel auf CowFarm und Leeren der Vorschauen enthielt die gespeicherte I3D den neuen relativen Pfad und keine temporäre Toolkit-Gruppe. Im letzten GE-Log blieben zwei Warnungen zur Verzeichnistiefe der Skriptordner. Die Prüfsummen der ursprünglichen `placeables.xml`, `map.i3d`, `modDesc.xml` und der regulären Toolkit-Einstellungen blieben unverändert.

### Nachtest vom 28.12.2026

**Zwischenstand.** Stand `7149309`, GIANTS Editor 10.0.14 und FS25 1.26.0.0. Frische Kopie der Testkarte mit eigener Toolkit-Konfiguration, eigenen Backups und eigenem Spielprofil. Für die Bedienung fünf Einträge, für die Reisfeldprobe zusätzlich ein künstliches RiceField, für den Lasttest die vollständige Liste. Nur in der Kopie wurde die Leuchte zum Preplaced konvertiert. Die folgende Auswertung ergänzt den Stand vom 27.12. und unterscheidet Bedienung von gezielten Eingriffen per GE-Lua.

| Fall | Ergebnis |
| --- | --- |
| GE-01 | Filter per Maus von Alle auf Basegame und zurück (5 → 3 → 5). Bildentwurf am Haus blieb erhalten. Bei Startbreite 960 öffnete die Schaltfläche das separate Formular mit Bildpfad und Speicheraktionen. **Abweichungen** beim Abbrechen des Schliessens (Auswahl und Entwurf zurück, zuvor aufgeklappter Zaun zu) und beim Hausnamen nach dem Laden (`%s 02 %s (%s)` statt des aufgelösten Namens). |
| GE-02 | Beide Schalter an der Leuchte per Maus von nicht gesetzt über false und true wieder auf nicht gesetzt gebracht, nach jedem Schritt gemeinsam gespeichert. XML entsprechend geändert, nach Reload beide Attribute weiterhin entfernt. **Fehlender Hinweis** bei abweichendem Node, siehe unten. |
| GE-03/04 | PNG im nativen Dateidialog gewählt und beim Neuladen als `$mapdir$/test.png` gespeichert. Am Preplaced per Lua wieder entfernt, offizieller Wert leer. Anschliessend Bakery gesetzt, Vorschauen entfernt und I3D im GE gespeichert. Haus-DDS im Dateidialog aus dem Quell-Mod gewählt. Eine DDS ausserhalb der erlaubten Ordner wurde abgewiesen, der Entwurf blieb `$moddir$FS25_modernHouseSet/icon_modernHouseSet.dds`. |
| GE-05 | GE-Lua mit echten XML-Dateien. Zusätzliches Attribut, fremdes Kind und nachträglich geänderter Dateiname blockierten jeweils das Entfernen. Ohne Konflikt gelang die Entfernung. |
| GE-06 | `gate_002` von fence13 per GE-Lua um 30 cm in X verschoben, Detailformular am Gate gesperrt. «Save All Changes» per Maus schrieb das Hausbild und zwei Zaunpunkte in einer Transaktion ohne Transformänderung oder Normalisierung. In der vollständigen Liste wies die XML-Transaktion die per Lua kombinierte Zusammenführung zweier fence13-Einträge mit einer Namensänderung vor dem Schreiben zurück. SHA-256 der XML unverändert. |
| GE-07 | Abbrechen und Speichern in den echten Dialogen für Neuladen, XML-Wechsel, Leeren und Schliessen geprüft. Aktionen und Entwürfe teils per Lua vorbereitet. Abbruch erhielt die Entwürfe. Speichern schrieb PNG bzw. Namen in die jeweilige Ausgangsdatei. **Fehler** nach Speichern beim Reload der Leuchte. Trotz «4 loaded, 1 existing, 0 failed» blieb das Formular über eine Minute mit «Loading previews» gesperrt. Auswahlwechsel löste die Sperre. |
| GE-08 | Zweiter echter Scenegraph-Knoten mit gleicher ID und `Placeable.onCreate` sperrte das Ziel, danach wieder eindeutig. Per GE-Lua einen anderen Vorschauknoten nach Entwurfserstellung zugewiesen, doppelte XML-ID und Kollision einer generierten ID separat erzeugt. Alle drei Speicherungen wurden blockiert. |
| GE-09 | Fehler per Lua im GE injiziert. Schreib- und Verifikationsfehler stellten die XML wieder her, Entwurf blieb erhalten. Bei ausgefallener Wiederherstellung wurden Sicherungspfad und Fehler gemeldet. Sicherung zurückgespielt. Fehler beim Aktualisieren nach bestätigtem Schreiben ergab «XML saved, editor sync pending». Wiederholung gelang ohne weitere XML-Transaktion. |
| GE-10 | 380 Einträge, 379 Vorschauen, acht Stallzäune. Einziger fehlender Treffer war der bekannte Kiosk. Am Zaun mit 1061 Punkten blieb Punkt 510 nach 20 Teilaktualisierungen ausgewählt und sichtbar (zusammen 15,2 ms). 20 Wechsel zwischen Brunnen und Pumpe inklusive `refreshPanels` und `refreshViewport(true)` dauerten 37,06 s. Vier Wechsel ohne erzwungenes Neuzeichnen dauerten 43,4 ms. Einzelmessungen per GE-Lua, keine isolierte Messung der Formularzeit. Im schmalen Modus ohne Auswahl während 36,94 s keine Aufrufe von `imageRoots`, `XMLFile.load` oder `MPTPlaceableDetail.begin`. |

**GE-04 ergänzend.** Über GE-Lua die Startpfade ermittelt und den nativen Dialog geöffnet. Vorhandener `$data`-Pfad und relativer Bakery-Pfad öffneten die richtigen Ordner. Die per Hand eingegebenen Dateien (fehlende DDS, DDS im Nachbarordner `FS25_<TestMap>_extra`, `modDesc.xml`) kamen vom Dialog zurück. Die anschliessende Prüfung durch `imageReference` wies alle drei ab.

**Kompatibilität.** Die Reisfeldprobe lud sechs von sechs Einträgen. Das neue Formular sperrte Zaun und Reisfeld wie vorgesehen. Der bisherige Handler `updateSelectedOptionalBooleanAttribute` schrieb dagegen an beiden Wurzeln `canBeDeletedOverwrite="false"` in die XML. Die direkte Abfrage des gleichnamigen User-Attributs ergab jeweils nil. Die anschliessende Spielprüfung ist unter [T93](#t93--metadaten-an-zaun--und-reisfeldwurzeln) dokumentiert.

**GE-02 reproduzieren.** Am Preplaced `canBeDeletedOverwrite=true` speichern, nur das User-Attribut am Knoten entfernen, mit dieser Ausgangslage einen neuen Entwurf beginnen und explizit true über `MPTPlaceableDetail.set` und `save` bestätigen. Ergebnis im GE-Log war `resync XML=true true node=nil`. Die Feldliste berücksichtigt nur Abweichungen vom XML. Der erfolgreiche Rückgabewert gewährleistet in diesem Fall keinen Abgleich mit dem Knoten. Das fehlende Attribut wurde für die weiteren Tests wieder gesetzt. Bei Wiederholung per Maus stand im separaten Fenster ohne Warnung «Yes (true)». Nach Nein und zurück auf Ja stand dort «No pending edits», Speichern war deaktiviert, Entwurf und Attribut blieben nil. Kein neuer XML-Schreibvorgang ist hier korrekt. Es fehlt die in der Spezifikation vorgesehene Kennzeichnung der Abweichung. Ein erneutes Laden der XML stellte true am Node wieder her.

**FS-01 mit gepackter Karte.** Modbeschreibung, I3D, Karten-XML, Diagnose-Skript und Test-PNG im ZIP per SHA-256 geprüft. Leuchte mit korrigierter `$data/`-Quelle und `customImageFilename="$mapdir$/maps/placeables/farms/mapIcon_bakery.dds"` in der I3D. Für diese Gegenprobe wurde nur in der Paketkopie der zugehörige Bild-Override aus der Karten-XML entfernt.

1. Neue Karriere gestartet. Beim Messpunkt nach 2,5 Sekunden lieferte die Leuchte `customImageFilename=nil` und `getImageFilename()` das Standardbild `store_lightResidential02.png`. Brunnen-PNG und Haus-DDS ergaben jeweils eine gültige Textur und ein Overlay.
2. Spiel gespeichert. In `savegame1/placeables.xml` stand für dieselbe Preplaced-ID das Bakery-Bild mit `$mapdir$/`. Der I3D-Wert gelangte also in den Spielstand.
3. Unveränderten Spielstand erneut geladen. Jetzt lieferten alle drei Objekte die erwarteten Bilder, gültige Texturen und Overlays. Nach erneutem Speichern waren alle drei Pfade paketrelativ, Bakery nun mit `$moddir$FS25_<TestMap>/`. Keine Fehler im Spiel-Log. FS25 erzeugte die fehlenden Mipmaps des Test-PNG auf der CPU. Die Messung belegt keinen durchgehend sichtbaren Bildwechsel im regulären Menü.

**Zwischenstand vor der ergänzenden Bedienprüfung.** Befunde bei Baumzustand, Titel, Attributabweichung und Reload nachprüfen. Drei DPI-Stufen, Verwerfen in allen vier Dialogen, vollständige Bedienung des Merge-Konflikts, Zieltausch im offenen Dateidialog, Spielwirkung für Zaun und Reisfeld sowie Sichtkontrolle im regulären Spielmenü stehen aus. Die Originaldateien (Karten-XML, I3D, Modbeschreibung) und die regulären Toolkit-Einstellungen hatten unveränderte SHA-256-Prüfsummen.

### Ergänzende Bedienprüfung am 28.12.2026

Fortsetzung in derselben isolierten GE-Sitzung mit Stand `7149309`. Der Testtreiber legte die Ausgangszustände an. Die Auswahl der Dialogantworten sowie die Speicheraktionen erfolgten per Maus.

**GE-07 – Verwerfen bestanden.** Jeweils nur einen künstlichen Namensentwurf am Brunnen angelegt, zur Pumpe gewechselt, im echten Dialog «Discard detail drafts» gewählt und mit «Continue» bestätigt. Vor und nach jedem Durchgang waren die SHA-256-Prüfsummen der drei Test-XML-Dateien und der I3D identisch. Der Entwurfsspeicher war jeweils leer.

| Aktion | Beobachtung |
| --- | --- |
| Neuladen | Vier Vorschauen neu geladen, Leuchte als vorhandener Knoten erkannt, kein Ladefehler. |
| XML-Wechsel | Wechsel von fünf auf sechs Einträge einschliesslich Reisfeld. Kein Entwurf am gleich indizierten Ziel. |
| Leeren | Vier temporäre Vorschauen entfernt, am Brunnen kein Vorschauknoten mehr. |
| Schliessen | Toolkit geschlossen und erneut geöffnet, fünf vorhandene Objekte erkannt. Angefordert und initialisiert jeweils 1054 × 980. |

**GE-06 – Konflikt abgefangen.** Zwei separate fence13-Einträge mit je einem künstlichen Segment. Den Anfang des zweiten per GE-Lua bis auf 15 cm an das Ende des ersten verschoben. Die Vorschau rastete ein. «Save All Changes» mit gleichzeitigem Namensentwurf verweigerte die Zusammenführung, SHA-256 blieb gleich. Das Statusfeld schnitt den Hinweis ab, die vollständige Meldung stand im GE-Log. Der Entwurf blieb erhalten. «Save metadata» schrieb nur den Namen. Beide Segmente blieben getrennt, der zweite Start stand weiterhin bei X = −268 m. Die Bewegung wurde anschliessend durch Neuladen zurückgesetzt.

**GE-08 – Zielwechsel abgefangen.** Über «Browse image» das Karten-Icon im nativen Dialog gewählt. Der Testtreiber ersetzte direkt vor Rückgabe an das Formular den Verweis auf den Brunnen durch den auf die Pumpe. «Image target changed» erschien, es entstand kein Bildentwurf. Anschliessend ursprüngliche Zuordnung wiederhergestellt. Der Austausch war injiziert, die Dateiwahl erfolgte manuell.

**FS-01 – Sichtkontrolle im Spiel bestanden.** Frische Karriere in FS25 1.26.0.0 mit entpackter Kartenkopie, 28 separaten Mod-Kopien und isoliertem Profil. Neun Testeinträge, darunter die konvertierte Leuchte, fence13, ein künstliches Reisfeld und drei Gebäude aus der vollständigen Karte. Bilder und Hofzuordnung für die Sichtprobe direkt in der Test-XML vorgegeben. Im regulären Kartenmenü die Hotspots angeklickt. Die Getreidemühle zeigte das absichtlich zugewiesene Pferdehofbild (`$mapdir$/maps/placeables/farms/mapIcon_horseFarm.dds`), die Bäckerei das Logo des Gebäudepakets aus `$moddir$FS25_<BuildingPack>/icon_buildingPack.dds`. Das Spiel speicherte beide als paketrelative Pfade. Alle vier Bildreferenzen einschliesslich Leuchte mit XML-Eintrag und Kuhstall ergaben gültige Texturen und Overlays. Das abweichende Verhalten der Leuchte beim ersten Start allein mit I3D-Wert bleibt separat zu beurteilen.

**Zaun und Reisfeld – Spielwirkung bestätigt.** Beide im bisherigen Editor gesetzten Werte `canBeDeletedOverwrite="false"` standen nach dem Laden und nach beiden Speichervorgängen am richtigen Objekt. Im neu geladenen Spielstand lieferte die reine Abfrage von `getSellAction()` für fence13 und `mptTestRice` jeweils `SELL_AND_SPECTATOR_FARM`, obwohl das separate Basisfeld `canBeDeleted` true war. Brunnen und Pumpe ohne Override lieferten `SELL_AND_DELETE`. Kein Verkauf durchgeführt. Keine Fehler im Spiel-Log. Damit ist der bisherige Bearbeitungsweg für dieses Feld spielrelevant. Vor einer Ablösung muss die neue Ansicht diese Funktion ebenfalls anbieten.

**Zwischenstand vor dem DPI-Test.** Die spätere [DPI-Prüfung](#dpi-test-ge-01-am-28122026) ergänzt diesen Stand. Die Befunde zu Baumzustand, Hausname, fehlender Kennzeichnung abweichender Node-Werte und gesperrter Ansicht nach Reload sowie den abgeschnittenen Konflikthinweis nach einer Korrektur erneut prüfen. Originalkarte und reguläre Toolkit-Einstellungen laut SHA-256 unverändert.

### DPI-Test GE-01 am 28.12.2026

**Teilweise bestanden.** GIANTS Editor 10.0.14, Stand `7149309`, isolierte Testkarte mit sechs Testeinträgen in `merge.xml`. Hauptanzeige 2560 × 1440, Windows-Skalierung von 100 % über 125 %, 150 % und 200 % zurück über 150 % auf 100 %. Ausgangswert und Auflösung am Ende in Windows kontrolliert. Zweite Anzeige unverändert. Kein 4K-Test.

Für jede Speicherprobe per GE-Lua die konvertierte Leuchte ausgewählt und einen eigenen Namen vorbereitet. Speicheraktion per Maus, danach den Namen direkt in der Test-XML zurückgelesen. Der Bildpfad `$mapdir$/maps/placeables/farms/mapIcon_bakery.dds` blieb in beiden Ansichten lesbar. Die Grössen in der Tabelle sind GE-Fensterwerte, keine physischen Pixel.

| Skalierung | Separates Detailfenster bei Breite 1054 | Integrierte Ansicht bei Breite 1210 |
| --- | --- | --- |
| 100 % | «Save metadata» schrieb DPI100. | 1210 × 980. Nach Rückstellung beide unteren Schaltflächen sichtbar, DPI100wide per «Save metadata» gespeichert. |
| 125 % | Zusatzprobe im laufenden Fenster. DPI125 gespeichert. | Nicht separat geprüft. |
| 150 % | DPI150 gespeichert. Nach erneutem Öffnen 1054 × 912 statt 1054 × 980. Detailfenster liess sich erneut aufrufen. | 1210 × 912. Beide unteren Schaltflächen sichtbar, DPI150wide per «Save metadata» gespeichert. |
| 200 % | DPI200 gespeichert. Nach erneutem Öffnen 1054 × 672. «Placeable details…» noch erreichbar. | 1210 × 672. **«Reset» und «Save metadata» fehlen** auch mit offenem Entwurf. «Save Selected Changes» schrieb DPI200wide mit einem Metadatensatz, ohne Transform- oder Zaunänderungen. |

**Reproduktion.** Bei 200 % das Toolkit mit gespeicherter Position X = 385, Y = 60 und Grösse 1054 × 980 erneut öffnen. Rechts fehlen Teile der Pfadauswahl, unten liegt die Statuszeile ausserhalb der Arbeitsfläche. Bei 150 % reicht die Unterkante ebenfalls unter die Taskleiste. Als Gegenprobe in den isolierten Einstellungen X = 0, Y = 0 und 1210 × 980 setzen und das Toolkit erneut öffnen. Bei 200 % passt das Fenster nun in die Arbeitsfläche, die integrierte Detailspalte endet aber nach den Bildaktionen. Die Detailaktionen bleiben abgeschnitten. Bei 150 % und 100 % erscheinen sie wieder.

**Folge für T92.** Gespeicherte Position und Fenstergrösse gemeinsam auf die verfügbare Arbeitsfläche begrenzen. Bei geringer Höhe beide Detailaktionen erreichbar halten und nach der Korrektur erneut prüfen. Die globale Auswahlaktion kann weitere Änderungen einschliessen und ist kein gleichwertiger Ersatz.

### Korrekturprüfung T92 am 28.12.2026

GIANTS Editor 10.0.14, frische vollständige Kopie der Testkarte mit separater Konfiguration, XML und Backups. Erst fünf Einträge, ab der Konfliktprobe zwei zusätzliche künstliche fence13. GE-Lua bereitete Ausgangslagen und Entwürfe vor. Dialogantworten, das Öffnen des Zaunzweigs und die unten genannten Speicheraktionen erfolgten per Maus.

| Fall | Ursache und Nachtest |
| --- | --- |
| GE-01 | Die Eltern-XML enthielt eine Namensvorlage. Vor der Korrektur im GE `%s 02 %s (%s)`, danach «Modernes Häuser Set» aus der Modbeschreibung. Das ist ein Ersatzname, keine Übersetzung der einzelnen Hausvariante. |
| GE-01 / GE-07 | Beim Schliessen zerstört GE den Baum. Nach «Cancel» waren die Pumpe und ihr ungespeicherter Name `Tree92` ausgewählt, fence13 und «Zaunabs. 001» weiterhin offen und `gate_002` sichtbar. Die Wiederherstellung verwendet Faltungsereignisse und die Zuordnung der neuen Baumzeilen. |
| GE-02 / FS-01 | An der konvertierten Leuchte `canBeDeletedOverwrite=true` gespeichert, am Knoten entfernt und denselben Wert bestätigt. Die bisherige Normalisierung verdeckte das fehlende Attribut. Der direkte Aufruf meldete nun «XML unchanged» und das betroffene Feld. Stern sowohl am Schalter als auch am nur in der I3D gesetzten Bäckereibild. «Save Selected Changes» übernahm genau einen Metadatensatz und keine Transformation. XML enthielt danach `true` und `$mapdir$/maps/placeables/farms/mapIcon_bakery.dds`. |
| GE-07 | Entwurf `Reload92` vor Reload mit «Save all changes» bestätigt. Vier Vorschauen geladen, ein vorhandener Knoten, kein Fehler. Der Status «Loading previews» verschwand ohne Auswahlwechsel. Eingabefeld aktiv und Schalter am Knoten wieder true. Vorher wurde die Ansicht vor dem Ende des Neuaufbaus aktualisiert. |
| GE-06 | Zweiten Testzaun auf 15 cm Abstand verschoben. «Save All Changes» mit Namensentwurf `Merge92` stoppte vor dem Schreiben. SHA-256 der XML identisch, Entwurf erhalten. «Save metadata and transforms before merging fences.» einschliesslich vorangestellter Fehlermeldung und Kartenhinweis vollständig sichtbar. |

**Bild beim ersten Spielstart.** Die FS25-Referenz in `Placeable.lua` liest den Bildpfad aus `.customImage#filename`. Fehlt er, kann `getImageFilename()` das Store-Bild liefern. Die Korrektur macht den fehlenden XML-Abgleich sichtbar. Das Toolkit überschreibt beim Öffnen keine Dateien. Für den Spielnachweis gelten die obigen FS-01-Läufe mit und ohne XML-Eintrag. Kein neuer FS25-Start in dieser Korrekturprüfung.

**GE-01 bei hoher Skalierung.** Windows-Hauptanzeige 2560 × 1440. GE begrenzt beim Einpassen die Grösse, rechnet aber den gespeicherten Versatz nicht ein. Ein unsichtbares Fenster misst die verfügbare Fläche vor dem Öffnen. Negative Desktopkoordinaten bleiben wegen möglicher Zweitmonitore erhalten. Die kompakteren Zeilen schaffen Platz für beide Detailaktionen.

| Skalierung | Vorgegeben bei X = 385, Y = 60 | Tatsächlich im GE |
| --- | --- | --- |
| 100 % | 1110 × 980 | 1110 × 980 bei 385, 60. «Reset» am Pumpenentwurf benutzt. |
| 150 % | 1054 × 980 | 1054 × 912 bei 385, 0. Unterkante innerhalb der Arbeitsfläche. |
| 200 % | 1054 × 980 | 1054 × 672 bei 226, 0. Rechte und untere Kante innerhalb der Arbeitsfläche. |
| 200 % | 1210 × 980 | 1210 × 672 bei 70, 0. «Reset» und «Save metadata» sichtbar und aktiv. Mit «Save metadata» `DPI200fix` gespeichert, XML samt unverändertem Bildpfad kontrolliert. |

Anschliessend Windows auf 100 % zurückgesetzt und 2560 × 1440 kontrolliert. Keine physische 4K-Anzeige geprüft. Bei 200 % endet die linke Werkzeugleiste im Reiter Fence vor den Koordinatenfeldern. Diese gehören zur separaten Zaunbearbeitung.

**Konvertierung und Stabilität.** Im ersten Lauf endete der GE bei der kombinierten Konvertierungs- und Metadatenprobe nach dem Schreiben der Leuchten-XML. Windows meldete `0xc0000374` in `ntdll.dll`. Eine eindeutige Zuordnung des Heapfehlers ist damit nicht möglich. Die Konvertierung hebt jetzt vor dem Löschen der Vorschau die Auswahl auf. Nach Neustart aus der unveränderten Test-I3D und Wiederherstellung des Leuchteneintrags gelang die Konvertierung. Nach der vollständigen Suite zusätzlich den Brunnen und eine zweite Testleuchte mit eigener ID konvertiert, jeweils im selben Durchlauf ausgewählt, Schalter gespeichert, fehlendes Attribut geprüft und Bild per Auswahl gespeichert. Kein erneuter Absturz. Fünf temporäre Vorschauen entfernt, isolierte I3D gespeichert. Beide Leuchten-IDs und Bildattribute in der I3D kontrolliert.

**Regression.** Bei geladenen Vorschauen zunächst 52 bestanden und 30 aus Schutzgründen ausgelassen. Mit leerem Vorschauordner 81 bestanden, eine veraltete Erwartung zum Zusatz «Save map in GE» fehlgeschlagen. Erwartung an den Zustand der Karte gebunden. Schlusslauf mit leerem Vorschauordner und isoliertem Testpfad **82 bestanden, 0 fehlgeschlagen, 0 übersprungen**. Neue Prüfung für fehlende und explizit falsche Attribute, reine XML-Namen und abweichende Bilder. Referenzprüfung bestanden. SHA-256 der Original-I3D, der Placeables, der Modbeschreibung und der regulären Toolkit-Konfiguration unverändert.

### Direktwahl und Detailbreite am 28.12.2026

GE 10.0.14 bei 100 % Skalierung, neue isolierte Testkarte mit eigenen Einstellungen, Backups und den ersten drei Originaleinträgen in der Test-XML. GE-Lua bereitete die Entwürfe und einzelne Aktionen vor. Die Antworten erfolgten per Maus im echten Dialog. Die früheren Schritte mit Liste und «Continue» beschreiben den alten Stand.

| Probe | Beobachtung |
| --- | --- |
| «Reload XML Data» und «Cancel» | Dialog im Bildschirmbild 482 × 126 Pixel. Alle drei Aktionen direkt sichtbar. Der Brunnenentwurf `TestButton` blieb im Formular und im Entwurfsspeicher. SHA-256 der Test-XML unverändert. |
| Schliessen und X im Dialog | Hauptfenster wieder aufgebaut, erneut 1210 × 980. Entwurf erhalten, SHA-256 unverändert. |
| «Save all changes» vor Reload | Ein Klick. Ein Backup, Brunnenname in der XML, drei Vorschauen geladen, kein Fehler und kein offener Entwurf. |
| «Discard detail drafts» | Echter Button und produktive Entscheidungslogik mit separatem künstlichem Entwurfsspeicher. Fortsetzung mit leerem Speicher, SHA-256 der Test-XML unverändert. |
| «Save metadata» vor Konvertierung | Zweizeilige Frage und drei vollständig lesbare Schaltflächen. Pumpenname `PumpButton` in der XML, Brunnenname erhalten. Die Fortsetzung meldete den Aufruf ohne tatsächliche Konvertierung. |
| Fensterbreiten | GE initialisierte 1210, 1054 und 1080 jeweils mit der angeforderten Breite und Höhe 980. Bei 1210 und 1080 blieb die rechte Spalte 360 breit. Bei 1054 öffnete «Placeable details...» ein separates Fenster. In allen drei Ansichten waren die sechs Felder und beide Aktionszeilen sichtbar. |

**Regression und Isolation.** 83 GE-Tests bestanden, 0 fehlgeschlagen, 0 übersprungen. Der neue Test prüft Abbruch, zwischenzeitlich geänderte Entwürfe und getrenntes Verwerfen für ein Objekt oder alle Objekte. Referenzprüfung und `git diff --check` bestanden. SHA-256 der ursprünglichen I3D, Placeables, Modbeschreibung und regulären Toolkit-Einstellungen unverändert. Andere DPI-Stufen wurden für diese Änderung nicht erneut geprüft.

### Detail view und Fenstergrösse am 28.12.2026

GE 10.0.14 mit frischer Kopie der Testkarte, eigener Konfiguration, eigenen Backups und den ersten drei Einträgen der Karten-XML. 100 % Windows-Skalierung. Die Höhenangabe war jeweils 980. Auswahl und Fensterbreite per Maus und Tastatur geprüft. GE-Lua bereitete einen Namensentwurf vor und öffnete das Toolkit für die Speicherproben erneut.

| Probe | Beobachtung |
| --- | --- |
| Wechsel mit offenem Entwurf | Bei 1413 Breite von «Automatic» auf «Separate window» gewechselt. Baum über die verfügbare Breite, «Placeable details...» öffnete das Formular mit `TestButton`. «Integrated» schloss das Detailfenster und zeigte denselben Entwurf rechts. Speichern gelang. |
| Verkleinern und Reiterwechsel | Mit «Integrated» von 1413 auf 1055 gezogen. Beim Wechsel von Advanced zu Fence und zurück blieb die Breite 1055. Die Steuerelemente einschliesslich der Koordinatenfelder waren sichtbar. |
| Automatik | Bei 1055 auf «Automatic» gewechselt. Nach dem erneuten Öffnen mit 1413 erschien die Detailspalte. Beim Ziehen auf 1055 wechselte die Anzeige direkt zur Schaltfläche unter dem Baum. |
| Profil | «Separate window» gewählt und regulär geschlossen. GE speicherte 1055 × 980 und öffnete in derselben Grösse. Nach Änderung nur der Breite auf 1413 blieb die separate Ansicht beim erneuten Öffnen erhalten. |

**Regression.** 83 GE-Tests bestanden, 0 fehlgeschlagen, 0 übersprungen. Die Profilprüfung deckt getrennte Werte pro Map und den Standard für alte Profile ab. Beim Wechsel der Werkzeugreiter prüft der Test die Aktualisierung ohne Rücksprung zur Startgrösse. Referenzprüfung und `git diff --check` bestanden.

### T92 – Ergebnis der Abnahme auf QHD

**Stand 28.12.2026** · Auswertung der protokollierten GE- und FS25-Läufe bis `3c3c4b3`. Die Spalten mit noch ausstehenden Prüfungen vom 27.12. beschreiben den damaligen Zwischenstand. Für die Bewertung gelten die späteren Nachtests.

- **Bearbeiten und Speichern.** Die [Nachtests](#nachtest-vom-28122026) und die [ergänzende Bedienprüfung](#ergänzende-bedienprüfung-am-28122026) belegen den Entwurfsschutz, die getrennten Speicherwege, Konfliktbehandlung und Wiederherstellung nach Schreibfehlern. Die Bildanzeige wurde im Spiel geprüft. Bei Preplaced-Objekten für den ersten Spielstart auch den Bildpfad in der Karten-XML abgleichen.
- **Fenster und Skalierung.** Die [Korrekturprüfung](#korrekturprüfung-t92-am-28122026) belegt auf 2560 × 1440 das Einpassen bei 100, 150 und 200 %. Bei 200 % waren beide Detailaktionen erreichbar. Die [anschliessende Fensterprüfung](#detail-view-und-fenstergrösse-am-28122026) belegt bei 100 % den Ansichtswechsel mit Entwurf, Verkleinern und die Speicherung pro Karte. Letzter protokollierter GE-Lauf mit 83 bestandenen, 0 fehlgeschlagenen und 0 übersprungenen Tests.
- **Grenzen.** Die Koordinatenfelder im Reiter Fence waren bei 200 % im früheren Lauf abgeschnitten. Nach der letzten Fensteränderung ist ihre Sichtbarkeit nur bei 100 % belegt. Separat bei 200 % nachprüfen. Den einmaligen Heapfehler bei der Konvertierung weiter beobachten. Drei Nachtests ohne Wiederholung erlauben keine Aussage zur Ursache.
- **Kompatibilität.** Die Ablösung für Zaun und Reisfeld erfolgte mit [T93](#t93--metadaten-an-zaun--und-reisfeldwurzeln).

**Abnahmeumfang.** Die physische 4K-Sichtprüfung wurde am 28.12.2026 als Abnahmekriterium gestrichen. Beide verfügbaren Anzeigen unterstützen maximal 2560 × 1440. Es liegt kein 4K-Testergebnis vor.

## T93 – Metadaten an Zaun- und Reisfeldwurzeln

**Teilprüfung am 28.12.2026.** GE 10.0.14, isolierte Kopie der Testkarte mit eigenem Profil, eigener XML und separaten Backups. Fenster angefordert und initialisiert mit 1166 × 1059. Nach Neustart **84 GE-Tests bestanden, 0 fehlgeschlagen, 0 übersprungen**.

- **Automatisiert.** `testGeometryRootMetadata` prüft beide Schalter je Wurzeltyp mit allen neun Übergängen zwischen nicht gesetzt, false und true. Bei diesen 36 Fällen wurden XML, Cache und Benutzerattribute verglichen. Ein eingeschleuster Namensentwurf, ein veralteter Runtime-Key und eine Hilfsvorschau wurden abgewiesen. Bei unveränderten Werten blieb die Liste der Feldänderungen leer.
- **Zusätzliche Probe im laufenden GE.** Über GE-Lua den Endpunkt eines Basegame-Zauns von X = 108 auf 109 m bewegt und `canBeDeletedOverwrite=false` an der Wurzel per «Save Selected Changes» mitgespeichert. Eine Transaktion und ein Backup. Beim anschliessenden Wechsel zum Reisfeld sperrte die Detailansicht zunächst das Ziel, weil die Baumzeile noch auf den alten Cache zeigte. Nach der Korrektur und einem Neustart dieselbe Ausgangs-XML verwendet. Der Test bestätigte den alten Zeilenverweis und den richtigen aktuellen Eintrag im Formular. «Save All Changes» speicherte am Reisfeld ausschliesslich `boughtWithFarmlandOverwrite=true`.
- **Bedienung.** In der integrierten Ansicht waren am Reisfeld nur die beiden Schalter bearbeitbar. In «Separate window» per Maus `canBeDeletedOverwrite=false` gewählt und mit «Save metadata» gespeichert. Der Vergleich der drei Backups mit den jeweiligen Folgeständen zeigte nur die genannten Änderungen. Nach «Reload XML Data» beide Vorschauen geladen. Am Zaun zeigten beide Schalter false. Eine Änderung auf true und «Reset» stellten false ohne offenen Entwurf wieder her.

**Abschlussprüfung am 28.12.2026**

- Vor der Entfernung in GE für Zaun und Reisfeld je zwei Paare mit altem und neuem Editor sowie eine Kontrolle ohne Overrides angelegt. XML, Cache und Vorschau stimmten für die jeweiligen Paare überein. Der strukturierte XML-Vergleich aller zehn Objekte zeigte nur Änderungen an den beiden Schaltern. Beim Neuladen blieb der Entwurf nach «Cancel» erhalten. «Reset» stellte «Not set» wieder her. SHA-256 der XML unverändert.
- FS25 1.26.0.0 fasste identische Zaunmodelle zusammen. Für die Spielprobe deshalb fünf verschiedene Basegame-Zaunmodelle verwendet. In einer neuen Karriere und nach dem Laden des Spielstands waren alle zehn Wertepaare, Eigentümer und Verkaufsaktionen identisch zum Karrierestart. Für die acht Objekte mit `canBeDeletedOverwrite=false` meldete das Spiel `SELL_AND_SPECTATOR_FARM`, für beide Kontrollen `SELL_AND_DELETE`. Bei beiden Editoren ergab `boughtWithFarmlandOverwrite=true` am Reisfeld Farm 15, false Farm 1. Alle Zäune blieben bei Farm 0. Geprüft wurden Spielzustand und angebotene Aktion, kein tatsächlicher Landkauf oder Verkauf.
- Alle 108 Kombinationen aus Wurzeltyp, Schalter, neun Übergängen und drei Speicherwegen geprüft. Unveränderte XML erzeugte keine weiteren Backups. Externe Änderungen blieben bei beiden Wurzeltypen samt Entwurf erhalten. Beide Ansichten nutzen dieselbe Feldfreigabe und Aktualisierung. Die drei Speicherwege teilen `prepare`, `metadataFields` und `finish`. Der alte Einzelpfad entfällt.
- Nach Entfernung des Editors erkannte die Referenzprüfung zwei weiterhin genutzte Funktionen zunächst nicht. Beide wiederhergestellt und die Modulaliase `Metadata` und `metadata` in der Prüfung ergänzt. Ergebnis von `Test-ModPlaceableToolkitReferences.ps1` mit 365 öffentlichen Funktionen, sieben dynamischen Rückrufen und zehn Testexporten fehlerfrei. Nach GE-Neustart **84 bestanden, 0 fehlgeschlagen, 0 übersprungen**, einschliesslich regulärer und echter Preplaced-Ziele im Detailpfad. Unter «Advanced» sind «Detail view» und «Tools» sichtbar, die alte Bediengruppe ist entfernt.

## T94 – Zaunkoordinaten und Konvertierung

**Abnahme am 28.12.2026** mit GE 10.0.14, isolierter Testkarte, eigenen Einstellungen, Vorschauen und Backups auf 2560 × 1440.

1. Vor der Korrektur den GE bei 100 % gestartet und Windows auf 200 % umgestellt. Das Fenster mit 1166 × 1059 GE-Einheiten reichte bei Auswahl eines Gates unter die Arbeitsfläche. Beim Kaltstart mit 200 % waren zusätzlich die Texte in den festen Zeilen abgeschnitten.
2. Die Fensterberechnung misst die Höhe einer nativen Textzeile und begrenzt die Liste auf die verfügbare Höhe. Unter 930 skalierten Layouteinheiten wechselt der Reiter «Fence» zwischen «Editing» und «Coordinates». Beide Ansichten verwenden dieselben Felder und dieselben Koordinaten aus dem Zaunmodell.
3. Bei 200 % mit «Coordinates» beide Enden des 4-m-Gates geprüft. Start `110 60 -400`, Ende `114 60 -400`. Im letzten Z-Feld liess sich `-400` per Maus und Strg+A markieren. Bei Wahl des Endpunkts `124 60 -400` wurden die Felder für das zweite Gate-Ende leer. Nach vollständigem Neustart mit übergrossem gespeichertem Fenster erneut beide Enden, Z-Auswahl und Rückkehr zu «Editing» geprüft. Angefordert 2064 × 1710, initialisiert 2064 × 1301. **84 GE-Tests bestanden, 0 fehlgeschlagen, 0 übersprungen.** Referenzprüfung bestanden.
4. Nach der Suite zwei Leuchten und zwei Brunnen per GE-Lua aus der Vorschau ausgewählt und konvertiert. Im selben Ablauf je Objekt `canBeDeletedOverwrite=false` über die Detailansicht gespeichert, am Knoten und in der XML mit `isPreplaced=true` geprüft. Der frühere Heapfehler `0xc0000374` trat nicht erneut auf. Die Ursache bleibt ungeklärt. Der Test umfasst keine Speicherung der Test-I3D.
5. Windows auf 100 % zurückgestellt und 2560 × 1440 kontrolliert. Nach Neustart mit 1166 × 1059 angefordert und initialisiert. Alle acht Zaunaktionen und beide Koordinatengruppen waren gleichzeitig sichtbar. Dieselben vier Konvertierungen und Attributprüfungen am Knoten bestanden. Bei 100 % nur die gezielte Gegenprobe durchgeführt.

## T95 – Mehrsprachigkeit

**Teilprüfung vom 28.12.2026** in GE 10.0.14 mit isolierter Testkarte, QHD, 100 % und einem Toolkit-Fenster von 1166 × 1059 Pixeln.

- [x] Eigene GIANTS-Kataloge ohne globales `g_i18n` laden. `StartParams` wird vor `I18N` benötigt. Bei leeren und fehlenden Texten liefert `hasText` den Wert `false`. Umlaute, XML-Entitäten, umgestellte benannte Platzhalter und Prozentzeichen in Werten geprüft.
- [x] Englischen Ersatz für unbekannte Sprache, fehlende deutsche Datei und einzelnen fehlenden deutschen Text prüfen. Bei zweimaligem Abruf eines auch auf Englisch fehlenden Schlüssels erschien der Schlüssel und genau eine Warnung.
- [x] Entpacktes Prefab mit beiden Sprachdateien ausserhalb des Entwicklungsverzeichnisses starten. Deutsch kam aus GE, Englisch wurde für den Test über den Sprachcode vorgegeben. In beiden Läufen bestanden je 84 GE-Tests ohne Fehler oder Auslassungen. Hauptfenster und Zaunreiter in beiden Sprachen gesichtet.
- [x] Im deutschen Hauptfenster einen Entwurf beim Neuladen mit «Abbrechen» erhalten und über «Metadaten speichern» als `false` in der Test-XML prüfen. Nach den Testläufen die abgeschnittene Beschriftung auf «Alles speichern» kürzen. Der erste Wiederaufruf im selben Lua-Zustand verwendete noch den alten Text. Nach explizitem Neuladen der Kataloge und erneutem Öffnen waren alle drei Schaltflächen lesbar. «Alles speichern» schrieb `true` und lud alle fünf Vorschauen fehlerfrei.
- [x] Referenzprüfung mit 133 Schlüsseln pro Sprache sowie Gegenproben für fehlende, ungenutzte, doppelte und leere Einträge, falsche Platzhaltertypen und ungültige Platzhaltersyntax durchführen.
**Erweiterte Sprachprüfung vom 28.12.2026** in GE 10.0.14 mit isolierter Kartenkopie und Testkontext ohne Hauptfenster.

- [x] 788 Schlüssel je Sprache im Editor aufgerufen und benannte Platzhalter mit Testwerten formatiert. Keine fehlende Übersetzung oder verbliebene Platzhalter. Der englische Text zum Schlüssel `unknown` lautet ebenfalls `unknown`. Der reine Vergleich von Text und Schlüssel ergab hier einen Fehlalarm.
- [x] Nach Anpassung zweier sprachabhängiger Testerwartungen bestanden bei deutscher Initialisierung 84 Tests. Bei englischem Sprachcode vor dem Laden der Module bestanden ebenfalls 84 Tests. Jeweils keine Fehler und keine Auslassungen. Die englische Prüfung verwendete einen vorgegebenen Sprachcode im deutschen GE.
- [x] Gegenprobe mit Sprachwechsel nach der Initialisierung ergab drei fehlerhafte Tests. Die Beschriftung des Mod-Ordners und die Meldung zu ungültigen Zaunkoordinaten waren noch deutsch. Für den unterstützten Ablauf die Sprache vor dem Start wählen und das Toolkit neu laden.
**Architektur- und Redundanzprüfung vom 28.12.2026** in GE 10.0.14 mit separater Modulinitialisierung je Sprachcode auf einer isolierten Kartenkopie.

- [x] Gemeinsame Herkunftsbezeichnungen, Warnungsausgabe und Statusaktualisierung geprüft. Beim Erstellen der Katalogeinträge bleiben die technischen Quellen und die bisherige Namensauflösung erhalten. Die Sprachkataloge enthalten nach Zusammenführung der XML-Fehlertexte je 782 Schlüssel.
- [x] Je 782 Meldungen mit Beispielparametern formatiert. In Deutsch und Englisch bestanden je 85 Tests ohne Fehler oder Auslassungen. Der Testaufruf gab den Sprachcode vor dem Laden der Module vor. Nach jedem Lauf öffnete und schloss sich das Hauptfenster mit angeforderten und initialisierten 1166 × 1059 Pixeln.
- [x] Verschachtelte Meldungen einschliesslich Sonderzeichen, Weitergabe durch `pcall`, fehlende XML-Einträge und externe Änderungen an der Auswahl geprüft. Die XML-Konfliktmeldung war im ersten Lauf bereits vor der Rückgabe formatiert. Nach der Korrektur blieb der Fehlercode bis zur Anzeige erhalten.
- [x] PowerShell-Referenzprüfung mit vier absichtlichen Fehlern gegengeprüft. Ein falscher Parametername, ein fehlender Wert, ein doppelter Parameter und ein dynamischer Schlüssel wurden jeweils abgewiesen.

**Abschlussprüfung vom 28.12.2026** mit GE 10.0.14 auf einer isolierten Testkarte bei 2560 × 1440. Für Englisch lieferte die Sprachabfrage vor dem Laden des Toolkits `en`. Der Editor selbst blieb deutsch.

- [x] Bei 100, 150 und 200 % je Sprache die integrierten und separaten Details, den Entwurf für `boughtWithFarmlandOverwrite`, Status und einen langen Zaunfehler geprüft. Bei 100 % zeigt der Zaunreiter beide Bereiche gleichzeitig. Bei 150 und 200 % auf die kompakte Koordinatenansicht gewechselt und am Tor `110 60 -400` und `114 60 -400` kontrolliert.
- [x] Bei 150 % waren Beschriftungen im Schliessdialog abgeschnitten. Nach Übernahme der Textskalierung aus dem Hauptfenster waren Speichern, Verwerfen und Abbrechen in beiden Sprachen bei 150 und 200 % vollständig sichtbar. Windows anschliessend auf 100 % zurückgestellt.
- [x] Bei 200 % vier Öffnungen mit jeweils genau einer Registrierung und Abmeldung der Scenegraph-Auswahl protokolliert. Die Auswahl von Brunnen und Tor, der Entwurfswert `true` sowie die gespeicherten Optionen `fence`, `integrated` und `separate` blieben sprachunabhängig. Die SHA-256-Prüfsumme der Karten-XML blieb nach dem Verwerfen unverändert.
- [x] Für `fence02.xml` ergab der Vergleich mit `6d2b035` in beiden Ständen «Brauner Metallzaun» bzw. «Brown Metal Fence». Ein simulierter Modkontext in `g_i18n` hatte in beiden Ständen Vorrang vor dem allgemeinen Text.
- [x] Nach der Dialogkorrektur bei 100 % mit nativem Deutsch und vorgegebenem Englisch je 85 GE-Tests bestanden, 0 fehlgeschlagen, 0 übersprungen. Den englischen Schliessdialog nochmals gesichtet. PowerShell-Referenzprüfung für beide Kataloge mit je 782 Schlüsseln bestanden.

**Testumgebung.** Bei einem zusätzlichen Durchlauf mit vorhandenen Vorschauen übersprang die Testsuite 30 Fälle. Anschliessend meldete das Toolkit vier geänderte Zaunpunkte. Ohne Speichern geschlossen. Beim wiederholten Öffnen ohne dazwischenliegenden Testlauf trat die Meldung nicht erneut auf. Für die vollständige Regression die Testreihe vor dem Öffnen der Vorschauen starten.

## Konvertierung von Basegame-Objekten

**Nachtest vom 27.12.2026 zum separaten T92-Befund.** Bei der Konvertierung übernahm das Toolkit `data/…` direkt aus der Karten-XML in das I3D-Attribut `xmlFilename`. FS25 suchte die Leuchte im ZIP der Karte. Die Konvertierung verwendet jetzt für diese Basegame-Quellen `$data/…`. Die Änderung gilt für neue Konvertierungen. Vorhandene I3D-Knoten werden nicht migriert.

1. Frische Kopie der Testkarte mit separaten Einstellungen und Backups in GE 10.0.14 geöffnet. Die Test-XML enthielt die ersten drei Originaleinträge. 81 GE-Tests bestanden, 0 fehlgeschlagen, 0 übersprungen. Der erweiterte Pfadtest deckt fehlendes und vorhandenes Präfix, Schrägstriche, Grossschreibung, unveränderten Quelleintrag und Kartenpfade ab.
2. Per GE-Lua `convertSelectedPlaceable` für `lightResidential02.xml` und `gardenWell01.xml` aufgerufen. Beide Knoten hatten den erwarteten Pfad, `Placeable.onCreate` und die passende ID. Die Summe der absoluten Positionsdifferenzen lag jeweils unter 1 mm. Beide XML-Einträge behielten ihre ID-Hashanteile und enthielten `isPreplaced="true"` ohne Dateiname oder Transforms. Die Wasserpumpe blieb als Kontrolle unverändert. Zwei Backups vorhanden.
3. Vorschau entfernt, I3D im GE gespeichert und beide `$data/placeables/…`-Werte direkt in der Datei geprüft. Testkarte mit einem reinen Diagnose-Skript gepackt. SHA-256 von I3D und Karten-XML im ZIP stimmte mit den Testdateien überein.
4. In FS25 1.26.0.0 mit isoliertem Profil und `FS25_<TestMap>.zip` eine neue Karriere gestartet. Das Spiel meldete für beide IDs `isPreplaced=true` und die jeweilige Grundspiel-XML, für die Pumpe `false`. Nach dem Speichern enthielt `savegame1/placeables.xml` beide Preplaced-IDs und die reguläre Pumpe. Keine Fehler im Spiel-Log. Die Multiplayer-Hinweise betrafen die entpackten Abhängigkeiten.

**Ergebnis:** Der Konvertierungsfehler ist behoben. Die Prüfsummen der ursprünglichen Karte (I3D, Placeables und Modbeschreibung) und der regulären Toolkit-Einstellungen blieben gleich. Die separate [Sichtkontrolle aus FS-01](#ergänzende-bedienprüfung-am-28122026) bestand am 28.12.2026.

## Baumaktualisierung mit 10 000 Objekten

GE 10.0.14, je Etappe eigene Testkartenkopien für Performance und LongFence. Einzelmessungen der Aktualisierung in Lua bei geladenen Vorschauen, ohne anschliessendes Zeichnen des Fensters. Die frühere Einschränkung für gemeinsame Scenegraph-Eltern in den folgenden historischen Abnahmen entfällt ab Etappe 1.

| Etappe | Gruppiert, unverändert | Flach, unverändert | Gruppiert → flach | Flach → gruppiert |
| --- | ---: | ---: | ---: | ---: |
| 1. XML-Reihenfolge ohne zusätzliche Elternknoten | 6,614 s | 12,923 s | 7,178 s | 13,127 s |
| 2. Bestehende Zeilen weiterverwenden | 69 ms | 81 ms | 8,745 s | 10,717 s |
| 3. Geschlossene Gruppen bei Bedarf laden | 27 ms | 74 ms | 6,688 s | 4,429 s |

- In Etappe 3 waren zuerst zwei Gruppen mit 200 Zeilen geladen, nach dem Zurückschalten nur die Gruppe der Auswahl. Das erstmalige Öffnen der übrigen 99 Gruppen nacheinander dauerte zusammen 32,14 s. Alle 10 000 Beschriftungen stimmten. Mit allen Gruppen offen dauerte die erneute Aktualisierung 80 ms. Die oberste sichtbare Zeile blieb dabei 9763.
- Nach jeder Etappe blieb Objekt 9976 beim Umschalten ausgewählt. In LongFence blieben Zaunpunkt 510, der Ausschnitt 472 bis 510 und unterschiedliche Zustände zweier gleichnamiger Gruppen erhalten.
- In Etappe 3 zusätzlich das Nachladen per Mausklick und per Scenegraph-Auswahl sowie die getrennte XML-Zuordnung von Preplaced-Geschwistern prüfen.

## T96 – Lesende Gruppendarstellung

**Bestanden am 28.12.2026** mit GE 10.0.14 und FS25 1.26.0.0. Nur isolierte Kartenkopien, Toolkit-Einstellungen und Spielstände verwenden. Das [Markenformat](PlaceableGrouping.de.md#format) gilt für die Karten-XML.

### Echte Scenegraph-Geschwister und extern geänderte XML

- [x] In der Testkopie die Karten-XML auf die 49 echten Preplaced-Einträge beschränken und mit einem abgeschlossenen Abschnitt umgeben. XML-Gruppen einschalten. GE fand alle 49 Objekte sowie neun Stallzäune ohne Ladefehler. Fenstergrösse angefordert und initialisiert mit 1166 × 1059 bei 100 %.
- [x] Das zweite von drei Geschwistern im Scenegraph auswählen. Nacheinander die folgenden XML-Varianten ausserhalb des Toolkits bereitstellen und jeweils über `reloadFromUI` neu laden. Für alle 49 Baumzeilen die Zuordnung zum tatsächlichen Scenegraph-Elternknoten prüfen. Die ausgewählte ID und `placeable:10` blieben bei jedem Wechsel erhalten.

| Änderung | Beobachtung |
|---|---|
| Abschnitt von «Hof» in «Nord» umbenennen | Neuer Name, bisheriger Gruppenknoten entfernt |
| Weitere Marke vor dem zweiten Geschwister einfügen | `groupConflict`, bisherige Elternstruktur ohne XML-Gruppen |
| Trennmarke und Abschluss entfernen | `invalidGroups`, keine Teilgruppierung |
| Alle Gruppenmarken entfernen | Bisherige Ansicht ohne Gruppenwarnung |
| Ursprüngliche Testdatei wiederherstellen | «Hof» wieder aktiv, Prüfsumme der Testdatei unverändert |

### Spielstand mit und ohne Gruppenmarken

- [x] Zwei neue Karrieren auf der Lernkarte mit identischen Einstellungen speichern. Im ersten Lauf «Hof Süd» mit Zaun und Brunnen A, «West» mit Brunnen B, erneut «Hof Süd» mit Brunnen C und nach der Abschlussmarke Brunnen D verwenden. Im zweiten Lauf ausschliesslich die vier Gruppenkommentare entfernen.
- [x] Die Karten-XML blieb in beiden Läufen jeweils bytegleich zum Start. Beide Spielstände enthielten die fünf IDs in gleicher Reihenfolge, übereinstimmende Objektpfade, Positionen und Rotationen sowie alle drei Zaunsegmente einschliesslich Tor. Die Spielstanddateien `placeables.xml` waren bytegleich (SHA-256 `20B0C4CF129E3FE3B0866ECF88B3A997D70C0182DB49AE2CA28A81193C80DE0E`). Die Kommentare blieben in der gruppierten Karten-XML. FS25 speicherte den Zaun in beiden Spielständen mit `farmId="0"` statt der vorgegebenen `1`.
- [x] Beide Speichervorgänge im Spiel-Log bestätigt. Keine Fehler. Die Warnungen betrafen die entpackte Karte im Mehrspielerbetrieb und die Vegetationsdarstellung. Keine Korrektur am Gruppenleser oder Baum erforderlich.

## T97 – Interner XML-Schreibweg für Gruppen

**Teilabnahme am 28.12.2026 in GE 10.0.14 bestanden.** Die [Integrationsabnahme](#t97--integrationsabnahme) folgt unten.

- [x] Nach einem GE-Neustart die [Kartenprobe](PlaceableGroupEditing.de.md#prüfung-mit-kartenkopien) auf isolierten Eingaben durchführen. Zwischenstände ausserhalb von GE byteweise vergleichen. Die Prüfsummen aller sechs Originaldateien stimmten nach dem Test mit den Ausgangskopien überein.
- [x] Am selben Pfad den Inhalt ersetzen. GE lieferte bei gleichbleibendem zweiten Argument eine veraltete Prüfsumme. Mit einem frischen gemeinsamen Schlüssel je Vergleich wurden auch reine Einrückungsänderungen erkannt.
- [x] Bei einer unter Windows schreibgeschützten Kopie der EU-Karten-XML meldete die Verifikation den fehlgeschlagenen Schreibversuch. Original und Backup blieben bytegleich. Der korrigierte Vergleich hinterliess keine zusätzlichen schreibgeschützten Prüfdateien.
- [x] Die GE-Regression deckt unter anderem gleiche Gruppennamen, verschobene Grenzen, fehlende und doppelte IDs, ungültige Marken, Verlust von Leerraum, Fehler beim Backup und beim Kopieren sowie Änderungen nach dem Backup ab. Ein provozierter Verifikationsfehler stellte den geprüften Ausgangsstand wieder her. Ein fremder Stand blieb erhalten. Ein simulierter Fehler beim Wiederherstellen wurde gemeldet.
- [x] Deutsch und Englisch jeweils 87 bestanden, 0 fehlgeschlagen, 0 übersprungen. Referenzprüfung und Übersetzungsvergleich mit 792 Schlüsseln bestanden.

### T97 – Gruppeneditor mit Änderungsvorschau

Teilabnahme am 28.12.2026 in GE 10.0.14 mit isolierter Kartenkopie, einem Zaun und vier Brunnen.

- [x] Deutsch, zweite von zwei gleichnamigen Gruppen im Baum gewählt. «Umbenennen» war auf Abschnitt [003] voreingestellt. Nur dessen Mitglied war markiert. Nach dem Speichern waren die andere Marke und die Auswahl im Baum erhalten.
- [x] Englisch, Datei ohne Marken. Mit gewähltem Objekt [002] bot der Dialog «Create» an. Für [002] bis [004] markierte die Vorschau drei von fünf Einträgen. «Cancel» liess SHA-256 und Backupanzahl unverändert. Ein offener Metadatenentwurf sperrte den Einstieg.
- [x] Alle fünf Aktionen einschliesslich gleichnamiger und direkt benachbarter Gruppen mit fehlenden und doppelten IDs gegen die XML-Transaktion geprüft. Vorschau ohne Quelländerung, gespeicherte Zuordnung wie angezeigt und Ausgangsdatei nach Auflösung wiederhergestellt.
- [x] Erster Lauf mit bestehenden Vorschauobjekten unvollständig, je 30 übersprungen und ein englischer Fehler beim Zaun-Metadatentest. Nach Neustart ohne bestehende Vorschau je Sprache 87 bestanden, 0 fehlgeschlagen, 0 übersprungen. Referenzprüfung mit 816 Übersetzungsschlüsseln bestanden.

### T97 – Integrationsabnahme

Am 28.12.2026 mit GE 10.0.14 und FS25 1.26.0.0 auf isolierten Kopien durchgeführt.

- [x] Die GE-Tests für Import, Preplaced-Reparatur, ID-Ergänzung, Metadaten, Konvertierung, Löschen, Tor- und Segmentbearbeitung, Sammelspeicherung und Zaun-Merge verwenden markierte XML-Dateien. Neue Objekte aus der Preplaced-Reparatur und dem Zaunkatalog blieben hinter der Abschlussmarke. Erstes, letztes und einziges Mitglied gelöscht. Der leere Abschnitt blieb erhalten.
- [x] Externe Umbenennung nach dem Backup sperrte das Schreiben. Eine absichtlich veränderte Marke im Schreibschritt löste die Rücksicherung aus. Zwei Preplaced-Knoten unter demselben Scenegraph-Elternknoten konnten nur gemeinsam in eine neue Gruppe aufgenommen werden.
- [x] Zwei gleichnamige Zaunabschnitte. Ablehnen vor dem Backup geprüft. Der echte GE-Dialog zeigte Quelle [0] und Ziel [1]. Nach Zustimmung behielt der grössere Zaun den zweiten Abschnitt und die unbekannten Segmentdaten. Der erste Abschnitt blieb leer.
- [x] Im geladenen GE einen Brunnen und einen Zaunpunkt einzeln bewegt. Beide Änderungen sperrten den Einstieg. Mit Filter «Zäune» zeigte der Baum nur ein Objekt, die Vorschau alle fünf. Beim Umbenennen waren Zaun und ausgefilterter Brunnen markiert. Eine externe Änderung sperrte das Speichern und der Entwurf blieb sichtbar. Nach bytegleicher Wiederherstellung und erneuter Prüfung blieben Filter, Auswahl und zugeklappte Gruppe erhalten.
- [x] Die Lernkarte über alle fünf Gruppenaktionen im GE vorbereitet, einschliesslich zweier gleichnamiger Abschnitte. Im isolierten FS25-Profil drei neue Karrieren gespeichert. Beim ersten Gegenlauf entfernte das Hilfsskript zusätzlich die UTF-8-Kennung. Gegenlauf mit Kennung wiederholt und byteweise geprüft, dass nur die vier Kommentarzeilen fehlen. Die jeweilige Karten-XML blieb unverändert. Alle drei Spielstanddateien `placeables.xml` ergaben SHA-256 `20B0C4CF129E3FE3B0866ECF88B3A997D70C0182DB49AE2CA28A81193C80DE0E`. Fünf IDs, drei Zaunsegmente einschliesslich Tor, keine Fehler im Spiel-Log. Hinweis zur entpackten Karte im Mehrspielerbetrieb.
- [x] Abschliessender GE-Neustart. Deutsch und Englisch jeweils 88 bestanden, 0 fehlgeschlagen, 0 übersprungen. Referenzprüfung mit 819 Übersetzungsschlüsseln bestanden.

## T98 – Reihenfolge und Gruppenwechsel

- [x] 28.12.2026, GE 10.0.14. [Isolierte Machbarkeitsprüfung](PlaceableReordering.de.md#machbarkeitsprüfung) mit vier Kartenkopien und der Lernkarte bestanden.
- [x] Ohne Gruppen und mit Quellenfilter die erste, mittlere und letzte Zeile bewegen. Grenzen, Anfang, Ende und sichtbare Auswahl in Deutsch und Englisch prüfen. Mehrere Schritte zurücksetzen, abbrechen oder umkehren. Bei unveränderter Folge keine Datei und kein Backup schreiben.
- [x] Das Beispiel aus dem Entwurf nachstellen. Leere und gleichnamige Gruppen sowie mehrere freie Abschnitte ansteuern. Nach Übernehmen und erneutem Öffnen Reihenfolge, Gruppenzugehörigkeit, Filter, Auswahl und Aufklappzustand prüfen.
- [x] 28.12.2026, GE 10.0.14. [Schreibweg](PlaceableReordering.de.md#prüfung-des-schreibwegs) auf vier Kartenkopien mit zwölf Übernahmen und unabhängiger Byteprüfung. Auf geladener Lernkarte gemischte Verschiebung, korrekte Auswahl mit eindeutiger, fehlender und doppelter ID. Die fehlerhafte Zuordnung doppelter IDs wurde korrigiert.
- [x] GE-Neustart, 90 bestanden, 0 fehlgeschlagen, 0 übersprungen. Unter anderem identische Blöcke, gesperrte Aufteilung gemeinsamer Eltern, ungültige Schritte, Rücksetzen, offene Änderungen, Fremdänderung nach Backup, Rücksicherung und simuliertes Scheitern des Neuaufbaus geprüft.
- [x] Über den fertigen Dialog bei nicht auflösbarer Zuordnung sicher sperren. Nach dem Neuaufbau eine Folgeänderung am verschobenen Objekt durchführen und das tatsächliche XML-Ziel prüfen. Gemeinsame Scenegraph-Eltern dürfen nicht aufgeteilt werden.
- [x] Unbekannte XML-Daten, Kommentare, Zaun mit Tor und Preplaced-Objekte vergleichen. Nicht reproduzierbare XML, ungültige Marken, offene Änderungen, Fremdänderung während Backup, Schreibfehler und fehlgeschlagenen Neuaufbau prüfen. T97 und normale Schreibwege erneut testen.
- [x] In isoliertem FS25-Profil vor und nach dem Verschieben je eine neue Karriere starten, speichern und neu laden. Objektbestand, Zuordnungen, Positionen, Torfunktion und Zaunsegmente je Objekt sowie Logs vergleichen. Unterschiede durch Ladereihenfolge untersuchen.
- [x] 28.12.2026, GE 10.0.14. [Kommentarversuche](PlaceableReordering.de.md#kommentarversuche-im-ge) und Cache-Wechsel bestanden. 14 geprüfte Kommentarverschiebungen, vier bytegleiche Rückläufe, 89 GE-Tests bestanden.
- [x] Kommentaransicht mit und ohne Gruppen, mit Quellenfilter, gemeinsamen Scenegraph-Eltern und reinen Kommentarabschnitten prüfen. Erste und letzte Zeile, gleiche und mehrzeilige Texte, verschachtelte Kommentare und Marken unterscheiden. Keine Objektaktion bei Kommentarauswahl.
- [x] GE 10.0.14, isolierte Lernkarte. Bei Filter «Zäune» blieben ein Zaun und sieben freie Kommentare sichtbar. Kommentarauswahl öffnete «Reihenfolge». Nach oben, Zurücksetzen und Wechsel zur Gruppenbearbeitung geprüft. Zaun und Kommentar gemeinsam in den zweiten gleichnamigen Abschnitt verschoben. Nach dem Speichern blieb der Kommentar markiert.
- [x] Nach Neustart beide Kartenoptionen wiederhergestellt. Im englischen Dialog vom mehrzeiligen Kommentar zum Zaun gewechselt und den Zaun an den Abschnittsanfang gesetzt. Auswahl und Vorschau zeigten Index 2. Beide Übernahmen und die beiden Sicherungen unabhängig über XML-Positionen und Bytevergleich geprüft.
- [x] Zwei freie Kommentare ohne Placeables und ohne Gruppen im englischen Dialog umsortiert. XML-Folge und Auswahl nach dem Speichern geprüft. Nach Korrektur der fehlenden UI-Verknüpfung im Testaufbau bestanden im deutschen und englischen Toolkit jeweils 90 GE-Tests ohne Fehler oder übersprungene Fälle. Die Referenzprüfung erfasste 837 Übersetzungsschlüssel.
- [x] Das [Kommentar-Beispiel](PlaceableReordering.de.md#kommentar-knoten) ausführen. Mehrere Kommentare zwischen zwei Marken ohne dazwischenliegendes Placeable verschieben. Nach Neuladen exakte Folge, unveränderte Kommentarblöcke, Auswahl und Placeable-Indizes prüfen. Anschliessend gemischte Verschiebungen testen.

### Ergebnisse der Schlussabnahme am 28.12.2026

- GE 10.0.14 auf Deutsch und Englisch mit zwölf Zeilen ohne Gruppen und Filter «Zäune». Die Markierung blieb nach der Korrektur sichtbar. Umkehren sperrte Speichern. Abbruch liess Datei und Backupbestand unverändert. Die T97-Vorschau übernahm die gewählte Bereichsgrenze.
- Im zweiten Abschnitt «Hof Süd» stand der Zaun nach dem Neuladen vor dem dritten Brunnen. Filter und eingeklappter erster Abschnitt blieben erhalten. Im Kommentarbeispiel stand «Hinweis» in West vor C. Der reine Kommentarabschnitt enthielt «Ohne Objekt», «gleich», «fremd». Beide Beispiele, Kommentarabschnitt und gemischte Folge unabhängig bytegenau geprüft. Im englischen Dialog den letzten Kommentar an den Anfang gesetzt. Auswahl, XML und Backup stimmten.
- Eine abweichende Cache-ID sperrte den Dialog. Ungültige Marken und nicht reproduzierbare XML blieben schreibgeschützt. Nach der gemischten Verschiebung den ersten Brunnen am neuen Index 0 von X = 15 auf 17 versetzt. Nur dieser Eintrag änderte seine Lage.
- Nach Neustart je Sprache 90 GE-Tests bestanden, keine Fehler oder übersprungenen Tests. Ergänzt wurden ein fehlender Elternbezug und ein Kommentar zwischen Preplaced-Geschwistern. Referenzprüfung mit 837 Schlüsseln bestanden.
- FS25 1.26.0.0 im isolierten Profil mit zwei neuen Karrieren. Jeweils gespeichert, neu geladen und erneut gespeichert. [Objektvergleich und Torprüfung](PlaceableReordering.de.md#abschlussprüfung) bestanden.

## T99 – Benutzerkommentare bearbeiten

- [x] [Entwurf](PlaceableCommentEditing.de.md) auf isolierter Karte in Deutsch und Englisch prüfen. Vor und nach einer Zeile sowie in leeren Abschnitten einfügen. Den zweiten von zwei identischen Kommentaren bearbeiten, verschieben, löschen und wiederherstellen.
- [x] Mehrzeilige Eingaben, Umlaute, Leerraum und Sonderzeichen erneut einlesen. Leere Eingaben, reservierte Marken, doppelte Bindestriche, abschliessenden Bindestrich und ungültige XML-Zeichen ohne Schreibzugriff zurückweisen.
- [x] Löschen ablehnen, abbrechen, zurücksetzen und Änderungen umkehren. Kein Backup bei unverändertem Ergebnis. Bei kombiniertem Entwurf genau ein Backup prüfen. Fremdänderung und Schreibfehler simulieren.
- [x] Nach GE-Neustart den vollständigen Text und alle unberührten XML-Bereiche vergleichen. Im isolierten FS25-Profil Karte laden, speichern und erneut laden. Objektbestand, Karten-XML und Log prüfen.

### Ergebnisse vom 28.12.2026

- GE 10.0.14 nach Neustart auf Deutsch und Englisch je 90 Tests bestanden, keine Fehler oder übersprungenen Tests. Referenzprüfung mit 854 Übersetzungsschlüsseln bestanden.
- Deutscher Dialog auf der isolierten Lernkarte. Den zweiten von zwei gleichen Kommentaren geöffnet. Ein vorangestelltes Leerzeichen gab das reservierte Präfix `g:` nicht frei. Mehrzeiligen Text mit Umlaut, Leerzeichen, `&` und `<` eingetragen, Löschung abgelehnt, Zeile verschoben und gespeichert. Die Datei entsprach dem erwarteten Ergebnis einschliesslich des Zeilenumbruchs. Das Backup entsprach dem Original.
- Nach GE-Neustart vollständigen Text erneut geprüft. Im englischen Dialog einen Kommentar am Ende eines leeren Abschnitts hinzugefügt. Baum und Auswahl stimmten. Datei und zweite Sicherung unabhängig byteweise geprüft. In einer leeren Liste den ersten Kommentar angelegt, zurückgesetzt und abgebrochen. Datei und Backupanzahl blieben gleich.
- Im GE-Test `testPlaceableOrder` Einfügen vor und nach einer Zeile, Verschieben, Löschvormerkung, Wiederherstellung und Speichern bis hin zur leeren Liste geprüft. Gemischte Entwürfe durchliefen die Prüfung auf Fremdänderung, simulierten Schreibfehler, Rücksicherung und erneutes Speichern mit genau einer Sicherung für die erfolgreiche Übernahme.
- FS25 1.26.0.0 mit isoliertem Profil. Neue Karriere gespeichert, neu geladen und wieder gespeichert. Die Spielstanddatei `placeables.xml` war beide Male bytegleich (SHA-256 `F4C3C2B3EC29063287410206CC24EDE1D58E57ED4345206F244595EDE1DCDF39`). Beide Brunnen behielten IDs, Positionen, Rotationen und Hofzuordnung. Die Karten-XML mit Kommentaren blieb bytegleich. Das Spielprotokoll enthielt nur die Multiplayer-Hinweise zur entpackten Testkarte und keine Fehler.
