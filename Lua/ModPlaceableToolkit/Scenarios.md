# Anwendungsszenarien und GE-Smoke-Tests

Die folgenden Szenarien beschreiben den vorgesehenen Arbeitsablauf. Die Smoke-Tests werden manuell im GIANTS Editor mit einer Kopie der `placeables.xml` ausgeführt.

## Szenario 1: Neues Mod-Placeable platzieren

1. Mod in den konfigurierten Extract-Ordner entpacken.
2. Placeable-XML über **Import Mod Placeable XML** auswählen.
3. Vorschau im Scenegraph positionieren und rotieren.
4. Den ausgewählten Eintrag in die `placeables.xml` synchronisieren.
5. Prüfen, ob die benötigte Mod-Dependency vorhanden ist.

## Szenario 2: Vorhandene Mod-Placeables ausrichten

1. Die `placeables.xml` der Map auswählen.
2. Alle Mod-Placeables als Vorschau laden.
3. Gewünschte Nodes im Scenegraph neu ausrichten.
4. Einzelne oder alle Positionen und Rotationen zurückschreiben.
5. Mit einem XML-Diff prüfen, dass bestehende Sub-Tags unverändert geblieben sind.

## Szenario 3: Zaunpunkte aus mehreren Zäunen speichern

1. Mehrere bearbeitbare Fencepoints in verschiedenen normalen Zäunen oder Stallzäunen verschieben.
2. Optional **Update Fence Preview** verwenden, um einzelne Zäune vorab visuell zu kontrollieren.
3. Einen beliebigen Node auswählen oder die Scenegraph-Auswahl leeren.
4. **Save All Changes** ausführen.
5. Prüfen, dass alle betroffenen Segmentkoordinaten mit einem gemeinsamen Fencepoint-Backup gespeichert und nicht betroffene XML-Einträge unverändert geblieben sind.

## Szenario 4: Map für Veröffentlichung bereinigen

1. Placeables und Dependencies validieren.
2. Alle temporären Mod-Placeable-Vorschauen aus dem Scenegraph entfernen.
3. Prüfen, dass echte `preplaced_*`-Nodes erhalten bleiben.
4. Map speichern und die `placeables.xml` sowie `modDesc.xml` versionieren.

## Sprint-1-Smoke-Tests

Letzter Lauf: 2026-07-30 – alle 26 Tests bestanden. Geprüft wurden der vollständige Dependency-Abgleich, isolierte Backup-Ordner für schreibende Tests ohne Veränderung der konfigurierten Benutzer-Backups, die Dependency-Aktualisierung nach dem Löschen eines Mod-Placeables sowie die vollständige Bereinigung der `mpt*`-Testordner.

Modulordner-Abnahme vom 2026-07-30: Das Toolkit wurde nach der Umbenennung in `MPTModules` vollständig geladen, ohne eine fehlende Moduldatei zu melden; die Smoke-Tests liefen erfolgreich.

Cleanup-Abnahme vom 2026-07-30: Der abschliessende Cleanup-Test entfernte 186 direkt unter dem GE-AppData-Verzeichnis liegende `mpt*`-Testordner samt Dateien und Unterordnern. Auch der eigens angelegte leere Prüfordner blieb nach dem erfolgreichen Lauf nicht zurück; die anschliessende Dateisystemprüfung ergab 0 verbleibende `mpt*`-Ordner.

Fence-Abnahme vom 2026-07-22: Die drei `newFence`-Einträge `placeable:3`, `placeable:59` und `placeable:74` wurden mit insgesamt zehn Segmenten erfolgreich als temporäre Vorschau geladen. Der Transform-Sync einer Fence-Vorschau wurde erwartungsgemäss blockiert; anschliessend liefen alle 13 Smoke-Tests ohne Fehler oder Übersprünge.

Stallzaun-Abnahme vom 2026-07-22: Die fünf `husbandryFence`-Einträge `placeable:13`, `placeable:55`, `placeable:80`, `placeable:81` und `placeable:84` wurden mit insgesamt 39 Segmenten als getrennte temporäre Vorschauen geladen. Der Ladebericht enthielt 0 Fehler, beim Bereinigen wurden alle fünf zusätzlichen Vorschauen entfernt und anschliessend liefen alle 13 Smoke-Tests ohne Fehler oder Übersprünge.

