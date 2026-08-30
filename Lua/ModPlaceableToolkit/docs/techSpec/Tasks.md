# Offene Aufgaben – ModPlaceableToolkit

Diese Datei enthält ausschliesslich offene Implementierungen, Prüfungen und bewusst zurückgestellte Erweiterungen. Abgeschlossene Arbeiten stehen im [CHANGELOG](../../CHANGELOG.md); ältere Planungsstände liegen unter [Archive](Archive/).

## Priorität 0 – offene Abnahmen

### T77: Map-Stall als Preplaced Placeable konvertieren

- [ ] Einen Map-Stall mit `husbandryFence` konvertieren.
- [ ] Die map-relative `xmlFilename` am Scenegraph-Node prüfen.
- [ ] Sicherstellen, dass sämtliche Stallzaun-Subelemente unverändert erhalten bleiben.
- [ ] Stall, Stallzaun, XML-Diff, Backup, Reload und GE-Neustart prüfen.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t77--map-stall-als-preplaced-placeable-konvertieren)

### T78: Verbleibende Testkarte B-Stichproben

- [ ] Einen normalen zusammenhängenden Joint verschieben, die Vorschau automatisch beziehungsweise manuell aktualisieren und die Änderung wieder zurücksetzen.
- [ ] Je einen XML-Eintrag ohne `boughtWithFarmlandOverwrite`, mit `false` und mit `true` prüfen; der Scenegraph muss fehlend, explizit `false` beziehungsweise explizit `true` abbilden.
- [ ] Abschliessend Reload, Validierung, Smoke-Test und relevanten GE-Logabschnitt prüfen.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t78--Testkarte B-restprüfungen)

### T79: Zwei passende Fence-Placeables zusammenführen

- [x] Zwei normale Fence-Placeables desselben Zaun-Designs über eine eindeutige bewegte `end -> start`-Verbindung zusammenführen.
- [ ] Prüfen, dass das Placeable mit mehr Segmenten erhalten bleibt; bei gleicher Segmentanzahl entscheiden mehr Gates und danach die `end`-Seite.
- [x] Sämtliche Segment-Teilbäume des entfernten Placeables unverändert voranstellen oder anhängen, sodass die gerichtete `end -> start`-Reihenfolge erhalten bleibt.
- [ ] Quell-Placeable, Preview, XML-Neunummerierung und Auswahlwiederherstellung nach `Save Selected Changes` und `Save All Changes` prüfen.
- [ ] Andere Zaun-Designs, `start/start`, `end/end`, Mehrdeutigkeiten, vorhandene unberührte Lücken und nicht freigegebene Gate-Fälle getrennt lassen.
- [ ] Backup, Rollback, XML-Diff, Reload, vollständigen GE-Neustart und Smoke-Test prüfen.

Stand 2026-08-27: Der erste reale `Save Selected Changes`-Merge nach vollständigem GE-Neustart ist mit `6 + 1 -> 7` Segmenten, erhaltener Zielidentität, entferntem Quell-Eintrag, wiederhergestellter Joint-Auswahl und `42/0/0` Smoke-Tests bestätigt. Die ungeprüften Teile bleiben in der Checkliste offen.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t79--zwei-passende-fence-placeables-zusammenführen)

### T85: Lücke zwischen getrennten Doppel-Gates füllen

