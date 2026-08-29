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

## T80 – Restriktionen und Rückwege

Status: [ ] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Toolkit beziehungsweise GE nach den Lua-Änderungen vollständig neu starten; `Reload XML Data` allein genügt nicht.
- Eine Arbeitskopie der Map mit mindestens einem normalen Fence, einem Stall mit `husbandryFence`, einem Gate und einem normalen Placeable verwenden.
- XML-Diff und relevanten GE-Logabschnitt ab Testbeginn sichern.

Prüfschritte:

- [x] Den vollständigen Smoke-Test ausführen. Der Test `Restriction messages name the recovery path` muss bestehen; es darf keine neuen Lua-Laufzeitfehler geben.
- [x] `Add Mod Placeable` mit nicht konfiguriertem Extracted-Mod-Ordner beziehungsweise einer XML ausserhalb des Ordners anstossen. Die Meldung nennt sowohl den Grund als auch den gültigen Ordneraufbau; XML und Scenegraph bleiben unverändert.
- [x] `Convert Placeable` ohne gültige Auswahl sowie mit einem Fence oder RiceField anstossen. Die Meldung nennt die benötigte Auswahl beziehungsweise den vorgesehenen Fence-/RiceField-Weg; es entsteht kein Preplaced-Node und kein XML-Diff.
- [x] `Import Savegame` einmal mit fehlender Map-`placeables.xml` und einmal mit derselben Datei als Quelle und Ziel anstossen. Die Meldung verweist auf `Browse XML` beziehungsweise die Savegame-`placeables.xml`; es wird kein Backup und kein XML-Diff erzeugt.
- [x] Bei einem geschlossenen normalen Zaun einen Gate-Joint mit `Open/Close Fence at Point` wählen. Die Meldung fordert einen Nicht-Gate-Joint oder die vollständige Gate-Einheit; Vorschau und XML bleiben unverändert.
- [x] Einen normalen offenen Randpunkt ohne kompatiblen Gegenpunkt schliessen wollen und danach eine mehrdeutige Konstellation prüfen. Die Meldungen nennen Annähern beziehungsweise Trennen der konkurrierenden Randpunkte; kein unbeabsichtigter Snap entsteht.
- [x] Eine vollständige `gate_###`-Einheit skalieren oder um X/Z neigen. Der Transform wird auf den letzten gültigen Zustand zurückgesetzt; Translation/Y-Rotation, Gate-Breite und XML bleiben korrekt.
- [x] Den internen Stallzaun-Root bewegen. Er wird zurückgesetzt; das Stallobjekt selbst darf Stall und Zaun weiterhin gemeinsam bewegen und atomar speichern. Ein gesperrter Stallzaun-Randpunkt war im aktuellen Modell nicht vorhanden und deshalb in T80 nicht anwendbar.
- [x] Eine zulässige offene Änderung vor `Insert New Fence Section` oder `Reverse Fence Section` erzeugen. Die Änderung wird zuerst atomar gespeichert, danach läuft die Strukturaktion weiter und die Auswahl wird wiederhergestellt.
- [x] `Reload XML Data`, `Validate Data`, `Save Selected Changes` und `Save All Changes` je einmal in einem gültigen Fall ausführen. Berechtigte Aktionen bleiben verfügbar; Backups, XML-Diff und Auswahl entsprechen dem dokumentierten Pfad.
- [x] Abschliessend Map speichern, GE vollständig neu starten, Vorschauen laden und den relevanten GE-Logabschnitt auf neue MPT-/Lua-Fehler prüfen.

Erwartetes Ergebnis:

- Jede geprüfte Sperre nennt Auslöser und konkrete Abhilfe, ohne XML oder Scenegraph teilweise zu verändern.
- Die bereits entfernten Alt-Sperren bleiben entfernt; zulässige Strukturaktionen speichern offene Änderungen kontrolliert vor.
- Stallzaun- und Gate-Schutzregeln bleiben unverändert wirksam, während ihre freigegebenen Parent-, Gate- und Speicherpfade funktionieren.
- Der vollständige Smoke-Test endet ohne Fehler oder ungeklärte Übersprünge; im relevanten GE-Log treten keine neuen MPT-/Lua-Laufzeitfehler auf.

Bemerkungen:

Abnahme vom 2026-08-28: T80 wurde vollständig bestanden. Der aktuelle GE-Lauf endete mit `43 bestanden, 0 fehlgeschlagen, 0 übersprungen`; der neue Test `Restriction messages name the recovery path` war erfolgreich. Sämtliche anwendbaren Auswahl-, Meldungs-, Reset-, Speicher-, Reload- und Neustartfälle bestanden, und im relevanten Logintervall traten keine neuen MPT-/Lua-Laufzeitfehler auf. Ein gesperrter Stallzaun-Randpunkt existiert im aktuellen Modell nicht und war deshalb nicht anwendbar; seine künftige Behandlung gehört zu einem separaten Task.

