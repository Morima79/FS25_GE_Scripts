# ModPlaceableToolkit – Implementations-Statusbericht

Stand: 2026-07-20

## Kurzfazit

Das ModPlaceableToolkit ist als Arbeitswerkzeug für bestehende `placeables.xml`-Einträge bereits weitgehend implementiert. Cache, temporärer Preview-Lifecycle, Pfad- und Parent-Auflösung, zentrale GUI, Transform-Sync, Backup, Validierung und Dependency-Abgleich sind im aktuellen Code vorhanden.

Für einen belastbaren Version-1-Abschluss fehlt weniger Kernentwicklung als vielmehr der Feinschliff: die Abnahme der noch offenen Release-Fälle T11 und T13–T14, ein klarer Import-Workflow für neue Placeables, konsistente Dokumentation und einige UX-/Fehlerbehandlungsdetails. T12 wurde am 2026-07-20 erfolgreich manuell geprüft. Das optionale Debug-Rendering (Phase 6) und damit T15 sind noch nicht implementiert.

Bewertung auf Basis einer statischen Code- und Dokumentationsprüfung. Der zuletzt dokumentierte Lauf im GIANTS Editor stammt vom 2026-07-19; die Tests wurden für diesen Bericht nicht erneut im Editor ausgeführt.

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

### Laden und Pfadauflösung

- Unterstützt werden absolute Pfade, `$mapdir$`, `$moddir$`, `$dataS`/`$data` und relative Quellen.
- Fehlgeschlagene Auflösungen liefern eine Kandidatenliste zur Diagnose.
- `placeable.parentFile#xmlFilename` wird rekursiv und mit Zyklenschutz verarbeitet.
- Geerbte I3D-Dateien und `deletedNodes` werden berücksichtigt.
- Der aktuelle Stand erwartet entpackte Mods; frühere ZIP- und Altcodepfade wurden bewusst entfernt.

### Oberfläche und Bedienung

- Quellen-/Modfilter und Placeable-Liste sind vorhanden.
- Auswahl springt zum geladenen Node im Scenegraph.
- Toolbar-Aktionen: Reload/Open XML, Load Preview, Sync selected, Sync all, Clear, Validate und Dependencies.
- Fehlende Mods/Dateien und nicht geladene Vorschauen werden über Status und Validierung sichtbar.
- XML- und Extract-Ordner lassen sich über die Oberfläche konfigurieren.

### XML- und Release-Sicherheit

- Bestehende XML-Einträge werden über `uniqueId` gefunden.
- Beim normalen Sync werden nur `position` und `rotation` geändert; bestehende Metadaten und Sub-Tags bleiben erhalten.
- `Sync all` erstellt bei mehreren Vorschauen vor dem Schreiben ein timestamp-basiertes Backup und bricht bei fehlgeschlagenem Backup ab.
- Batch-Sync zählt `updated`, `unchanged`, `skipped` und `failed`.
- Die Validierung ist read-only und meldet unter anderem fehlende/doppelte IDs, fehlende Mods, fehlende Previews, Transformabweichungen, verwaiste Vorschauen, temporäre Release-Nodes und Dependency-Probleme.
- Fehlende Dependencies können ergänzt werden; ungenutzte Dependencies werden nur gemeldet und beibehalten. Die eigene Map-Mod-ID wird ausgeschlossen.

## Test- und Nachweisstand

`Lua/Testing/Test.lua` enthält aktuell zwölf nicht-destruktive Smoke-Test-Aufrufe:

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
11. Runtime-Key und Preplaced-Erkennung.
12. Read-only-Validierung und sicherer XML-Sync.

Die Szenario-Dokumentation meldet für den Lauf vom 2026-07-19 „11 bestanden“, beschreibt aber nur T01–T10 explizit. Testdatei, Zählung und Szenariodokument sind damit nicht synchron. Für den Status dieses Berichts gilt nur der dokumentierte historische Lauf als ausgeführt; der zwölfte aktuelle Test ist nicht durch ein neues Protokoll belegt.

Stand der im Implementationsplan geforderten Release-/Regressionstests:

- T11: Clear Preview Nodes gegen XML und echte `preplaced_*` absichern.
- T12: **am 2026-07-20 manuell bestanden** – der temporäre Preview-Root wurde nicht in der Map-I3D gespeichert.
- T13: fehlende Dependency ergänzen und Ausschluss der eigenen Map prüfen.
- T14: ungenutzte Dependency nur warnen und beibehalten.
- T15: Debug-Listener bei Clear/Close entfernen; erst nach Implementierung von Phase 6 ausführbar. Der zuvor möglicherweise als T15 gedachte ZIP-Extraktionstest entfällt, weil ZIP-Unterstützung nicht mehr zum Funktionsumfang gehört.