- [x] Einen zuvor gemeinsamen gerichteten `end -> start`-Joint zweier direkt aufeinanderfolgender Gates erkennen, wenn mindestens eines der beiden starren Gates tatsächlich verschoben wurde.
- [x] Für die neu entstandene Lücke genau ein normales Segment desselben Zaun-Designs vorbereiten und am Ende der XML-Segmentliste ergänzen, ohne bestehende Segmentindizes oder Gate-IDs zu verschieben.
- [x] Gate-Koordinaten und Füllsegment in derselben atomaren Transaktion mit Backup, Konfliktprüfung und Nachverifikation speichern.
- [x] Ein vorhandenes normales Segment zwischen zwei Gates erkennen, wenn es durch eine Gate-Bewegung auf Länge null zusammengeschoben wird, und es unabhängig von seiner XML-Position atomar entfernen und alle folgenden Segmentindizes neu zuordnen.
- [x] Ein auf höchstens `0.500 m` zusammengeschobenes Segment vor der Entfernung exakt am unveränderten Gate-Punkt einrasten lassen; das vollständige bewegte Gate und seine äussere Anschlussseite müssen translationsgleich folgen.
- [x] Einen synthetischen Roundtrip-Fixture für Einfügen, Backup, Reload, Zusammenschieben, Entfernen und erneuten Reload sowie die Entfernung an einer mittleren XML-Position ergänzen.
- [x] Beim Verschieben eines Gates über das benachbarte Gate hinaus temporär aufgeteilte Serien nur einmal an einen vorhandenen Serien-Root binden und bei ungültigen Preview-Parents sicher auf den Fence-Wrapper zurückfallen.
- [x] Einen Seitenwechsel über das benachbarte Gate vor der Modellübernahme erkennen, die vollständige Gate-Einheit auf den letzten gültigen Preview-Stand zurücksetzen und den Grund eindeutig melden.
- [x] Bereits in Einzelsegmente aufgeteilte Gate-/Panel-Serien wieder zusammenführen können; Einsegment-Gates dürfen bei reziprok eindeutigem Kontakt mit demselben Zaun-Design innerhalb eines oder zwischen zwei Fence-Placeables teilnehmen.
- [x] Den neuen Fixture im GE-Smoke-Test ausführen; beide Gates und das Füllsegment müssen danach weiterhin genau einen gerichteten Zaunabschnitt bilden.
- [ ] Reale Vorschau, `Save Selected Changes`, `Save All Changes`, XML-Diff, Reload und vollständigen GE-Neustart mit einem Doppel-Gate prüfen.
- [x] Vollständigen Smoke-Test und relevanten GE-Logabschnitt prüfen.

Stand 2026-08-30: Der reale Roundtrip mit Auseinanderziehen, Füllsegment, Zusammenschieben, Entfernung sowie Reload zurück auf vier Segmente ist bestätigt. Der danach gespeicherte aufgeteilte Schadenszustand liess sich über die kontrollierten Einsegment-Gate-Ränder wieder vollständig zu einer Serie zusammensetzen. Der anschliessende Seitenwechsel wurde auf den letzten gültigen Gate-Stand zurückgesetzt; erneutes Zusammenschieben und Auseinanderziehen funktionierten weiterhin. Ein Einsegment-Gate in einem separaten Fence-Placeable wurde bei gleichem Zauntyp ebenfalls erfolgreich mit der normalen Serie zusammengeführt. Der vollständige Smoke-Test bestand mit `44/0/0`. Die umfassende `Save Selected Changes`-/`Save All Changes`-, XML-Diff- und Reload-Matrix bleibt offen.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t85--lücke-zwischen-getrennten-doppel-gates-füllen)

### T86: Gate-Auswahl nach Save Selected Changes erhalten

- [x] Den bestehenden Fence-Auswahl-Snapshot um vollständige `gate_###`-Einheiten und deren Segmentindex ergänzen.
- [x] Nach dem partiellen Cache- und Preview-Neuaufbau Toolkit-Baum und Scenegraph wieder auf die neu erzeugte Gate-Einheit synchronisieren.
- [x] Segmentindex-Verschiebungen durch entfernte frühere Segmente und Fence-Placeable-Merges auch auf eine gespeicherte Gate-Auswahl anwenden.
- [x] Einen isolierten Smoke-Fixture ergänzen, der das alte Gate beim Speichern entfernt und die Auswahl auf dem neu aufgebauten Gate erwartet.
- [x] `Save Selected Changes` nach vollständigem GE-Neustart an einem verschobenen Gate prüfen und danach den vollständigen Smoke-Test sowie den relevanten Logabschnitt kontrollieren.

Teilabnahme vom 2026-08-30: Das vollständige Gate blieb nach `Save Selected Changes` ausgewählt; der vollständige Smoke-Test bestand mit `44/0/0`. Die gesonderte Auswahlprüfung nach Segment-Neunummerierung beziehungsweise Fence-Placeable-Merge bleibt offen.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t86--gate-auswahl-nach-save-selected-changes-erhalten)

