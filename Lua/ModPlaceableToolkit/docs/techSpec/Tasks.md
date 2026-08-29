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
- [ ] Abschliessenden Smoke-Test und relevanten GE-Logabschnitt prüfen.

Stand 2026-08-29: Sämtliche manuellen T82-Fälle bestanden. Der Smoke-Test endete mit `43/1/0`; betroffen war nur die neue Phase-5-Assertion, die beim zweiten absichtlich ausgelösten Validierungslauf noch fest `reloadCount == 1` erwartete. Das Fixture ist korrigiert, der GE-Smoke-Nachtest bleibt offen.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t82--stall-speichern-terrain-und-aktionsfeedback-nacharbeiten)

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
- [ ] Kontrollierte Verbindung isolierter Einsegment-Gates mit normalen Serien prüfen.
- [ ] Optional eine manuelle Zusammenführungsaktion für mehrdeutige Sonderfälle entwerfen.
- [ ] Konfigurierbare Snap-Toleranz erst nach weiteren realen Abweichungen bewerten.
