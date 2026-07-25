# ModPlaceableToolkit – Implementations-Statusbericht

Stand: 2026-07-25

## Kurzfazit

Das ModPlaceableToolkit ist als Arbeitswerkzeug für bestehende `placeables.xml`-Einträge bereits weitgehend implementiert. Cache, temporärer Preview-Lifecycle, Pfad- und Parent-Auflösung, zentrale GUI, Transform-Sync, Backup, Validierung und Dependency-Abgleich sind im aktuellen Code vorhanden.

Für einen belastbaren Version-1-Abschluss fehlt weniger Kernentwicklung als vielmehr der Feinschliff: die Abnahme der noch offenen Release-Fälle T11, T13–T15 und T17–T25, konsistente Dokumentation und einige UX-/Fehlerbehandlungsdetails. T12 wurde am 2026-07-20 erfolgreich manuell geprüft. Zaun-Steuerpunkte, sicheres Fencepoint-Speichern, breitenstabil gekoppelte Gates und die terrainadaptive Zaunvorschau wurden am 2026-07-24 im GE mit `15/0/0` bestätigt; T16 ist bestanden. Der erweiterte Smoke-Test lief am 2026-07-25 mit `17 bestanden, 0 fehlgeschlagen, 1 übersprungen`; der Preview-Lifecycle-Test wurde wegen vorhandener Benutzer-Previews erwartungsgemäss übersprungen. Der Kernablauf von T17 wurde mit `FS25_ExampleGarden` erfolgreich bestätigt: Backup, neuer XML-Eintrag, Vorschau, Dependency und Transform-Sync waren korrekt; die beiden Pfad-Randfälle bleiben offen. Die Nachtests von Referenz und Import bestätigten direktes XML-Speichern mit getrennten Backups, unveränderte bestehende Einträge, Cache-/Tree-Refresh und automatische Auswahl. T26 bestätigte das auswahlunabhängige direkte Speichern mehrerer Fencepoint-Änderungen aus mehreren Zäunen mit gemeinsamem Backup. Im aktuellen GE-Lauf traten keine neuen Lua-Fehler auf.

Bewertung auf Basis einer statischen Code- und Dokumentationsprüfung mit gezielten GE-Nachweisen. Der letzte bestätigte Smoke-Test stammt vom 2026-07-25; die neuen Schreib-, Scenegraph- und Usability-Workflows T17–T25 sind noch nicht vollständig abgenommen. T26 ist bestanden.

## Gesamtstatus

| Bereich | Status | Bewertung |
| --- | --- | --- |
| M1 – stabile Basis | abgeschlossen | Pending-Deduplizierung, Save-Early-Return, robuste IDs und portable Includes vorhanden |
| M2 – Daten und Lifecycle | abgeschlossen | vollständiger Cache, Runtime-Keys, Preview-Gruppen, Markierung und sicheres Clear vorhanden |
| M3 – robustes Laden | abgeschlossen | absolute, Map-, Mod-, relative und Basegame-Pfade sowie Parent/deletedNodes umgesetzt |
| M4 – bedienbarer Workflow | weitgehend abgeschlossen | Listen, Filter, Auswahl, Preview, Einzel-/Batch-Sync, Clear, Validate und Dependencies vorhanden |
| M5 – release-tauglich | teilweise abgeschlossen | Read-only-Scan, Backup und sicherer Transform-Sync vorhanden; komplette Abnahme und Reparatur-UX fehlen |
| M6 – Komfort | nicht begonnen | kein `MPTDebugRenderer.lua`, kein Debug-Draw-Button |

Einordnung: Der implementierte Kernumfang M1–M5 liegt nach Codeumfang grob bei 85 %. Die nachgewiesene Version-1-Definition-of-Done liegt darunter, weil mehrere geplante GE-Regressionstests noch nicht dokumentiert sind.

## Implementierter Funktionsumfang

### Datenmodell und Startverhalten

- Die komplette konfigurierte `placeables.xml` wird in `placeablesCache` eingelesen.
- Quelle, Mod-Zuordnung, Validierungsstatus und sitzungsinterner Runtime-Key werden zentral geführt.
- Fehlende und doppelte `uniqueId` blockieren Anzeige und Preview nicht; XML-Sync bleibt richtigerweise gesperrt.
- Vorhandene echte Preplaced-Nodes werden im Scenegraph erkannt und nicht als temporäre Vorschau dupliziert.
- Auflösbare Einträge werden beim Toolkit-Start als Vorschau geladen.

