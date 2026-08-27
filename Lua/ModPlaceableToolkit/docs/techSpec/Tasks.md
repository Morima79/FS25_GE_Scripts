# Offene Aufgaben – ModPlaceableToolkit

Diese Datei enthält ausschliesslich offene Implementierungen, Prüfungen und bewusst zurückgestellte Erweiterungen. Abgeschlossene Arbeiten stehen im [CHANGELOG](../../../Lua/ModPlaceableToolkit/CHANGELOG.md); ältere Planungsstände liegen unter [Archive](Archive/).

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

## Priorität 1 – Bereinigung und technische Nacharbeit

### Restriktionen vollständig erfassen und überprüfen

- [ ] Neben den Zaunregeln sämtliche allgemeinen fachlichen und technischen Sperren inventarisieren.
- [ ] Für jede Sperre den konkreten Schutzgrund und den Weg zurück in einen gültigen Zustand dokumentieren.
- [ ] Historische oder zu weit gefasste Sperren auf den tatsächlich gefährlichen Fall begrenzen.
- [ ] Fehlermeldungen so formulieren, dass Grund und mögliche Abhilfe erkennbar sind.
- [ ] Änderungen an Stallzaun- und Gate-Schutzregeln nur nach sicherem atomarem Speicher- und GE-Nachweis vornehmen.

Die verbindlichen Regeln stehen in [Restrictions.md](Restrictions.md).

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

- [ ] Fehlende Workflow-Anleitungen unter `Lua/ModPlaceableToolkit/docs/Workflows/` ergänzen.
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