### T87: Vollständiges Gate nach Joint-Löschung auswählen

- [x] Den normalen Struktur-Edit-Auswahlfallback erkennen, wenn sein wiederhergestellter Punkt zu einem Gate-Segment gehört.
- [x] Gate-Segmentindex und internen Gate-Punkt zentral auf die vollständige `gate_###`-Einheit mit `mptFenceGateControl` auflösen.
- [x] Scenegraph- und Toolkit-Auswahl nach dem partiellen Preview-Neuaufbau auf das vollständige Gate statt auf den internen Punkt setzen.
- [x] Einen Smoke-Fixture für die Hochstufung eines internen Gate-Punkts auf dessen Gate-Parent ergänzen.
- [x] Nach vollständigem GE-Neustart einen Joint zwischen zwei Gates löschen und Auswahl, Smoke-Test sowie relevanten Logabschnitt prüfen.

Abschluss vom 2026-08-30: Nach der Joint-Löschung blieb die vollständige Gate-Einheit korrekt ausgewählt. Der vollständige GE-Smoke-Test bestand mit `44/0/0`.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t87--vollständiges-gate-nach-joint-löschung-auswählen)

### T81: Stallzaun-Anker und Zaun beim Hinzufügen

- [x] `husbandry.fence.sections` einschliesslich geerbter Placeable-Definitionen auslesen und die konfigurierten I3D-Knoten als Stallzaun-Anker auflösen.
- [x] `Validate Data` um Start-/Endabweichungen zwischen Stallzaun-XML und Gebäudeankern ergänzen und eine bestätigte atomare Korrektur mit Backup anbieten.
- [x] Beim Hinzufügen eines Preplaced- oder entpackten Mod-Stalls Standardzaun, minimale Start-/Endstücke oder keinen Zaun anbieten und die gewählte Variante im bestehenden atomaren Creator-Pfad speichern.
- [x] Für neue normale Zäune und neue Zaunabschnitte die Panel-Länge und für kurze Stallzaunstücke die Minimal-Länge aus `panel#length` und `panels#maxScale` ableiten.
- [x] Bestehende Resolver-, Preview-, Creator- und XML-Transaktionspfade wiederverwenden; keinen zusätzlichen parallelen Zaun-Speicherpfad einführen.
- [x] Reference und Import mit mindestens je einem Basegame- und Map-Stall, allen drei Zaunoptionen, abweichenden Ankern sowie einem Rollback-Fall im realen GE prüfen.
- [x] XML-Diff, Auswahl, Vorschau, Map-Save, Reload, vollständigen GE-Neustart, Smoke-Test und relevanten GE-Logabschnitt prüfen.

Stand 2026-08-29: Die reale Abnahme bestätigte Reference/Import, alle drei Zaunoptionen, Ankerkorrektur, die erwartete Gate-Behandlung und den Mod-Stall-Pfad. Der abschliessende Smoke-Test bestand nach vollständigem GE-Neustart mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Die danach gemeldeten Nacharbeiten an Auswahlwiederherstellung, Terrainhöhe, Validierungsabfrage und Katalog-Fortschritt gehören nicht zu T81.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t81--stallzaun-anker-und-zaun-beim-hinzufügen)

## Priorität 1 – Bereinigung und technische Nacharbeit

### T82: Stall-Speichern, Terrain und Aktionsfeedback nacharbeiten

- [x] Nach `Save Selected Changes` die Auswahl eines verschobenen oder gedrehten Stallgebäudes über `uniqueId`/`runtimeKey` auf den aktualisierten Stall-Root zurückführen.
- [x] Stallzaun-Nicht-Gate-Kontrollpunkte nach einer übernommenen Stall-Parent-Bewegung erneut auf Terrainhöhe ausrichten, ohne die XML-Höhendelta-Logik zu umgehen.
- [x] Vor `Validate Data` ungespeicherte Preview-Änderungen erkennen und Speichern oder Abbruch anbieten.
- [x] Fence- und Gate-Kataloge über den bestehenden Fortschritts-Task laden.
- [x] Auswahl, Terrain-Joints, Speichern-Abfrage und beide Katalogdialoge nach vollständigem GE-Neustart im realen Stall-Workflow prüfen.
- [x] Abschliessenden Smoke-Test und relevanten GE-Logabschnitt prüfen.