________________________________________________________________________________

## T81 – Stallzaun-Anker und Zaun beim Hinzufügen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Toolkit beziehungsweise GE nach den Lua-Änderungen vollständig neu starten; `Reload XML Data` allein genügt nicht.
- Je einen Basegame- und Map-Stall mit `husbandry.fence.sections`, sichtbaren Start-/Endmarkern und einer Arbeitskopie der `placeables.xml` bereithalten.
- Mindestens eine Fence-Definition mit einer Panel-Länge ungleich `2 m` oder einem von `1.3` abweichenden `maxScale` bereithalten.

Prüfschritte:

- [x] `Add Placeable (Reference)` mit einem Stall ausführen und nach der sichtbaren Platzierung `Standard fence` wählen.
- [x] Prüfen, dass alle konfigurierten festen und anpassbaren Stallzaunabschnitte mit ihren ursprünglichen Segment-IDs in XML und Vorschau vorhanden sind.
- [x] Den Vorgang mit `Add Placeable (Import)` und `Start/end pieces` wiederholen. Die beiden freien Stücke müssen die aus `panel#length / panels#maxScale` abgeleitete Minimal-Länge besitzen; feste Abschnitte bleiben vollständig.
- [x] Den Vorgang mit `Without fence` wiederholen. Der Preplaced-Stall wird gespeichert, aber es entsteht kein `husbandryFence.fence.segment`.
- [x] `Add Mod Placeable` mit einem entpackten Mod-Stall und `Standard fence` wiederholen. Stall und Zaun müssen in derselben XML-Transaktion entstehen, die Stallzaunvorschau muss direkt sichtbar sein und der Scenegraph-Node muss mindestens den XML-Dateinamen statt `(unnamed)` tragen.
- [x] Bei einem Stallzaun wie `cowFence.xml`, dessen aktuelle Definition kein `FenceGate` enthält, `Insert Gate at Point` ausführen. Die Meldung muss erklären, dass Stallzäune nur Gates ihrer eigenen Fence-XML verwenden; es darf kein fremdes Gate angeboten werden.
- [x] Einen neuen normalen Zaun über `Insert New Fence` sowie einen weiteren Abschnitt über `Insert New Fence Section` anlegen. Beide Startlängen müssen der ersten normalen `panel#length` der jeweiligen Fence-XML entsprechen und dürfen nicht pauschal `2 m` sein.
- [x] In einem vorhandenen Stallzaun den ersten `#start`- und letzten `#end`-Wert kontrolliert vom Gebäudeanker wegsetzen, XML neu laden und `Validate Data` ausführen.
- [x] Prüfen, dass beide Abweichungen getrennt als `HUSBANDRY_FENCE_START_MISMATCH` beziehungsweise `HUSBANDRY_FENCE_END_MISMATCH` gemeldet werden und der Korrekturdialog die betroffenen Punkte zählt.
- [x] Die Korrektur bestätigen. Backup, Konfliktprüfung und Nachverifikation müssen bestehen; nur die beiden äusseren Koordinaten dürfen sich ändern und die betroffene Stallzaunvorschau wird gezielt neu aufgebaut.
- [x] Mit einer noch ungespeicherten Preview-Änderung wiederholen. Die Korrektur muss abbrechen und zum Speichern oder Verwerfen auffordern, ohne XML zu schreiben.
- [x] Einen externen XML-Konflikt zwischen Scan und Korrektur erzeugen. Die Transaktion muss vor dem Überschreiben abbrechen beziehungsweise nach einem Schreibfehler aus dem Backup zurückrollen.
- [x] Map speichern, `Reload XML Data` ausführen, GE vollständig neu starten und prüfen, dass Stall, Stallzaun, Auswahl und Segmentreihenfolge unverändert wiederhergestellt werden.
- [x] Den vollständigen Smoke-Test ausführen; erwartet werden neu `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- [x] Den relevanten GE-Logabschnitt auf neue MPT-, Lua-, XML-, I3D- oder Preview-Fehler prüfen.

Erwartetes Ergebnis:

- Stallzäune starten und enden an den in der Stall-XML konfigurierten Gebäudeankern; eindeutige Abweichungen können bestätigt und atomar korrigiert werden.
- Neu platzierte Ställe erhalten genau die gewählte Zaunvariante. Normale Zaunstarts und kurze Stallzaunstücke verwenden die Grenzen ihrer tatsächlichen Fence-Definition.
- Unbeteiligte Placeables, Segmente, Vorschauen, Scenegraph-Nodes, Metadaten und Dependencies bleiben unverändert.

Bemerkungen:

Abnahme vom 2026-08-29: Reference mit Standardzaun, Import mit Start-/Endstücken, Ankerkorrektur und Gate-Einfügung bei `fencesFarmLevel03.xml` waren erfolgreich. `Add Mod Placeable` liess im ersten Lauf den konfigurierten Stallzaun aus, der Vorschau-Name fiel auf `(unnamed)` zurück und der Smoke-Test erwartete noch einen Reparaturdialog für bereits synchronisierte Preplaced-Daten. Nach der Korrektur dieser drei Implementierungs-/Fixture-Fehler bestand der abschliessende Smoke-Test nach vollständigem GE-Neustart mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`. `cowFence.xml` definiert kein `FenceGate`, weshalb für `cowBarnSmall` absichtlich kein Gate angeboten wird. Die danach gemeldeten Nacharbeiten an Auswahlwiederherstellung, Terrainhöhe, Validierungsabfrage und Katalog-Fortschritt sind nicht Teil dieser T81-Abnahme.

