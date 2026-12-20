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