Stand 2026-08-29: Sämtliche manuellen T82-Fälle bestanden. Nach der Korrektur der Phase-5-Assertion bestand auch der vollständige GE-Smoke-Nachtest mit `44/0/0`.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t82--stall-speichern-terrain-und-aktionsfeedback-nacharbeiten)

### T84: Starres Gate beim Löschen eines äusseren Segments erhalten

- [x] Beim Löschen eines äusseren normalen Segments neben einem Gate beide Gate-Punkte translationsgleich zum bisherigen Rand verschieben.
- [x] Eine eindeutig angeschlossene innere normale Segmentseite am zweiten Gate-Punkt mitführen.
- [x] Bestehenden atomaren Segment-Löschpfad, Backup, Konfliktprüfung, Nachverifikation und partiellen Preview-Neuaufbau wiederverwenden.
- [x] Nach der Randlöschung die vollständige `gate_###`-Einheit über den bestehenden Gate-Auswahlpfad und den neu nummerierten Segmentindex auswählen.
- [x] Start- und Endfall mit Gate sowie einen Fall ohne Gate nach vollständigem GE-Neustart prüfen.
- [x] Vollständigen Smoke-Test und relevanten GE-Logabschnitt prüfen.
- [x] Auswahl der vollständigen Gate-Einheit nach der Auswahlkorrektur mit vollständigem GE-Neustart nachtesten.

Stand 2026-08-29: T84 ist vollständig real abgenommen. Starre Gate-Verschiebung, innere Verbindung, gespiegelter Endfall, Normalfall und Auswahl der vollständigen `gate_###`-Einheit bestanden nach vollständigem GE-Neustart; der abschliessende Smoke-Test endete mit `44/0/0`.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t84--starres-gate-beim-löschen-eines-äusseren-segments-erhalten)

### Benutzerattribute der Zaunvorschau bereinigen

- [ ] `mptFenceWholeMoveAllowed` und `mptFencePointEditing` entfernen; beide werden aktuell nur gesetzt.
- [ ] `mptFenceSeriesKey` auf Fencepoints beibehalten, bis die Auswahlwiederherstellung nicht mehr darauf zugreift; erst danach auf `fenceSeries_###` begrenzen.
- [ ] `mptFenceExpectedScale` getrennt prüfen: Gates lesen den Wert, Serien-Roots werden aktuell fest auf `1 1 1` zurückgesetzt.
- [ ] `mptFenceOriginalLocalTranslation` und `mptFenceOriginalLocalRotation` erst nach Prüfung des Auxiliary-/Stallzaun-Pfads begrenzen; dort werden sie aktuell gelesen.
- [ ] Identitäts-, Segmentseiten-, XML-Ausgangs-, Gate- und Konfliktschutzattribute unverändert beibehalten.
- [ ] Nach der Bereinigung Auswahl, automatische Vorschau, Snap, Öffnen/Schliessen, beide Speicherpfade, Doppel-Gates, Reload und vollständigen Smoke-Test prüfen.

### XML-Segmentreihenfolge ausdrücklich sortieren

- [ ] Eine separate, ausdrücklich ausgelöste Sortieraktion entwerfen; Cache und Vorschau bleiben reihenfolgeunabhängig.
- [ ] Zusammenhängende gerichtete `end → start`-Läufe nachvollziehbar ordnen.
- [ ] Getrennte Läufe und echte grosse Lücken als getrennte Gruppen erhalten.
- [ ] Segmentdaten, IDs, unbekannte Attribute und Subelemente unverändert übernehmen.
- [ ] Vor dem Schreiben Backup, Konfliktprüfung, Nachverifikation und einen verständlichen XML-Diff sicherstellen.
- [ ] Offene, geschlossene, ungeordnete, überlagerte Gate- und Husbandry-Fence-Fälle mit Smoke-Test und realem GE-Test abnehmen.

### Modellkoordinaten für Fencepoints