Zaunpunkt-Abnahme vom 2026-07-23: Zuerst wurde `fencePoint_002_joint` eines Stallzauns einzeln verschoben und erfolgreich über `Update Fence Preview` übernommen. Im Folgetest wurden zwei innere Steuerpunkte vor dem Aktualisieren verschoben und anschliessend gemeinsam übernommen. Die Zaungeometrie wurde jeweils erfolgreich neu aufgebaut, während die `placeables.xml` unverändert blieb. Nach dem Schliessen und erneuten Öffnen des Toolkits waren die Zaun-Unterpunkte weiterhin im Tree vorhanden und `fencePoint_003_joint` konnte erneut ausgewählt werden. Das Toolkit-Fenster wurde mit `1270 × 1059` angefordert und exakt mit `1270 × 1059` initialisiert. Anschliessend liefen alle 14 Smoke-Tests ohne Fehler oder Übersprünge.

Fencepoint-Speicherabnahme vom 2026-07-23: Zwei zuvor verschobene und in der Vorschau aktualisierte Zaunpunkte wurden gemeinsam über `Save Selected Changes` in die reale `placeables.xml` geschrieben. Anschliessend bestanden alle 15 Smoke-Tests ohne Fehler oder Übersprünge. Der neue Test bestätigte die Backup-Erstellung, das gemeinsame Schreiben beider Segmentseiten für `newFence` und `husbandryFence`, unveränderte Metadaten sowie den sicheren Abbruch bei extern veränderten Ausgangskoordinaten.

Multi-Fence-Speicherabnahme vom 2026-07-25: Rohe Fencepoint-Bewegungen wurden ohne vorgängiges `Update Fence Preview` und unabhängig von der aktuellen Scenegraph-Auswahl direkt gespeichert. Zwei Läufe schrieben jeweils zwei Fencepoints aus zwei verschiedenen Zäunen mit einem gemeinsamen Fencepoint-Backup; Konsole und Status meldeten `0 placeable transform(s), 2 fence point(s)`. Der anschliessende Smoke-Test endete mit 17 bestandenen, 0 fehlgeschlagenen und 1 erwartungsgemäss übersprungenen Test. Im aktuellen GE-Log traten keine Lua-Fehler auf.

### T01: Leerer Preplaced-Append

- Vorbereitung: Toolkit öffnen und den Smoke-Test mit der isolierten Testkonfiguration starten.
- Aktion: Der Test ruft den atomaren Preplaced-Append mit einer leeren Eintragsliste auf.
- Erwartung: Der Aufruf meldet null ergänzte Einträge und führt kein XML-I/O aus.
- Ergebnis: bestanden.

### T02: Veralteter Map-Save-Hook entfernt

- Vorbereitung: Toolkit öffnen und den Smoke-Test starten.
- Aktion: Der Test kontrolliert den Toolkit-Zustand und dessen Methodenauflösung.
- Erwartung: Pending-ID-Queue, zugehöriger Save-Listener, Map-Save-Callback und alte Save-Methode sind nicht vorhanden.
- Ergebnis: bestanden.

### T03: Gleich benannte Preplaced-Nodes

- Vorbereitung: Zwei echte Preplaced-Nodes mit demselben Node-Namen und ohne `uniqueId` anlegen.
- Aktion: Validierung ausführen und beiden Nodes eine ID zuweisen.
- Erwartung: Beide IDs unterscheiden sich; XML- und Scenegraph-IDs werden bei der Erzeugung berücksichtigt.
- Ergebnis: bestanden.

### T04: Vollständige Cache-Klassifikation

- Vorbereitung: Test-XML mit mindestens einem `$data`-, `$mapdir$`-/relativen, `$moddir$`- und `isPreplaced="true"`-Eintrag bereitstellen.
- Aktion: Toolkit öffnen oder die XML neu auswählen.
- Erwartung: `placeablesCache` enthält jeden XML-Eintrag genau einmal. `sourceType` ist `basegame`, `map` oder `mod`; der Preplaced-Eintrag besitzt zusätzlich `isPreplaced=true`. Fehlende und doppelte IDs erscheinen in `validationIssues`.
- Ergebnis: bestanden.

## Phase-2-Smoke-Test

### T05: Temporärer Preview-Lifecycle

