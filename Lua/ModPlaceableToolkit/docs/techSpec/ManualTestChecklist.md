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

## T79 – Zwei passende Fence-Placeables zusammenführen

Status: [ ] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Zwei getrennte normale Fence-Placeables mit derselben Fence-XML und jeweils mindestens einer offenen Zaunserie anlegen; einer der Einträge muss deutlich mehr Segmente und mindestens ein Gate besitzen.
- XML-Einträge, `uniqueId`-Werte, Segmentreihenfolge und Git-Diff als Ausgangsstand sichern.
- Für einen zweiten Negativfall ein anderes Zaun-Design sowie eine mehrdeutige Randpunktkonstellation bereithalten.

Prüfschritte:

- [x] Den Endpunkt des ersten Placeables horizontal auf höchstens `0,5 m` an den eindeutigen Startpunkt des zweiten Placeables bewegen.
- [x] Prüfen, dass die automatische Vorschau exakt auf den gerichteten Gegenpunkt einrastet, ohne bereits XML zu schreiben.
- [x] `Save Selected Changes` ausführen und prüfen, dass das Placeable mit mehr Segmenten seine `uniqueId` und Root-Metadaten behält, unabhängig davon, ob es auf der `end`- oder `start`-Seite liegt.
- [x] Prüfen, dass sämtliche Segmente des kleineren Placeables vollständig und in ihrer bisherigen Reihenfolge vorangestellt oder angehängt wurden; unbekannte Segmentattribute und Subelemente müssen erhalten bleiben.
- [ ] Den Gleichstand separat prüfen: zuerst muss die höhere Gate-Anzahl entscheiden, bei ebenfalls gleicher Gate-Anzahl die `end`-Seite.
- [x] Prüfen, dass der Quell-Placeable-Eintrag und seine Preview entfernt wurden und nur die neu aufgebaute gemeinsame Fence-Preview verbleibt.
- [x] Prüfen, dass der neue gemeinsame Joint sowie ein zuvor ausgewählter Quell-Fencepoint oder Quell-Zaunabschnitt im Scenegraph und Toolkit-Tree sinnvoll wieder ausgewählt werden.
- [ ] Den Vorgang mit `Save All Changes` ohne weitere offene Transform-, Metadaten- oder fremde Fence-Änderungen wiederholen.
- [ ] Prüfen, dass andere Zaun-Designs, `start/start`, `end/end`, mehrere Kandidaten und eine unberührte vorhandene Lücke nicht zusammengeführt werden.
- [ ] Einen zulässigen Gate-Serienrand sowie ein isoliertes oder überlagertes Einsegment-Gate prüfen; nur der bereits freigegebene Serienrand darf teilnehmen.
- [ ] Backup und XML-Diff prüfen, `Reload XML Data`, `Validate Data`, Map-Save und einen vollständigen GE-Neustart ausführen.
- [x] Vollständigen Smoke-Test und relevanten GE-Logabschnitt prüfen.

Erwartetes Ergebnis:

- Aus zwei passenden normalen Fence-Placeables entsteht atomar ein Placeable mit allen Segmenten und genau einer dauerhaften `end -> start`-Verbindung.
- Das grössere beziehungsweise bei Gleichstand gate-reichere Ziel-Placeable bleibt unverändert identifizierbar; das kleinere Quell-Placeable verschwindet vollständig.
- Unbeteiligte Placeables, Vorschauen, Segmente, Metadaten und Dependencies bleiben unverändert.

Bemerkungen:

Teilabnahme vom 2026-08-27: Ein realer `Save Selected Changes`-Fall führte nach vollständigem GE-Neustart sechs und ein Segment zu sieben Segmenten zusammen. Ziel-`uniqueId` und Root-Metadaten blieben erhalten, der Quell-Eintrag verschwand, die gemeinsame Preview wurde neu aufgebaut und die Auswahl auf den neuen Joint wiederhergestellt. Der vollständige Smoke-Test endete mit `42 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Gleichstand, `Save All Changes`, Negativ- und Gate-Randfälle sowie Reload, Validierung, Map-Save und Rollback bleiben offen.

________________________________________________________________________________

## Abschluss

- Gesamtergebnis: [ ] freigegeben  [ ] Nacharbeit erforderlich
- Offene Fehler/Tickets:
- Nächste T-Nummer: T80
- Unterschrift/Datum: __________________________________________________________
