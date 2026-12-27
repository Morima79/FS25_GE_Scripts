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

**Stand am 27. Dezember 2026** – GE 10.0.14, isolierte Kartenkopien und eigene Test-XML. Die Prüfungen liefen per Lua im Editor, teilweise mit sichtbarem Toolkit und über mehrere Frames.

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

### Offene Prüfungen

- [ ] Verbleibende manuelle Varianten von [R01–R12](FenceAttributeAnalysis.de.md#gezielte-regressionstests), [T85](Archive/ManualTestChecklist_T77-T87.md#t85--lücke-zwischen-getrennten-doppel-gates-füllen) und [T88](#t88--vollständige-gate-auswahl-nach-segment-neunummerierung-und-zaun-merge) mit Gizmo, Attributfenster und Auswahl über den Baum prüfen. Die skriptgesteuerten Bewegungen decken diese Eingabewege nur teilweise ab.