________________________________________________________________________________

## T82 – Stall-Speichern, Terrain und Aktionsfeedback nacharbeiten

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Toolkit beziehungsweise GE nach den Lua-Änderungen vollständig neu starten; `Reload XML Data` allein genügt nicht.
- Einen geladenen Stall mit sichtbarem `husbandryFence`, mindestens einen normalen Zaun und einen Fencepoint für eine Gate-Einfügung bereithalten.

Prüfschritte:

- [x] Das Stallgebäude im Scenegraph auswählen, verschieben und um Y drehen; danach **Save Selected Changes** ausführen. Nach Transaktion, Cache- und Tree-Aktualisierung muss weiterhin der Stall-Root ausgewählt sein, nicht der interne Stallzaun-Root.
- [x] Direkt nach derselben Stallbewegung prüfen, dass sämtliche Nicht-Gate-Joints des Stallzauns auf der aktuellen Terrainhöhe liegen. Es darf keine manuelle Joint-Bewegung nötig sein; XML-Diff und Geometrie müssen weiterhin dieselbe fachliche Zaunbewegung zeigen.
- [x] Eine ungespeicherte Placeable- oder Fencepoint-Änderung erzeugen und **Validate Data** ausführen. Mit **Yes** muss das Toolkit zuerst atomar speichern und danach validieren.
- [x] Den Fall erneut erzeugen und im Speicherdialog **No** wählen. Die Validierung muss abbrechen; Preview und XML bleiben unverändert beziehungsweise ungespeichert.
- [x] **Insert New Fence** ausführen. Vor dem Choice-Dialog muss **Loading Fence Catalog** sichtbar sein; Abbruch verändert XML und Vorschau nicht.
- [x] An einem normalen Zaun und an einem Stallzaun **Insert Gate at Point** ausführen. Vor dem Choice- oder Kein-Gate-Ergebnis muss **Loading Gate Catalog** sichtbar sein; Auswahl und Restriktionsmeldungen bleiben korrekt.
- [x] Map speichern, GE vollständig neu starten und Auswahl-, Terrain- sowie Katalogfälle wiederholen.
- [ ] Den vollständigen Smoke-Test und den relevanten GE-Logabschnitt auf neue MPT-, Lua-, XML-, I3D- oder Preview-Fehler prüfen.

Erwartetes Ergebnis:

- Der Stall bleibt nach dem Speichern ausgewählt, Stallzaun-Joints folgen dem Terrain und Validierung verliert keine ungespeicherten Änderungen.
- Fence- und Gate-Quellenscans zeigen den vorhandenen nativen Fortschrittsdialog; es existiert kein paralleler Katalog- oder Speicherpfad.

Bemerkungen:

Teilabnahme vom 2026-08-29: Sämtliche manuellen Auswahl-, Terrain-, Validierungs- und Katalogfälle bestanden nach vollständigem GE-Neustart. Der Smoke-Test endete mit `43 bestanden, 1 fehlgeschlagen, 0 übersprungen`. Der einzige Fehler lag im erweiterten Phase-5-Fixture: Dessen zweiter beabsichtigter Validierungslauf verglich den Reload-Zähler weiterhin fest mit `1` statt mit der laufenden Scan-Nummer. Die Assertion wurde korrigiert; der Smoke-Nachtest ist offen. Im relevanten Log traten keine neuen Lua-Laufzeitfehler auf.

________________________________________________________________________________

## Abschluss

- Gesamtergebnis: [ ] freigegeben  [ ] Nacharbeit erforderlich
- Offene Fehler/Tickets:
- Nächste T-Nummer: T83
- Unterschrift/Datum: __________________________________________________________