- Vorbereitung: Es darf kein vorhandener Root `ModPlaceableToolkit_Temporary` existieren; andernfalls wird der Test zum Schutz vorhandener Vorschauen übersprungen.
- Aktion: Der Test-Runner erstellt eine isolierte Mod-Vorschau und einen echten `preplaced_*`-Sentinel, prüft Root, Gruppen, Präfix, User-Attribute und Preview-Index und führt anschließend Clear aus.
- Erwartung: Genau eine temporäre Vorschau wird entfernt. Der temporäre Root verschwindet vollständig, während der echte `preplaced_*`-Sentinel erhalten bleibt.
- Ergebnis: bestanden.

## Phase-3-Smoke-Tests

### T06: Pfadauflösungsstrategien

- Aktion: Der Test-Runner erzeugt isolierte Dateien für absolute, `$mapdir$`-, `$moddir$`- und relative Pfade und prüft zusätzlich einen realen `$dataS`-Pfad.
- Erwartung: Alle fünf Pfadklassen werden auf existierende Dateien aufgelöst. Ein fehlender Pfad liefert eine vollständige Kandidatenliste und Diagnose.
- Ergebnis: bestanden.

### T07: Parent-Placeable und deletedNodes

- Aktion: Der Test-Runner erzeugt Parent-, Child- und zyklische Placeable-XMLs. Das Child erbt die Parent-I3D und injiziert einen `deletedNodes`-Pfad. Dieser wird zusätzlich an einem temporären Node ausgeführt.
- Erwartung: Parent-I3D und Löschpfad werden korrekt geerbt, der Ziel-Node wird gelöscht und der Parent-Zyklus kontrolliert abgewiesen.
- Ergebnis: bestanden.

## Phase-4-Smoke-Test

### T08: UI-Modell, Quellenfilter und Status

- Aktion: Der Test-Runner erzeugt vier synthetische Basegame-, Map- und Mod-Einträge und baut daraus das Phase-4-UI-Modell auf.
- Erwartung: `All`, `Basegame`, `Map` und beide Mod-Filter sind vorhanden. Filter, Fehler-/Warnstatus und Statuszusammenfassung liefern konsistente Werte.
- Ergebnis: bestanden.

### T09: Runtime-Schlüssel und Preplaced-Erkennung

- Aktion: Der Test-Runner prüft einen Cache-Eintrag ohne `uniqueId` und erzeugt einen echten Preplaced-Node, der nur über seinen XML-Dateinamen zugeordnet werden kann.
- Erwartung: Der Eintrag besitzt einen eindeutigen Runtime-Schlüssel. Der vorhandene Preplaced-Node gilt als geladen und wird nicht als temporäre Vorschau dupliziert.
- Ergebnis: bestanden.

## Phase-5-Smoke-Test

### T10: Read-only Validation und XML-Sicherheit

- Aktion: Der Test-Runner validiert einen synthetischen Eintrag ohne ID und Preview, erstellt ein XML-Backup und synchronisiert einen vorhandenen Eintrag mit geänderten Transformwerten.
- Erwartung: Der Scan meldet `MISSING_UNIQUE_ID` und `MISSING_PREVIEW`, ohne Daten zu verändern. Das Backup existiert; normaler Sync ändert nur `position` und `rotation`, während Metadaten unverändert bleiben.
- Ergebnis: bestanden.

## Manuelle Release-Tests

Die ausführliche, abharkbare Fassung mit Platz für Bemerkungen befindet sich in `docs/Planning/ModPlaceableToolkit/ManualTestChecklist.md`.

### T12: Preview-Root wird nicht in der Map-I3D gespeichert

- Aktion: Temporäre Vorschauen laden, Map-I3D speichern und nach einem Neustart des GIANTS Editors erneut öffnen.
- Erwartung: `ModPlaceableToolkit_Temporary` ist nicht Bestandteil der gespeicherten Map-I3D.
- Ergebnis: bestanden am 2026-07-20.

Hinweis zur Nummerierung: Ein früher möglicherweise vorgesehener ZIP-Extraktionstest entfällt, da ZIP-Unterstützung nicht mehr zum Funktionsumfang gehört. Der Debug-Listener-Test wird deshalb als T15 geführt.

### T15: Debug-Listener bei Clear und Close entfernen

