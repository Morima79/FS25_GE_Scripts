# Offene Aufgaben – ModPlaceableToolkit

Diese Datei enthält ausschliesslich offene Implementierungen, Prüfungen und bewusst zurückgestellte Erweiterungen. Abgeschlossene Arbeiten stehen im [CHANGELOG](../../CHANGELOG.md); ältere Planungsstände liegen unter [Archive](Archive/).

Die [aktive Testcheckliste](ManualTestChecklist.md) führt offene GE-Prüfungen und verweist auf die abgeschlossenen Abnahmen.

## Priorität 2 – Bedienung und Dokumentation

### T95 – Mehrsprachigkeit des ModPlaceableToolkits

**Architektur geprüft, Abnahme offen.** Die [Sprachprüfung](ManualTestChecklist.md#t95--mehrsprachigkeit) umfasst 782 Schlüssel je Sprache und je 85 bestandene GE-Tests. Offen sind die wiederholte Initialisierung, der Vergleich der Katalognamen und die Sichtprüfung über alle Skalierungen.

**Ziel** Beim Öffnen bestimmt die GE-Sprache die sichtbaren Toolkit-Texte. Deutsch und Englisch sind die ersten Sprachdateien. Bei unbekannter Sprache, fehlender Datei oder fehlendem Einzeltext greift Englisch. Ein Sprachwechsel im laufenden Fenster ist für die erste Version nicht vorgesehen.

**Ausgangspunkt** Im isolierten GE 10.0.14 lieferte `getLanguageCode(getLanguage())` den Wert `de`. `g_i18n` war beim Toolkit-Start nicht gesetzt. Das mitgelieferte GIANTS MapToolkit verwendet in `MapToolkit:initLocalization` eine eigene Instanz von `I18N` aus `dataS/scripts/I18N.lua`, `loadFromXMLFile` und `getText`. In `MPTFenceGateCatalog.lua` bestehen bereits eine Sprachabfrage und eine getrennte Auflösung von Spiel- und Modnamen.

#### Umsetzung in Reihenfolge

- [x] **GE-Probe.** Vor dem UI-Umbau in einer isolierten Sitzung zwei kleine XML-Kataloge nach dem GIANTS-Schema `l10n.elements.e` mit `k` und `v` laden. Fehlende und leere Schlüssel, Sonderzeichen, mehrfaches Öffnen und Verhalten bei fehlender Datei prüfen. Erst nach dem Lauf festlegen, wie ein fehlender Schlüssel zuverlässig erkennbar ist.
- [x] **Zentraler Zugriff.** Ein Modul `MPTModules/MPTLocalization.lua` vor den Verbrauchern laden. Eine Sprachwahl je Sitzung, eigene Kataloge unter `l10n/l10n_en.xml` und `l10n/l10n_de.xml` relativ zum Toolkit. Die GIANTS-Klasse nur bei Bedarf laden. Globale Spieltexte und andere Skripte unverändert lassen. Über eine gemeinsame Funktion Schlüssel auflösen und benannte Platzhalter formatieren. Fehlt auch Englisch, den Schlüssel sichtbar machen und nur einmal pro Schlüssel warnen.
- [x] **Keine Redundanz.** Bestehende Sprachermittlung aus dem Gate-Katalog gemeinsam nutzen. Spiel- und Modnamen mit ihrem bisherigen Kontext und der bisherigen Priorität auflösen. Keine parallelen Tabellen je Ansicht, keine Abfragen auf übersetzte Anzeigetexte. Wiederkehrende Aktionen mit gleicher Bedeutung erhalten denselben Schlüssel. Technische IDs, XML-Feldnamen und Werte, Pfade, Benutzereingaben und gespeicherte Einstellungen bleiben sprachneutral.
- [x] **Übersetzungen.** Reiter und gemeinsame Aktionen, beide Detailansichten, Dialoge, Zaunwerkzeuge, Katalogbeschriftungen, Fortschritt, Status und sichtbare Fehler in beiden Sprachdateien führen.
- [x] **Architekturprüfung.** Fachmodule liefern über `MPTLocalization.message` einen Code und benannte Parameter. Bei verschachtelten Fehlern bleibt die Ursache erhalten. Erst Anzeige und Protokoll formatieren die Meldung. Die Oberfläche verwendet für direkte Texte `MPTLocalization.text`. Die Referenzprüfung vergleicht die Parameternamen beider Aufrufarten mit den Sprachdateien.
- [x] **Auslieferung.** In `New-ModPlaceableToolkitPrefab.ps1` beide Sprachdateien explizit einbeziehen. Im erzeugten Archiv Pfade prüfen und das entpackte Toolkit ohne Zugriff auf die Entwicklungsquellen starten. Anleitungen und Changelog zweisprachig aktualisieren.

#### Abnahme

- [x] Automatische Prüfung in PowerShell und im Release-Workflow für gültiges XML, doppelte, leere, fehlende und ungenutzte Schlüssel sowie identische Platzhalter. Die Referenzprüfung im Release-Workflow akzeptiert ausschliesslich wörtliche Schlüssel.
- [ ] In GE beide Sprachen, unbekannte Sprache, fehlende Datei und fehlenden Einzeltext prüfen. Öffnen und erneutes Öffnen ohne doppelte Registrierung. Spielnamen und modabhängige Texte im Katalog mit dem Ausgangsstand vergleichen.
- [ ] Bei 100, 150 und 200 % auf QHD auch längere deutsche Texte, beide Ansichten, Dialoge und die kompakten Zaunwerkzeuge prüfen. Vorherige Entwürfe, Auswahl, XML und gespeicherte Optionen dürfen sich durch die Anzeigesprache nicht ändern. Referenzprüfung und vollständige GE-Regression dokumentieren.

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
