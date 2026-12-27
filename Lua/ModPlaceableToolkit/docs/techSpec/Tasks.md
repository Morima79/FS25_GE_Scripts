# Offene Aufgaben – ModPlaceableToolkit

Diese Datei enthält ausschliesslich offene Implementierungen, Prüfungen und bewusst zurückgestellte Erweiterungen. Abgeschlossene Arbeiten stehen im [CHANGELOG](../../CHANGELOG.md); ältere Planungsstände liegen unter [Archive](Archive/).

Die [aktive Testcheckliste](ManualTestChecklist.md) führt offene GE-Prüfungen und verweist auf die abgeschlossenen Abnahmen.

## Priorität 1 – Bereinigung und technische Nacharbeit

### Benutzerattribute der Zaunvorschau prüfen

- [ ] Die [verbleibenden manuellen Prüfungen von T89](ManualTestChecklist.md#offene-prüfungen) abschliessen. Die Attributbereinigung ist umgesetzt. Die fünf ersten Befunde sind behoben. Bei Stall 103 verdoppelt die Bestätigung im GE-Attributfeld die Abschnittsverschiebung. Ausserdem bleibt eine unbewegte temporäre Öffnung nach beiden Speicherwegen in der Vorschau offen.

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

### Vorstellung des Toolkits

- [ ] Einen separaten Marketing-/Vorstellungstext mit Highlights und geeigneten Screenshots erstellen.

### Detailansicht für Placeables

[Spezifikation mit Wireframe](PlaceableDetailSpezifikation.de.md)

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