- Aktion: Debug Draw aktivieren, alle Vorschauen clearen, neue Vorschauen laden, Debug Draw erneut aktivieren und das Toolkit schliessen.
- Erwartung: Normale und echte Preplaced-Gebäude besitzen passende OBBs mit Placeable-Namen, Zäune verwenden die terrainadaptive cyan-blaue Segmentumrandung und Zäune/RiceFields erzeugen keine Linie vom Kartenursprung. Nach Clear und Close bleiben keine Debug-Elemente sichtbar und beim erneuten Öffnen ist höchstens der bewusst aktivierte Listener vorhanden.
- Ergebnis: am 2026-07-29 vollständig bestanden; OBB-Abgrenzung, Label-Hintergrund mit 80 Prozent Deckkraft und warnungsfreier Overlay-Lifecycle wurden im Nachtest bestätigt.

### T29: Jump to bewegt nur die Kamera

- Aktion: Ein Toolkit-Objekt auswählen, `Jump to` aktivieren und danach Placeables, Gates und Fencepoints mit aktivem beziehungsweise inaktivem `Jump Fence Points` auswählen.
- Erwartung: Das Aktivieren von `Jump to` bewegt die Kamera sofort zur aktuellen Auswahl. Danach bewegt die Kamera nur die aktive Objekt-Checkbox; `Jump Fence Points` kann Fencepoints und Gates gemeinsam ausschliessen. Scenegraph-Auswahl und bidirektionale Auswahlsynchronisierung bleiben in allen Zuständen unverändert.
- Ergebnis: am 2026-07-29 vollständig bestanden.
- Erweiterung um sofortigen Sprung und separaten Fencepoint-Schalter: reale GE-Nachprüfung in T61 offen.

### T62: Reihenfolgeunabhängige Zauntopologie

- Vorbereitung: Toolkit beziehungsweise GIANTS Editor nach der Lua-Änderung vollständig neu starten und auf der Mindenerwald den MeadowFence `placeable:13` laden.
- Aktion: Prüfen, dass die zuvor als `fencePoint_320_locked` und `fencePoint_416_locked` angezeigten räumlichen Verbindungen als editierbare Joints erscheinen; ihre Punktnummer darf sich durch die topologische Cache-Reihenfolge ändern. Einen solchen Joint verschieben und speichern sowie Einfügen und Löschen an einem nicht direkt benachbarten XML-Segmentpaar prüfen.
- Erwartung: Zusammenhängende Segmente bilden unabhängig von ihrer XML-Reihenfolge einen gemeinsamen Joint. Grosse räumliche Lücken bleiben getrennte Start-/Endpunkte. Die Aktionen ändern nur die adressierten Segmentseiten beziehungsweise Segmente und sortieren die XML nicht um; Vorschau, Toolkit-Unterbaum und Auswahl werden partiell aktualisiert.
- Ergebnis: am 2026-08-09 vollständig bestanden.

### T63: Stallzaun-Kontrollpunkte auf Terrainhöhe

- Vorbereitung: Toolkit beziehungsweise GIANTS Editor nach der Lua-Änderung vollständig neu starten und auf der Mindenerwald einen Stall laden, dessen rohe Zaun-Y-Koordinate sichtbar von der Terrainhöhe abweicht.
- Aktion: Den internen Stallzaun-Root, den ersten Nicht-Gate-Kontrollpunkt und dessen sichtbaren Pfosten vergleichen. Danach ohne Bewegung nach geänderten Zaunpunkten suchen, den Punkt kontrolliert verschieben und die Änderung speichern. Zusätzlich den Stall als Ganzes verschieben und den Stallzaun speichern. Abschliessend ein Gate um einen seiner unveränderten Endpunkte drehen und speichern.
- Erwartung: Root, Kontrollpunkt und sichtbarer Pfosten liegen gemeinsam auf Terrainhöhe. Die reine Vorschauprojektion erzeugt keine ungespeicherte XML-Änderung. Punkt- und Stallbewegungen behalten ihren vollständigen räumlichen Versatz und werden weiterhin atomar gespeichert. Eine Gate-Drehung mit positionsgleichem Drehpunkt speichert den bewegten Partner bei unveränderter Torbreite; normale Zäune verhalten sich unverändert.
- Ergebnis: am 2026-08-09 vollständig bestanden.

### T64: Gesperrte Zaun-Transforms automatisch zurücksetzen