### Preview-Lifecycle

- Temporäre Nodes liegen unter `ModPlaceableToolkit_Temporary` und werden nach Basegame, Map und Mod gruppiert.
- Preview-Nodes verwenden `mptPreview_` und die Attribute `mptTemporary`/`mptPreviewOnly` statt des GIANTS-Präfixes `preplaced_`.
- Der Root wird mit `excludeFromSave` geschützt.
- `Clear Preview Nodes` verlangt eine Bestätigung, entfernt nur den markierten temporären Root und lässt echte Preplaced-Nodes unangetastet.
- Der alte Root `ModPlaceables` wird weiterhin erkannt und in Validierung beziehungsweise Sync berücksichtigt, aber nicht automatisch gelöscht.
- `newFence`- und `husbandryFence`-Vorschauen richten Pfosten und Panelenden renderseitig am Terrain aus. Gates bleiben starr und breitenstabil; XML- und Steuerpunktkoordinaten bleiben unverändert.

### Laden und Pfadauflösung

- Unterstützt werden absolute Pfade, `$mapdir$`, `$moddir$`, `$dataS`/`$data` und relative Quellen.
- Fehlgeschlagene Auflösungen liefern eine Kandidatenliste zur Diagnose.
- `placeable.parentFile#xmlFilename` wird rekursiv und mit Zyklenschutz verarbeitet.
- Geerbte I3D-Dateien und `deletedNodes` werden berücksichtigt.
- Der aktuelle Stand erwartet entpackte Mods; frühere ZIP- und Altcodepfade wurden bewusst entfernt.

### Oberfläche und Bedienung

- Quellen-/Modfilter und Placeable-Liste sind vorhanden.
- Der Toolkit-Tree behält innerhalb aller Filter die Reihenfolge aus `placeables.xml` bei.
- Auswahl springt zum geladenen Node im Scenegraph.
- Neu hinzugefügte Mod- und Preplaced-Placeables werden nach dem Cache-/Tree-Refresh automatisch ausgewählt.
- Die drei Dateidialoge führen getrennte zuletzt verwendete Pfade. Die Fallbacks sind Mod: Extract-Ordner/Map, Preplaced: Map/Game-`data`, Browse XML: letztes Verzeichnis/Verzeichnis der tatsächlich sichtbaren `placeables.xml`/Map. Erfolgreiche Creator-Aktionen verwenden Statuszeile und Konsole statt eines zusätzlichen Erfolgsdialogs. Creator-Fehler werden genau einmal mit `printError` protokolliert und danach ohne zweite Konsolenzeile im Status und Dialog angezeigt. Nach der Mod-XML-Auswahl entfällt die doppelte Bestätigung, während Referenz/Import weiterhin den Scenegraph-Parent bestätigen.
- Die Toolbar ist als linke Seitenleiste mit den Gruppen `Data`, `Selected Placeable` und `All Placeables` angeordnet; die Aktionen für fehlende Unique IDs und das Zurücksetzen der Fenstergrösse befinden sich am unteren Rand.
- Fehlende Mods/Dateien und nicht geladene Vorschauen werden über Status und Validierung sichtbar.
- XML- und Extract-Ordner lassen sich über die Oberfläche konfigurieren.
- Der Backup-Ordner lässt sich über eine dritte Pfadzeile konfigurieren; ohne eigenen Wert wird das Verzeichnis der aktiven Map-`placeables.xml` verwendet.

### XML- und Release-Sicherheit

