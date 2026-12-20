# Manuelle Testcheckliste – ModPlaceableToolkit

Hier stehen neue oder erneut auszuführende GE-Prüfungen. Abgeschlossene Fälle stehen in den Archiven [T01–T76](Archive/ManualTestChecklist_T01-T76.md) und [T77–T87](Archive/ManualTestChecklist_T77-T87.md). Neue Prüfnummern werden fortlaufend vergeben.

## T88 – Vollständige Gate-Auswahl nach Segment-Neunummerierung und Zaun-Merge

Status **offen für den aktuellen Code**

Beide Fälle bestanden am 19. Dezember 2026 für den damaligen Stand. Dieser Regressionstest prüft sie nach der Zentralisierung des Vorschau-Neuaufbaus und der Laufzeitschlüssel erneut. Die Ausgangsdaten und Ergebnisse stehen in der [T86-Abnahme](Archive/ManualTestChecklist_T77-T87.md#t86--gate-auswahl-nach-save-selected-changes-erhalten).

### Vorbereitung

- [ ] GE mit dem aktuellen Toolkit vollständig neu starten.
- [ ] Eine separate Test-XML mit Zauneinträgen desselben Designs und einen eigenen Backup-Ordner verwenden. Die Prüfsumme der ursprünglichen Map-XML festhalten.

### Segment-Neunummerierung

- [ ] In einem Zaun mit vier Segmenten zwei Gates so zusammenschieben, dass das normale Zwischensegment beim Speichern entfällt. Das vollständige Gate am bisherigen dritten Segment auswählen und `Save Selected Changes` ausführen.
- [ ] Im XML drei verbleibende Segmente und die Entfernung des vorgesehenen Zwischensegments bestätigen.
- [ ] Prüfen, dass Scenegraph und Toolkit-Baum das vollständige Gate am neuen Segmentindex als `gate_002` auswählen. Unbeteiligte Zauneinträge bleiben unverändert.

### Zaun-Merge

- [ ] Das vollständige Gate eines Einsegment-Zauns an das passende Ende eines normalen Zauns desselben Designs mit zwei Segmenten einrasten lassen und `Save Selected Changes` ausführen.
- [ ] Im XML drei Segmente am Ziel, dessen unveränderte `uniqueId` und die Entfernung des Quell-Eintrags bestätigen.
- [ ] Prüfen, dass nach dem Vorschau-Neuaufbau das vollständige `gate_003` am dritten Segment des Zielzauns in beiden Ansichten ausgewählt ist.

### Abschluss

- [ ] In beiden Fällen die Auswahl nach dem nächsten GE-Update kontrollieren. Sie bleibt am vollständigen Gate und springt nicht auf einen internen `gatePoint_###`.
- [ ] Transaktionsbackups, XML-Diffs und den GE-Logabschnitt prüfen. Die Prüfsumme der ursprünglichen Map-XML erneut vergleichen.
- [ ] GE-Version, Toolkit-Commit, Testdaten und Ergebnisse hier festhalten.
