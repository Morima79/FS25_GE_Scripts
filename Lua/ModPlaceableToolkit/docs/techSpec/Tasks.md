# Offene Aufgaben – ModPlaceableToolkit

Diese Datei enthält ausschliesslich offene Implementierungen, Prüfungen und bewusst zurückgestellte Erweiterungen. Abgeschlossene Arbeiten stehen im [CHANGELOG](../../CHANGELOG.md); ältere Planungsstände liegen unter [Archive](Archive/).

Die [aktive Testcheckliste](ManualTestChecklist.md) führt offene GE-Prüfungen und verweist auf die abgeschlossenen Abnahmen.

## Priorität 2 – Bedienung und Dokumentation

### Übersetzungen

- [ ] Die vom GIANTS-Toolkit unterstützte i18n-Infrastruktur für die sichtbaren Toolkit-Texte einführen.
- [ ] Fehlende Übersetzungen kontrolliert auf die Standardsprache zurückfallen lassen.
- [ ] Dialoge, Reiter, Buttons, Statusmeldungen und Katalogtexte gemeinsam prüfen.

### Vorstellung des Toolkits

- [ ] Einen separaten Marketing-/Vorstellungstext mit Highlights und geeigneten Screenshots erstellen.

### Detailansicht für Placeables

[Spezifikation mit Wireframe](PlaceableDetailSpezifikation.de.md)

- [x] Für den ausgewählten Tree-Eintrag eine Detailansicht der editierbaren Metadaten konzipieren.
- [x] Insbesondere `customImage` über eine Dateiauswahl pflegbar machen.
- [x] Änderungen weiterhin über Backup, Konfliktprüfung und atomare XML-Transaktion speichern.
- [x] T92-Befunde zu Node-Abweichungen, Reload, Baumzustand, Hausnamen, Konflikttext und DPI korrigiert und auf der Testkarte geprüft. [Ergebnisse und Grenzen](ManualTestChecklist.md#korrekturprüfung-t92-am-28122026).
- [x] T92 am 28.12.2026 fachlich abgeschlossen. [Abnahmeergebnis und Grenzen](ManualTestChecklist.md#t92--ergebnis-der-abnahme-auf-qhd).
- [x] T93 am 28.12.2026 abgeschlossen. Der bisherige Editor ist entfernt. [Abnahme in GE und FS25](ManualTestChecklist.md#t93--metadaten-an-zaun--und-reisfeldwurzeln) · [Verbindliche Architekturvorgaben](PlaceableDetailSpezifikation.de.md#verbindliche-architekturvorgaben)

### T94 – Zaunkoordinaten und Konvertierung

- [x] Koordinaten beider Gate-Enden bei 200 % erreichbar. Die Konvertierungsprobe blieb ohne erneuten Heapfehler. [Abnahme und Grenzen](ManualTestChecklist.md#t94--zaunkoordinaten-und-konvertierung)

### Optionale XML-Gruppierung untersuchen

- [ ] Prüfen, ob spezielle Kommentare wie `<!-- g:Farm North -->` als Tree-Gruppen zuverlässig gelesen werden können.
- [ ] Einfügeposition und Erhalt bei XML-Roundtrips mit der GE-API verifizieren.
- [ ] Nur bei verlustfreiem Verhalten ein Bedienkonzept festlegen.

## Spätere Zaunerweiterungen

Diese Punkte sind keine Fehler des aktuellen Modells:

- [ ] Eigenen sicheren Öffnungspfad für Gate-Joints entwerfen.
- [ ] Optional eine manuelle Zusammenführungsaktion für mehrdeutige Sonderfälle entwerfen.
- [ ] Konfigurierbare Snap-Toleranz erst nach weiteren realen Abweichungen bewerten.