- Bestehende XML-Einträge werden über `uniqueId` gefunden.
- Beim normalen Sync werden nur `position` und `rotation` geändert; bestehende Metadaten und Sub-Tags bleiben erhalten.
- Bei echten Preplaced-Einträgen synchronisiert `Save Selected Changes` ausschliesslich `boughtWithFarmlandOverwrite`; Position und Rotation bleiben unverändert.
- Alle schreibenden Placeables-Aktionen verwenden das zentrale timestamp-basierte Backup und brechen bei fehlgeschlagenem Backup ab.
- Pro konfiguriertem Backup-Ordner bleiben höchstens zehn Toolkit-Backups erhalten; Aufräumfehler werden als Warnung protokolliert.
- Neue Mod- und Preplaced-Placeables werden jeweils sofort nach einem Backup als einzelner Eintrag angefügt; bestehende Einträge werden anschliessend gegen den vorherigen Zustand geprüft.
- Batch-Sync zählt `updated`, `unchanged`, `skipped` und `failed`.
- Die Validierung ist read-only und meldet unter anderem fehlende/doppelte IDs, fehlende Mods, fehlende Previews, Transformabweichungen, verwaiste Vorschauen, temporäre Release-Nodes und Dependency-Probleme.
- Fehlende Dependencies können ergänzt werden; ungenutzte Dependencies werden nur gemeldet und beibehalten. Die eigene Map-Mod-ID wird ausgeschlossen.

## Test- und Nachweisstand

`Lua/Testing/Test.lua` enthält aktuell achtzehn Smoke-Test-Aufrufe:

1. Save ohne Pending-IDs.
2. Deduplizierung von Pending-IDs.
3. Unique-ID-Belegung im Scenegraph.
4. Cache-Klassifikation und Validierung.
5. automatische Erkennung von `modDesc.xml`/`placeables.xml`.
6. Cache-Konsistenz zur aktuellen XML.
7. temporärer Preview-Lifecycle.
8. Pfadauflösungsstrategien.
9. Parent-Placeable-Auflösung.
10. UI-Modell, Filter und Status.
11. Creator-Pfadklassifikation.
12. Fence-Steuerpunktmodell, Gate-Kopplung und Terrain-Fallback.
13. Runtime-Key und Preplaced-Erkennung.
14. Read-only-Validierung und XML-Sicherheit.
15. Sperre des Preplaced-Transform-Syncs.
16. konfigurierter Backup-Ordner und Aufbewahrung von zehn Dateien.
17. sichere Ergänzung fehlender `uniqueId`s.
18. Fencepoint-Speichern für einzelne und mehrere Zäune mit Backup und Konfliktprüfung.

Die beiden neuen Prüfungen für Preplaced-Sperre und Backup-Aufbewahrung sind
implementiert, aber noch nicht im GIANTS Editor ausgeführt.

