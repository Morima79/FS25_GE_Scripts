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

- [ ] Prüfen, dass das Placeable mit mehr Segmenten erhalten bleibt; bei gleicher Segmentanzahl entscheiden mehr Gates und danach die `end`-Seite.
- [ ] Quell-Placeable, Preview, XML-Neunummerierung und Auswahlwiederherstellung nach `Save Selected Changes` und `Save All Changes` prüfen.
- [ ] Andere Zaun-Designs, `start/start`, `end/end`, Mehrdeutigkeiten, vorhandene unberührte Lücken und nicht freigegebene Gate-Fälle getrennt lassen.
- [ ] Backup, Rollback, XML-Diff, Reload, vollständigen GE-Neustart und Smoke-Test prüfen.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t79--zwei-passende-fence-placeables-zusammenführen)

### T85: Lücke zwischen getrennten Doppel-Gates füllen

- [ ] Reale Vorschau, `Save Selected Changes`, `Save All Changes`, XML-Diff, Reload und vollständigen GE-Neustart mit einem Doppel-Gate in der noch offenen Abnahmematrix prüfen.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t85--lücke-zwischen-getrennten-doppel-gates-füllen)

### T86: Gate-Auswahl nach Segment-Neunummerierung und Merge abnehmen

- [ ] Die Auswahl der vollständigen `gate_###`-Einheit nach `Save Selected Changes` gesondert prüfen, wenn sich der Segmentindex durch entfernte frühere Segmente beziehungsweise einen Fence-Placeable-Merge ändert.

Details: [ManualTestChecklist.md](ManualTestChecklist.md#t86--gate-auswahl-nach-save-selected-changes-erhalten)

## Priorität 1 – Bereinigung und technische Nacharbeit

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
- [ ] Optional eine manuelle Zusammenführungsaktion für mehrdeutige Sonderfälle entwerfen.
- [ ] Konfigurierbare Snap-Toleranz erst nach weiteren realen Abweichungen bewerten.