- [ ] Eine Lösung für direkt kopierbare Modellkoordinaten entwerfen.
- [ ] Die stabile serienlokale Transformhierarchie, Änderungserkennung und GE-Leistung unverändert erhalten.
- [ ] Den früher verworfenen `fencePointCoordinates`-Ansatz nicht wiederverwenden; er erzeugte falsche Änderungen und starkes Ruckeln.
- [ ] Verhalten zunächst mit einem kleinen und einem grossen Zaun sowie einem Stallzaun prototypisch prüfen.

### Tree-Scrollposition beobachten

- [ ] Bei partiellen Tree-Aktualisierungen im realen GE prüfen, ob die Scrollposition tatsächlich verloren geht.
- [ ] Nur bei reproduzierbarer Abweichung eine gezielte Speicherung und Wiederherstellung ergänzen.

## Priorität 2 – Bedienung und Dokumentation

### T83: Endpunkt-Auswahl und Segment-Einfügung am Gate

- [x] Nach `Insert New Fence` den Endpunkt des ersten Panels auswählen.
- [x] Nach `Insert New Fence Section` den Endpunkt des neuen unabhängigen Abschnitts auswählen.
- [x] Bei ausgewähltem `gate_###` für `Insert Segment at Point` einen angrenzenden normalen Abschnitt verwenden, ohne das starre Gate zu teilen.
- [x] Bestehende Fencepoint-Auswahl-, Strukturtransaktions- und Preview-Neuaufbaupfade wiederverwenden.
- [x] Beide Einfügeaktionen, Gate am Anfang, Gate am Ende und ein isoliertes Gate nach vollständigem GE-Neustart prüfen.
- [x] Vollständigen Smoke-Test und relevanten GE-Logabschnitt prüfen.

Stand 2026-08-29: Die reale T83-Abnahme und der Smoke-Test bestanden mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t83--endpunkt-auswahl-und-segment-einfügung-am-gate)

### Übersetzungen

- [ ] Die vom GIANTS-Toolkit unterstützte i18n-Infrastruktur für die sichtbaren Toolkit-Texte einführen.
- [ ] Fehlende Übersetzungen kontrolliert auf die Standardsprache zurückfallen lassen.
- [ ] Dialoge, Reiter, Buttons, Statusmeldungen und Katalogtexte gemeinsam prüfen.

### Benutzerdokumentation vervollständigen

- [ ] Fehlende Workflow-Anleitungen unter `Lua/ModPlaceableToolkit/docs/user/Workflows/` ergänzen.
- [ ] Screenshot-Markierungen bei tatsächlich reproduzierbaren Zuständen pflegen.
- [ ] Einen separaten Marketing-/Vorstellungstext mit Highlights und geeigneten Screenshots erstellen.

### Detailansicht für Placeables

- [ ] Für den ausgewählten Tree-Eintrag eine Detailansicht der editierbaren Metadaten konzipieren.
- [ ] Insbesondere `customImage` über eine Dateiauswahl pflegbar machen.
- [ ] Änderungen weiterhin über Backup, Konfliktprüfung und atomare XML-Transaktion speichern.

### Optionale XML-Gruppierung untersuchen

- [ ] Prüfen, ob spezielle Kommentare wie `<!-- g:Farm North -->` als Tree-Gruppen zuverlässig gelesen werden können.
- [ ] Einfügeposition und Erhalt bei XML-Roundtrips mit der GE-API verifizieren.
- [ ] Nur bei verlustfreiem Verhalten ein Bedienkonzept festlegen.

## Spätere Zaunerweiterungen

Diese Punkte sind keine Fehler des aktuellen Modells:

- [ ] Eigenen sicheren Öffnungspfad für Gate-Joints entwerfen.
- [x] Kontrollierte Verbindung isolierter Einsegment-Gates mit normalen Serien desselben Zaun-Designs innerhalb eines oder zwischen zwei Fence-Placeables umsetzen; enthaltene beziehungsweise überlagerte Gates bleiben ausgeschlossen.
- [ ] Optional eine manuelle Zusammenführungsaktion für mehrdeutige Sonderfälle entwerfen.
- [ ] Konfigurierbare Snap-Toleranz erst nach weiteren realen Abweichungen bewerten.
