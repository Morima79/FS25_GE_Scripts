# Offene Aufgaben – ModPlaceableToolkit

Diese Datei enthält ausschliesslich offene Implementierungen, Prüfungen und bewusst zurückgestellte Erweiterungen. Abgeschlossene Arbeiten stehen im [CHANGELOG](../../CHANGELOG.md); ältere Planungsstände liegen unter [Archive](Archive/).

Die [aktive Testcheckliste](ManualTestChecklist.md) führt offene GE-Prüfungen und verweist auf die abgeschlossenen Abnahmen.

## Priorität 2 – Bedienung und Dokumentation

### T98 – Placeables und Kommentar-Knoten umsortieren

- [x] [Machbarkeitsprüfung für Placeables](PlaceableReordering.de.md) mit zwölf Dateiversuchen und GE-Neuaufbau für ein Objekt mit eindeutiger ID.
- [x] Gemeinsamer XML-Lesepfad für vollständige Placeables, Kommentare und Gruppenmarken einschliesslich Cache und T97.
- [x] [Kommentarversuche im GE](PlaceableReordering.de.md#kommentarversuche-im-ge) mit 14 byteweise geprüften Verschiebungen.
- [x] [Sortiermodell](PlaceableReordering.de.md#sortiermodell-und-schreibweg) mit Abschnittswechsel und Indexzuordnung unabhängig von IDs umgesetzt und geprüft.
- [ ] [Kommentar-Knoten](PlaceableReordering.de.md#kommentar-knoten) optional im Baum und vollständig in der gemischten Vorschau darstellen.
- [x] Gemeinsamen Schreibweg mit Backup, Rücksicherung und Vorschauaufbau geprüft. Doppelte IDs führen nicht mehr zur falschen Zuordnung der Vorschauknoten.
- [ ] Gruppendialog um Pfeile, Anfang, Ende, Zielauswahl und gemeinsame Änderungsvorschau erweitern.
- [ ] [GE- und FS25-Abnahme](ManualTestChecklist.md#t98--reihenfolge-und-gruppenwechsel) durchführen.

### T97 – Placeable-Gruppen bearbeiten

- [x] Am 28.12.2026 in GE 10.0.14 und FS25 1.26.0.0 abgeschlossen. [Gruppeneditor und Schreibwege](PlaceableGroupEditing.de.md) · [Abnahme](ManualTestChecklist.md#t97--integrationsabnahme) · [Isolierte GE-Probe](PlaceableGroupWriteProbe.lua)

### T96 – Placeable-Gruppierung

**Lesepfad und optionale Baumansicht am 28.12.2026 abgenommen.** [Versuche, Format und Umsetzungsschritte](PlaceableGrouping.de.md) · [GE-Probe](PlaceableGroupingProbe.lua)

- [x] In GE 10.0.14 Kommentarzugriff, Einfügeposition, Speichern, Anhängen und Entfernen prüfen. Der bisherige XML-Vergleich erkennt reine Kommentaränderungen nicht.
- [x] Lesepfad und Rückfall auf die bisherige Ansicht abgesichert. Laufzeit und Lua-Speicherdifferenz für 10 000 Einträge mit und ohne Gruppen gemessen.
- [x] Gruppendarstellung, Quellenfilter, Scenegraph-Auswahl und Entwürfe in GE geprüft. Preplaced-Konflikt mit Testknoten abgedeckt. Je 86 Tests auf Deutsch und Englisch bestanden.
- [x] [Abnahme in GE und FS25](ManualTestChecklist.md#t96--lesende-gruppendarstellung) mit echten Preplaced-Geschwistern, fünf externen XML-Wechseln und zwei Spielständen mit und ohne Gruppenmarken bestanden.
Die [Bearbeitung aus T97](#t97--placeable-gruppen-bearbeiten) ist separat abgenommen.

### T95 – Mehrsprachigkeit des ModPlaceableToolkits

- [x] Am 28.12.2026 in GE 10.0.14 abgeschlossen. [Abnahme für Deutsch und Englisch bei 100, 150 und 200 %](ManualTestChecklist.md#t95--mehrsprachigkeit)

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

## Spätere Zaunerweiterungen

Diese Punkte sind keine Fehler des aktuellen Modells:

- [ ] Eigenen sicheren Öffnungspfad für Gate-Joints entwerfen.
- [ ] Optional eine manuelle Zusammenführungsaktion für mehrdeutige Sonderfälle entwerfen.
- [ ] Konfigurierbare Snap-Toleranz erst nach weiteren realen Abweichungen bewerten.