- Aktion: Nacheinander die Breite eines Gates verändern, einen Gate-Endpunkt einzeln verziehen, Gate und normalen Zaun skalieren, Gate beziehungsweise Zaun um X/Z neigen sowie einen Zaun mit ungültiger Segmentkette als Ganzes verschieben. Dazwischen jeweils eine gültige Translation oder Y-Rotation mit einem ungültigen Transformanteil kombinieren.
- Erwartung: Jeder gesperrte Transformanteil wird unmittelbar auf den letzten gültigen Vorschauzustand zurückgesetzt. Eine ungültige Gate-Breite stellt Gate-Root und beide Endpunkte wieder her und beendet `Update Fence Preview` danach nicht als fehlgeschlagen; eine unzulässige Ganzzaunbewegung bei ungültiger Segmentkette stellt den vollständigen Root-Transform wieder her. Bei isolierter Skalierung oder X-/Z-Neigung bleiben gültige Translation und Y-Rotation erhalten. Gesperrte Stallzaun-Roots und Kontrollpunkte verhalten sich weiterhin gleich.
- Ergebnis: am 2026-08-09 vollständig bestanden.

### T65: Stallzaun-Reset ohne falsche Punktänderungen

- Vorbereitung: Toolkit beziehungsweise GIANTS Editor nach der Lua-Änderung vollständig neu starten und auf der Mindenerwald einen Stallzaun mit vielen Kontrollpunkten laden.
- Aktion: Nur den internen Stallzaun-Root verschieben oder um Y drehen und `Update Fence Preview` ausführen. Danach ohne weitere Änderung `Clear All Previews` ausführen.
- Erwartung: Der gesperrte Root-Transform wird exakt zurückgesetzt. `Update Fence Preview` übernimmt keine Kontrollpunkte als verschoben und `Clear All Previews` entfernt die Vorschauen direkt, ohne nach dem Speichern der Stallzaunpunkte zu fragen.
- Ergebnis: am 2026-08-09 erfolgreich bestanden.

### T66: Fortschrittsdialog beim initialen Vorschau-Laden

- Vorbereitung: Toolkit beziehungsweise GIANTS Editor vollständig neu starten und die Mindenerwald mit ihren ungefähr 400 Placeable-Einträgen öffnen.
- Aktion: Das Toolkit starten und den vollständigen initialen Ladevorgang beobachten. Währenddessen Hauptfenster, Fortschrittsfenster, Fortschrittstext und Editor-Reaktion prüfen. Nach Abschluss den Toolkit-Tree und mehrere normale Placeables, Zäune sowie Stallzäune kontrollieren. Anschliessend den vollständigen Smoke-Test ausführen.
- Erwartung: Das Hauptfenster erscheint vor dem Vorschau-Laden. Darüber zeigt ein Fortschrittsdialog nacheinander Placeable-Vorschauen, dynamische Teile und Stallzäune mit fortlaufendem Zähler und Prozentwert. Der Editor aktualisiert die Fenster zwischen den Ladepaketen. Nach 100 Prozent schliesst der Dialog selbständig; Tree, Vorschauen und Ladezusammenfassung entsprechen dem bisherigen synchronen Ergebnis.
- Ergebnis: am 2026-08-09 vollständig bestanden. Hauptfenster und Fortschrittsdialog wurden korrekt angezeigt; 375 Placeables, 8 Stallzäune und 137 dynamische Teile luden ohne Fehler. Der bereinigte Smoke-Test bestand anschliessend mit `36 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

### T67: Warnungen erst nach dem initialen Vorschau-Laden

- Vorbereitung: Toolkit beziehungsweise GIANTS Editor vollständig neu starten und die BigFarmOnZielonka öffnen.
- Aktion: Das Toolkit starten und die Konsole vom Aufbau des Hauptfensters bis zum Abschluss des Hintergrund-Ladevorgangs beobachten.
- Erwartung: Während des laufenden Hintergrund-Ladens erscheinen keine vorzeitigen `MISSING_PREVIEW`-Warnungen für Objekte, die durch denselben Vorgang noch geladen werden. Erst nach dessen Abschluss werden echte weiterhin ungelöste Validierungsprobleme ausgegeben. Ladefortschritt, Toolkit-Tree und abschliessende Ladezusammenfassung bleiben unverändert.
- Ergebnis: am 2026-08-09 auf der BigFarmOnZielonka erfolgreich bestanden; während des Ladens erschienen keine falschen Warnungen mehr.