## Offene Punkte und Risiken

### Priorität A – vor Version 1

1. **Release-Regression im GIANTS Editor abschließen.** T11 und T13–T14 konkret ausführen und XML-/I3D-Diffs sichern. T15 folgt erst mit dem optionalen Debug-Rendering.
2. **Import eines neuen Mod-Placeables klären und umsetzen.** README und Anwendungsszenario beschreiben „Import Mod Placeable XML“, die aktuelle Toolbar bietet aber nur das Laden bereits vorhandener XML-Einträge. Entweder fehlt dieser Button/Workflow oder die Dokumentation muss bewusst auf „extern in `placeables.xml` anlegen“ geändert werden.
3. **Dokumentation und Testzählung synchronisieren.** Die Angabe „11 bestanden“ passt weder zu den zehn nummerierten Szenariotests noch zu den zwölf aktuellen Testaufrufen.
4. **Echten Map-Workflow als Abnahme fahren.** Mindestens ein Basegame-, Map-, Mod-, Parent- und echtes Preplaced-Placeable gemeinsam laden, verändern, synchronisieren, clearen, speichern und nach GE-Neustart prüfen.

### Priorität B – UX und Robustheit

1. **Schreibende Dependency-Aktion deutlicher kennzeichnen.** `Validate` ist read-only, `Dependencies` schreibt dagegen ohne separate Bestätigung in `modDesc.xml`. Eine Bestätigung mit Vorschau der Ergänzungen wäre sicherer und konsistenter.
2. **Ergebnisstatus aus Aktionen korrekt in die UI übernehmen.** `syncAllFromUI()` meldet derzeit unabhängig von `failed` einen erfolgreichen Abschlussstatus; Fehler sollten sichtbar im Status landen.
3. **Clear-Ergebnis an die UI zurückgeben.** Die asynchrone Bestätigung liefert sofort `true`, auch wenn später abgebrochen wird. Das ist funktional harmlos, aber für Status/Automatisierung missverständlich.
4. **Validierungs-Deduplizierung prüfen.** Fehlende und doppelte IDs können aus Cache-Issues und Status erneut gemeldet werden. Der Report sollte pro XML-Eintrag und Fehlercode genau einen Befund zeigen.
5. **Legacy-Root-Strategie festlegen.** Der alte Root wird erkannt und mit synchronisiert, aber „Clear Preview Nodes“ entfernt nur den neuen Root. Für Release sollte es einen expliziten, bestätigten Legacy-Cleanup oder eine klare manuelle Anleitung geben.
6. **Mod-Root-Auflösung im Zielsetup prüfen.** Da ZIP-Support entfernt wurde, sollte die UI klar kommunizieren, dass `modExtractFolder/<ModName>` erforderlich ist.

### Priorität C – optionaler Komfort

1. Phase 6 mit OBB, Label und Auswahlhervorhebung implementieren.
2. Längere Lade-/Validierungsvorgänge mit Fortschrittsanzeige versehen.
3. Optionales AutoLoad erst nach stabiler Version 1 bewerten.
4. Fence-Vorschau und Plugin-Architektur weiterhin außerhalb des Version-1-Scopes lassen.

## Empfohlener Feinschliff-Plan

### Sprint A – Release-Sicherheit und Wahrheit in der Doku (0,5–1,5 Tage)

- Testnummerierung auf T01–T15 bereinigen; der Debug-Listener-Test ist T15.
- T11 und T13–T14 im GE-Testskript ergänzen, soweit automatisierbar.
- Den bestandenen manuellen I3D-Persistenztest T12 im Testprotokoll führen.
- Szenarien, README und tatsächliche Resultate synchronisieren.
- Akzeptanz: reproduzierbarer Lauf mit 0 Fehlern und dokumentierten XML-/I3D-Diffs.

### Sprint B – geschlossener Benutzerworkflow (1–2 Tage)

- Entscheidung zum Import-Workflow treffen.
- Empfohlen: Button „Import Placeable XML“, Datei relativ zum Mod-Root validieren, neuen XML-Eintrag mit eindeutiger ID anlegen, Dependency ergänzen und Preview laden.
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
