# Manuelle Testcheckliste – ModPlaceableToolkit

Diese Datei enthält nur neue oder weiterhin offene manuelle GE-Prüfungen. Die abgeschlossene Historie T01–T76 liegt unter [Archive/ManualTestChecklist_T01-T76.md](Archive/ManualTestChecklist_T01-T76.md). Neue T-Nummern werden fortlaufend vergeben und nicht wiederverwendet.

## T77 – Map-Stall als Preplaced Placeable konvertieren

Status: [ ] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Eine Arbeitskopie einer Map mit einem map-eigenen Stall und `husbandryFence` verwenden.
- Map-I3D und `placeables.xml` als Diff-Ausgangspunkt sichern.

Prüfschritte:

- [ ] Den Map-Stall im Toolkit auswählen und `Convert Placeable` bestätigen.
- [ ] Prüfen, dass der Scenegraph-Node eine map-relative `xmlFilename` besitzt.
- [ ] Prüfen, dass `husbandryFence` und sämtliche übrigen Subelemente und Werte unverändert erhalten bleiben.
- [ ] Stallgebäude und Stallzaun vor und nach der Konvertierung auf deckungsgleiche Position und Rotation vergleichen.
- [ ] Backup und XML-Diff prüfen; nur die erwartete Preplaced-Konvertierung darf enthalten sein.
- [ ] `Save Selected Changes`, `Validate Data`, `Reload XML Data`, Map-Save und einen vollständigen GE-Neustart ausführen.
- [ ] Prüfen, dass Stall und Stallzaun danach eindeutig zugeordnet und nicht als zusätzliche temporäre Vorschau dupliziert werden.
- [ ] Vollständigen Smoke-Test und relevanten GE-Logabschnitt prüfen.

Erwartetes Ergebnis:

- Map-relative Quelle, Stall-Metadaten und Stallzaun bleiben vollständig erhalten.
- Es entstehen keine neuen Lua-, XML-, Lade- oder Zuordnungsfehler.

Bemerkungen:

________________________________________________________________________________

## T78 – Testkarte B-Restprüfungen

Status: [ ] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Testkarte B mit dem konfigurierten Ordner der entpackten Abhängigkeiten öffnen.
- Toolkit vollständig neu starten und den initialen Ladevorgang abschliessen lassen.

Prüfschritte:

- [ ] Einen normalen zusammenhängenden Joint verschieben.
- [ ] Die automatische Vorschau beobachten und bei Bedarf `Update Fence Preview` als Kontrollpfad ausführen.
- [ ] Die Bewegung wieder vollständig zurücksetzen und prüfen, dass kein anderer Zaunabschnitt verändert wurde.
- [ ] Je einen XML-Eintrag ohne `boughtWithFarmlandOverwrite`, mit `boughtWithFarmlandOverwrite="false"` und mit `boughtWithFarmlandOverwrite="true"` auswählen.
- [ ] Im Scenegraph prüfen: Attribut fehlt, ist explizit `false` beziehungsweise explizit `true`.
- [ ] `Reload XML Data` und `Validate Data` ausführen; die drei Zustände bleiben unverändert und es entstehen keine falschen Metadatenänderungen.
- [ ] Vollständigen Smoke-Test und relevanten GE-Logabschnitt prüfen.

Erwartetes Ergebnis:

- Der normale Joint behält das bestehende Vorschau-, Rücksetz- und Speicherverhalten.
- Die drei optionalen Boolean-Zustände werden verlustfrei unterschieden.
- Es entstehen keine neuen Lua-, XML- oder Preview-Fehler.

Bemerkungen:

________________________________________________________________________________

## Abschluss

- Gesamtergebnis: [ ] freigegeben  [ ] Nacharbeit erforderlich
- Offene Fehler/Tickets:
- Nächste T-Nummer: T79
- Unterschrift/Datum: __________________________________________________________