Der GE-Lauf vom 2026-07-24 bestand inklusive Terrain-Fallback-Assertions mit `15 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Der manuelle Geländetest T16 wurde ebenfalls erfolgreich bestätigt.

Stand der im Implementationsplan geforderten Release-/Regressionstests:

- T11: Clear Preview Nodes gegen XML und echte `preplaced_*` absichern.
- T12: **am 2026-07-20 manuell bestanden** – der temporäre Preview-Root wurde nicht in der Map-I3D gespeichert.
- T13: fehlende Dependency ergänzen und Ausschluss der eigenen Map prüfen.
- T14: ungenutzte Dependency nur warnen und beibehalten.
- T15: Debug-Listener bei Clear/Close entfernen; erst nach Implementierung von Phase 6 ausführbar. Der zuvor möglicherweise als T15 gedachte ZIP-Extraktionstest entfällt, weil ZIP-Unterstützung nicht mehr zum Funktionsumfang gehört.
- T16: **am 2026-07-24 bestanden** – normale Zaun- und Stallzaun-Vorschauen folgen unebenem Terrain; XML- und Steuerpunktdaten bleiben von der Renderanpassung unberührt.
- T17: Kernablauf am 2026-07-25 bestanden; Wiederöffnungspfad und Ablehnung ausserhalb des Extract-Ordners bleiben offen.
- T18/T19: Kernabläufe am 2026-07-25 nach der Korrektur bestätigt – direkter XML-Save, getrennte Backups, unveränderte bestehende Einträge, Tree-Refresh und automatische Auswahl sind korrekt. Die gemeinsame Referenz-/Import-Serialisierung von `boughtWithFarmlandOverwrite=true` wurde im Referenzmodus bestätigt; der separate Import-Nachtest und die Negativprüfung ohne genau einen ausgewählten Parent bleiben offen.
- T20: XML-Reihenfolge, getrennte Creator-Pfade und reduzierte Erfolgsdialoge sind implementiert. Browse-Fallback und einmalige rote Creator-Fehlerausgabe wurden am 2026-07-25 im GE bestätigt; Tree-Reihenfolge, übrige Pfad-Randfälle und Dialogreduktion bleiben offen.
- T21/T22: Preplaced-Metadaten-Sync ohne Transformänderung, eigener Backup-Ordner und Begrenzung auf zehn Backups sind implementiert; der GE-Nachtest ist offen.
- T23: **am 2026-07-25 bestanden** – Tree-Aufbau, kompakte Preview-Namen, Preplaced-Parent-Gruppierung und Toolkit → Scenegraph wurden im GE bestätigt. Scenegraph → Toolkit verwendet einen änderungsbasierten Selection-Monitor; der Nachtest bestätigte Placeables und Fencepoints ohne String-/Pointer-Fehler.
- T24: **am 2026-07-25 bestanden** – Fence-Umrandung, Validierung ohne False Positives und die detaillierte `TRANSFORM_CHANGED`-Warnung nach einer echten Placeable-Änderung wurden im GE bestätigt.
- T25: Der erste Nachtest blockierte rohe Fencepoint-Bewegungen korrekt. Nach externem Zurücksetzen der `placeables.xml` stürzte GE beim anschliessenden Reload ohne Lua-Stack mitten im Preview-Laden ab. Reload und Clear laufen nun mit pausierter Auswahl, abgewähltem altem Preview-Node und verzögertem Tree-Refresh; eine weiterhin gültige Toolkit-Auswahl wird erst nach dem vollständigen Neuaufbau wiederhergestellt. Der Nachtest mit ausgewähltem Placeable, extern zurückgesetzter XML und anschliessendem Reload war erfolgreich: `48 geladen, 44 vorhanden, 0 fehlgeschlagen`, ohne neuen Lua-Fehler. Die Speicherabfrage vor Clear erscheint zuverlässig. Close bietet erkannte Änderungen ebenfalls wieder an und unterdrückt beim anschliessenden Cache-Refresh Zugriffe auf das bereits geschlossene Fenster. Rohe Fencepoint-Bewegungen werden beim Speichern automatisch übernommen. Die erneute Close-/Clear-Abnahme sowie Verwerfen und Validieren nach Clear bleiben offen.
- T26: **am 2026-07-25 bestanden** – `Save All Changes` erkannte rohe Scenegraph-Bewegungen aus mehreren Zäunen auswahlunabhängig und speicherte zweimal je zwei Fencepoints aus zwei Zäunen mit einem gemeinsamen Fencepoint-Backup. Konsole und Status meldeten die gespeicherten Änderungen ohne Erfolgsfenster. Der anschliessende Smoke-Test lief mit `17 bestanden, 0 fehlgeschlagen, 1 übersprungen`; im aktuellen GE-Log traten keine Lua-Fehler auf.

## Offene Punkte und Risiken

### Priorität A – vor Version 1

1. **Release-Regression im GIANTS Editor abschliessen.** T11 und T13–T14 konkret ausführen und XML-/I3D-Diffs sichern. T15 folgt erst mit dem optionalen Debug-Rendering.
2. **Neue Placeable-Workflows im GIANTS Editor abnehmen.** Die Toolbar und Datenlogik für Mod-Placeables sowie referenzierte und importierte Preplaced-Placeables sind implementiert; T17–T20 müssen den XML-, Dependency-, Scenegraph- und Usability-Workflow noch vollständig bestätigen.
3. **Echten Map-Workflow als Abnahme fahren.** Mindestens ein Basegame-, Map-, Mod-, Parent- und echtes Preplaced-Placeable gemeinsam laden, verändern, synchronisieren, clearen, speichern und nach GE-Neustart prüfen.

### Priorität B – UX und Robustheit

1. **Schreibende Dependency-Aktion deutlicher kennzeichnen.** `Validate` ist read-only, `Dependencies` schreibt dagegen ohne separate Bestätigung in `modDesc.xml`. Eine Bestätigung mit Vorschau der Ergänzungen wäre sicherer und konsistenter.
2. **Clear-Ergebnis an die UI zurückgeben.** Die asynchrone Bestätigung liefert sofort `true`, auch wenn später abgebrochen wird. Das ist funktional harmlos, aber für Status/Automatisierung missverständlich.
3. **Validierungs-Deduplizierung prüfen.** Fehlende und doppelte IDs können aus Cache-Issues und Status erneut gemeldet werden. Der Report sollte pro XML-Eintrag und Fehlercode genau einen Befund zeigen.
4. **Legacy-Root-Strategie festlegen.** Der alte Root wird erkannt und mit synchronisiert, aber „Clear Preview Nodes“ entfernt nur den neuen Root. Für Release sollte es einen expliziten, bestätigten Legacy-Cleanup oder eine klare manuelle Anleitung geben.
5. **Mod-Root-Auflösung im Zielsetup prüfen.** Da ZIP-Support entfernt wurde, sollte die UI klar kommunizieren, dass `modExtractFolder/<ModName>` erforderlich ist.

### Priorität C – optionaler Komfort

1. Phase 6 mit OBB, Label und Auswahlhervorhebung implementieren.
2. Längere Lade-/Validierungsvorgänge mit Fortschrittsanzeige versehen.
3. Optionales AutoLoad erst nach stabiler Version 1 bewerten.
4. Plugin-Architektur weiterhin ausserhalb des Version-1-Scopes lassen.

## Empfohlener Feinschliff-Plan

### Sprint A – Release-Sicherheit und Wahrheit in der Doku (0,5–1,5 Tage)

- Testnummerierung T01–T26 beibehalten; der Debug-Listener-Test ist T15, die terrainadaptive Zaunvorschau T16, die Creator-Usability T20, Preplaced-Sperre und Backup-Aufbewahrung T21/T22, Tree-/Scenegraph-Synchronisierung T23, Fence-Draw-/Transformvalidierung T24, Schutz ungespeicherter Preview-Änderungen T25 sowie direktes Multi-Fence-Speichern T26.
- T11 und T13–T14 im GE-Testskript ergänzen, soweit automatisierbar.
- Den bestandenen manuellen I3D-Persistenztest T12 im Testprotokoll führen.
- Szenarien, README und tatsächliche Resultate synchronisieren.
- Akzeptanz: reproduzierbarer Lauf mit 0 Fehlern und dokumentierten XML-/I3D-Diffs.

### Sprint B – geschlossener Benutzerworkflow (1–2 Tage)

- T17–T20 für `Add Mod Placeable`, `Add Placeable (Reference)`, `Add Placeable (Import)` und die Creator-Usability im GIANTS Editor durchführen.
- Schreibvorschau/Bestätigung für Dependency-Änderungen ergänzen.
- Sync-All- und Clear-Status korrekt in der UI darstellen.
- Akzeptanz: neues Mod-Placeable lässt sich ohne manuelles XML-Editieren vom Extract-Ordner bis zum sicheren Sync bearbeiten.

### Sprint C – Release Candidate (0,5–1 Tag)

- Gemischten Real-Map-Test vollständig fahren.
- Legacy-Root-Cleanup prüfen.
- GE-Neustart und Map-Save kontrollieren.
- README-Release-Checkliste finalisieren.
- Akzeptanz: M1–M5 und die bereinigte Definition of Done sind nachweislich erfüllt.

### Optionaler Sprint D – Debug Draw (1–2 Tage)

- `MPTDebugRenderer.lua` ergänzen.
- Listener-Lifecycle und T15 implementieren.
- Nur starten, wenn der reale Map-Workflow ohne Debug-Rendering stabil ist.

## Empfohlene Version-1-Abnahmekriterien

- Alle Cache-Einträge bleiben trotz einzelner Ladefehler sichtbar und Batch-Aktionen laufen weiter.
- Ein Einzel- oder Batch-Sync verändert bei bestehenden Einträgen ausschließlich `position` und `rotation`.
- Vor Batch-Schreibvorgängen entsteht ein nutzbares Backup.
- Clear entfernt alle temporären und nach Bestätigung auch alle erkannten Legacy-Vorschauen, nie echte Preplaced-Nodes.
- Nach Map-Save und GE-Neustart existiert kein temporärer Preview-Root in der I3D.
- Dependencies werden nachvollziehbar ergänzt; ungenutzte Einträge bleiben erhalten.
- Der dokumentierte Import-/Bearbeitungsworkflow entspricht exakt den sichtbaren UI-Aktionen.
- Ein vollständiger GE-Smoke-Test läuft mit 0 Fehlern und 0 ungeklärten Übersprüngen.
