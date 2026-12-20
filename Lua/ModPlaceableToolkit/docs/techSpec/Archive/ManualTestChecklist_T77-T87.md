# Manuelle GE-Abnahme T77–T87 – ModPlaceableToolkit 1.0.0

> Archivierte Release-Abnahme vom 19. Dezember 2026. Die Bemerkungen sind chronologisch. Die damals noch offenen T86-Auswahlfälle wurden in der abschliessenden T86-Abnahme als bestanden dokumentiert. Aktuelle Prüfaufträge stehen in der [aktiven Testcheckliste](../ManualTestChecklist.md).

## T77 – Map-Stall als Preplaced Placeable konvertieren

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Eine Arbeitskopie einer Map mit einem map-eigenen Stall und `husbandryFence` verwenden.
- Map-I3D und `placeables.xml` als Diff-Ausgangspunkt sichern.

Prüfschritte:

- [x] Den Map-Stall im Toolkit auswählen und `Convert Placeable` bestätigen.
- [x] Prüfen, dass der Scenegraph-Node eine map-relative `xmlFilename` besitzt.
- [x] Prüfen, dass `husbandryFence` und sämtliche übrigen Subelemente und Werte unverändert erhalten bleiben.
- [x] Stallgebäude und Stallzaun vor und nach der Konvertierung auf deckungsgleiche Position und Rotation vergleichen.
- [x] Backup und XML-Diff prüfen; nur die erwartete Preplaced-Konvertierung darf enthalten sein.
- [x] `Save Selected Changes`, `Validate Data`, `Reload XML Data`, Map-Save und einen vollständigen GE-Neustart ausführen.
- [x] Prüfen, dass Stall und Stallzaun danach eindeutig zugeordnet und nicht als zusätzliche temporäre Vorschau dupliziert werden.
- [x] Vollständigen Smoke-Test und relevanten GE-Logabschnitt prüfen.

Erwartetes Ergebnis:

- Map-relative Quelle, Stall-Metadaten und Stallzaun bleiben vollständig erhalten.
- Es entstehen keine neuen Lua-, XML-, Lade- oder Zuordnungsfehler.

Bemerkungen:

Abnahme vom 2026-12-19 in GIANTS Editor 10.0.14 auf einer Kopie der Testkarte A. Für `placeable:105` (`horseBarnSmall`) wurde die Stalldefinition als map-eigene Datei unter `placeables/t77HorseBarn/horseBarnSmall.xml` bereitgestellt. Konvertiert wurde über den regulären `Convert Placeable`-Dialog mit Quelle `map`.

- Das Transaktionsbackup stimmte bytegenau mit der vorbereiteten `placeables.xml` überein. Der XML-Diff änderte nur den ausgewählten Eintrag von insgesamt 112. Die Konvertierung setzte `isPreplaced="true"`, übernahm die bestehende ID-Identität in die Preplaced-ID und entfernte die bisherigen XML-Attribute für Quelle, Position und Rotation. `boughtWithFarmlandOverwrite`, `husbandry` und `husbandryFence` mit allen sieben Segmenten blieben unverändert.
- `Save Selected Changes` bestätigte den unveränderten XML- und Transformstand. `Reload XML Data` lud alle Vorschauen ohne Fehler. `Validate Data` ergab nach dem Entfernen der temporären Vorschauen `0 Fehler, 0 Warnungen`. Die gespeicherte I3D enthielt die map-relative `xmlFilename` und keine temporären Vorschauen.
- Nach dem vollständigen Neustart waren genau ein dauerhafter Stall und eine zugehörige Stallzaunvorschau vorhanden. Position und Ausrichtung des Stalls, des Zauns und aller acht Zaunkontrollpunkte stimmten innerhalb der Messgenauigkeit mit dem Ausgangsstand überein. Der vollständige Smoke-Test ohne vorhandene Vorschauen endete mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

________________________________________________________________________________

## T78 – Restprüfungen auf Testkarte B

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Testkarte B mit dem konfigurierten Ordner der entpackten Abhängigkeiten öffnen.
- Toolkit vollständig neu starten und den initialen Ladevorgang abschliessen lassen.

Prüfschritte:

- [x] Einen normalen zusammenhängenden Joint verschieben.
- [x] Die automatische Vorschau beobachten und bei Bedarf `Update Fence Preview` als Kontrollpfad ausführen.
- [x] Die Bewegung wieder vollständig zurücksetzen und prüfen, dass kein anderer Zaunabschnitt verändert wurde.
- [x] Je einen XML-Eintrag ohne `boughtWithFarmlandOverwrite`, mit `boughtWithFarmlandOverwrite="false"` und mit `boughtWithFarmlandOverwrite="true"` auswählen.
- [x] Im Scenegraph prüfen: Attribut fehlt, ist explizit `false` beziehungsweise explizit `true`.
- [x] `Reload XML Data` und `Validate Data` ausführen; die drei Zustände bleiben unverändert und es entstehen keine falschen Metadatenänderungen.
- [x] Vollständigen Smoke-Test und relevanten GE-Logabschnitt prüfen.

Erwartetes Ergebnis:

- Der normale Joint behält das bestehende Vorschau-, Rücksetz- und Speicherverhalten.
- Die drei optionalen Boolean-Zustände werden verlustfrei unterschieden.
- Es entstehen keine neuen Lua-, XML- oder Preview-Fehler.

Bemerkungen:

GE-Lauf vom 2026-12-19 mit GIANTS Editor 10.0.14 auf Testkarte B und dem eingerichteten Ordner der entpackten Mods.

- Das normale Gelenk `fencePoint_004_joint` von `placeable:375` (`fence13`) wurde auf der Welt-X-Achse um 0.800 m verschoben. Die automatische Vorschau aktualisierte nur die beiden verbundenen Segmente. Nach Rücksetzen stimmten alle 1’523 erfassten normalen und Stallzaunsegmente mit dem Ausgangsstand überein. Es blieben keine ungespeicherten Zaunänderungen.
- Die XML-Testkopie der Testkarte B enthielt genau eine fachliche Änderung, `boughtWithFarmlandOverwrite="false"` für `placeable:1`. Im Scenegraph ergaben `placeable:0`, `placeable:1` und `placeable:2` die Werte `true`, `false` und Attribut fehlt. Alle drei Zustände blieben nach XML-Reload und `Validate Data` erhalten. Das Toolkit erkannte in keiner der Prüfungen ungespeicherte Metadatenänderungen.
- Der Reload baute 387 Vorschauen auf. Wie beim ersten Laden scheiterte nur die Vorschau für den bereits verwaisten Preplaced-Eintrag `placeable:379` (Bauernkiosk). `Validate Data` meldete diesen Eintrag, vorhandene temporäre Vorschauen und 15 Stallzaunanker-Warnungen. Der Vergleich mit der Original-XML ergab dieselben Zuordnungs- und Ankerbefunde.
- Der GE-Smoke-Test lief auf der Original-XML ohne vorhandene temporäre Vorschauen mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Die Prüfsummen der Original-XML und der Testkopie blieben während der GE-Prüfung unverändert.

________________________________________________________________________________

## T79 – Zwei passende Fence-Placeables zusammenführen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Zwei getrennte normale Fence-Placeables mit derselben Fence-XML und jeweils mindestens einer offenen Zaunserie anlegen; einer der Einträge muss deutlich mehr Segmente und mindestens ein Gate besitzen.
- XML-Einträge, `uniqueId`-Werte, Segmentreihenfolge und Git-Diff als Ausgangsstand sichern.
- Für einen zweiten Negativfall ein anderes Zaun-Design sowie eine mehrdeutige Randpunktkonstellation bereithalten.

Prüfschritte:

- [x] Den Endpunkt des ersten Placeables horizontal auf höchstens `0,5 m` an den eindeutigen Startpunkt des zweiten Placeables bewegen.
- [x] Prüfen, dass die automatische Vorschau exakt auf den gerichteten Gegenpunkt einrastet, ohne bereits XML zu schreiben.
- [x] `Save Selected Changes` ausführen und prüfen, dass das Placeable mit mehr Segmenten seine `uniqueId` und Root-Metadaten behält, unabhängig davon, ob es auf der `end`- oder `start`-Seite liegt.
- [x] Prüfen, dass sämtliche Segmente des kleineren Placeables vollständig und in ihrer bisherigen Reihenfolge vorangestellt oder angehängt wurden; unbekannte Segmentattribute und Subelemente müssen erhalten bleiben.
- [x] Den Gleichstand separat prüfen: zuerst muss die höhere Gate-Anzahl entscheiden, bei ebenfalls gleicher Gate-Anzahl die `end`-Seite.
- [x] Prüfen, dass der Quell-Placeable-Eintrag und seine Preview entfernt wurden und nur die neu aufgebaute gemeinsame Fence-Preview verbleibt.
- [x] Prüfen, dass der neue gemeinsame Joint sowie ein zuvor ausgewählter Quell-Fencepoint oder Quell-Zaunabschnitt im Scenegraph und Toolkit-Tree sinnvoll wieder ausgewählt werden.
- [x] Den Vorgang mit `Save All Changes` ohne weitere offene Transform-, Metadaten- oder fremde Fence-Änderungen wiederholen.
- [x] Prüfen, dass andere Zaun-Designs, `start/start`, `end/end`, mehrere Kandidaten und eine unberührte vorhandene Lücke nicht zusammengeführt werden.
- [x] Einen zulässigen Gate-Serienrand sowie ein Einsegment-Gate prüfen. Das Einsegment-Gate darf mit einem normalen Fence-Placeable desselben Zaun-Designs zusammengeführt werden; Gate-Breite und Partnerpunkt bleiben starr. Ein anderes Design sowie ein enthaltenes beziehungsweise überlagertes Gate dürfen nicht teilnehmen.
- [x] Backup und XML-Diff prüfen, `Reload XML Data`, `Validate Data`, Map-Save und einen vollständigen GE-Neustart ausführen.
- [x] Vollständigen Smoke-Test und relevanten GE-Logabschnitt prüfen.

Erwartetes Ergebnis:

- Aus zwei passenden normalen Fence-Placeables entsteht atomar ein Placeable mit allen Segmenten und genau einer dauerhaften `end -> start`-Verbindung.
- Das grössere beziehungsweise bei Gleichstand gate-reichere Ziel-Placeable bleibt unverändert identifizierbar; das kleinere Quell-Placeable verschwindet vollständig.
- Unbeteiligte Placeables, Vorschauen, Segmente, Metadaten und Dependencies bleiben unverändert.

Bemerkungen:

Teilabnahme vom 2026-08-27: Ein realer `Save Selected Changes`-Fall führte nach vollständigem GE-Neustart sechs und ein Segment zu sieben Segmenten zusammen. Ziel-`uniqueId` und Root-Metadaten blieben erhalten, der Quell-Eintrag verschwand, die gemeinsame Preview wurde neu aufgebaut und die Auswahl auf den neuen Joint wiederhergestellt. Der vollständige Smoke-Test endete mit `42 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Gleichstand, `Save All Changes`, Negativ- und Gate-Randfälle sowie Reload, Validierung, Map-Save und Rollback bleiben offen.

Nachtest vom 2026-12-19 mit GIANTS Editor 10.0.14 auf Testkarte A. `Save All Changes` führte `fence02` von `placeable:102` und `placeable:103` zusammen (5 + 7 → 12 Segmente). Die `uniqueId` und Root-Attribute des grösseren Zielzauns blieben erhalten. Der Quell-Eintrag verschwand, die Segmente wurden in Reihenfolge übernommen und am Anschluss wieder deckungsgleich verbunden. Das Toolkit stellte die Auswahl als `gatePoint_006_joint` wieder her. Der XML-Vergleich zeigte keine Änderungen an unbeteiligten Einträgen. Der GE-Reload lud den Zielzaun mit zwölf Segmenten. Nach dem Leeren der temporären Vorschauen meldete `Validate Data` 0 Fehler und 0 Warnungen. Der GE-Smoke-Test bestand mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Am Ende des Testblocks wurde die Map-XML aus dem geprüften Ausgangsbackup wiederhergestellt und erneut geladen.

T79-Gegenproben vom 2026-12-19 in GIANTS Editor 10.0.14 auf Testkarte A. Beim Endpunktkontakt `end/end` zwischen `placeable:102` und `placeable:103` (beide `fence02`) lagen die Endpunkte im XML exakt übereinander. Das Speichern über den Toolkit-Schliessdialog liess beide Zaun-Placeables getrennt. Beim Kontakt `end/start` von `placeable:102` (`fence02`) zu `placeable:89` (`fencesFarmLevel03`) speicherte `Save All Changes` ebenfalls nur den verschobenen Endpunkt. In beiden Fällen meldete das GE-Log 0 Merges, und der XML-Vergleich bestätigte 112 Placeables sowie unveränderte Ziel- und Nebeneinträge. Die Ausgangs-XML wurde per Prüfsummenvergleich verifiziert und wiederhergestellt. Der anschliessende Reload lud 75 Vorschauen neu, behielt 49 vorhandene und meldete 0 fehlgeschlagene Ladevorgänge. Weitere Gegenproben stehen im folgenden Lauf.

Gezielter GE-Lauf vom 2026-12-19 in 10.0.14 mit Vorschauen auf Testkarte A und separaten XML-Testfällen. Jede Geometrie wurde im Scenegraph verschoben und über den gemeinsamen Speicherpfad von `Save All Changes` in einer eigenen Transaktion gespeichert. Der XML-Vergleich bestätigte für alle neun Läufe die erwarteten Backup-Prüfsummen und den Erhalt der unbeteiligten Einträge.

- Beide Gleichstände bestanden. Bei 2 + 2 Segmenten gewann zuerst der gate-reiche Zaun auf der `start`-Seite. Bei gleicher Gate-Anzahl blieb der Zaun auf der `end`-Seite erhalten. Die Ziel-ID, Root-Metadaten und Segmentmarkierungen blieben erhalten. Der Scenegraph wählte den jeweiligen neuen Joint.
- `start/start`, zwei Kandidaten in 0.05 m und 0.15 m Abstand, die unberührte Lücke von 0.20 m und das andersartige Gate blieben getrennt. Das vollständig enthaltene Gate blieb ebenfalls getrennt.
- Der zulässige Rand eines mehrsegmentigen Zauns mit Gate wurde beim Gate-Gleichstand korrekt verbunden. Das Einsegment-Gate wurde sowohl beim Verschieben des normalen Zaunendes als auch beim Verschieben des Gates korrekt übernommen. Das unbewegte Gate behielt seine Endpunkte. Beim bewegten Gate blieben die Breite von 2.000 m und die vollständige Gate-Auswahl erhalten.
- Fehlgeschlagen ist der Kontakt mit einem teilweise überlagerten Einsegment-Gate desselben Designs. Der gerade Zaun endete bei X = 210.000 m. Das Gate wurde von X = 209.000–211.000 m auf X = 209.650–211.650 m verschoben und überlappte damit noch 0.350 m. Der Speichervorgang führte die Placeables trotzdem zusammen, entfernte den normalen Zaun-Eintrag und verschob das Gate auf X = 210.000–212.000 m.

Für die Neustartprüfung wurde das verifizierte Vier-Segment-Ergebnis des Gate-Gleichstands in einer vollständigen Kopie der Testkarte A geladen. Nach I3D-Speicherung und vollständigem GE-Neustart lud das Toolkit den Zielzaun mit derselben ID und vier Segmenten ohne Quell-Eintrag. Mit dem konfigurierten Ordner der entpackten Mods meldete der Reload 76 neu geladene und 49 vorhandene Vorschauen bei 0 fehlgeschlagenen Ladevorgängen. Nach dem Entfernen der temporären Vorschauen meldete `Validate Data` 0 Fehler und 0 Warnungen.

Nachtest nach der Korrektur vom 2026-12-19 in einem frischen GIANTS Editor 10.0.14 auf Testkarte A mit separaten XML-Testkopien. Die Prüfung vergleicht die Gate- und Zaungeometrie vor dem Einrasten.

- Der ursprüngliche Fall mit 0.350 m Überlappung bestand. Die Vorschau behielt das verschobene `GATE_2m` bei X = 209.650–211.650 m. `Save All Changes` speicherte nur dessen beiden Endpunkte. Nach dem Reload waren beide Placeables mit ihren ursprünglichen IDs vorhanden.
- Die Gegenprobe mit verschobenem Zaunende bei X = 209.350 m und festem Gate bei X = 209.000–211.000 m bestand mit `Save Selected Changes`. Nur der Zaunendpunkt änderte sich. Beide Placeables blieben auch nach dem Reload getrennt.
- Bei 0.200 m Abstand ohne Überlappung rastete das bewegte Einsegment-Gate am normalen Zaun ein. `Save All Changes` führte die Placeables zusammen. Die Ziel-ID, die drei Segmente und die Gate-Breite von 2.000 m blieben nach dem Reload erhalten. Die Auswahl direkt nach dem Speichern lag auf der vollständigen Einheit `gate_003`.
- Die drei Backup-Prüfsummen entsprachen dem jeweiligen Ausgangsstand. Die XML-Vergleiche bestätigten unveränderte unbeteiligte Einträge. Der vollständige GE-Smoke-Test mit dem erweiterten Regressionstest endete mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

________________________________________________________________________________

## T80 – Restriktionen und Rückwege

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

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
- [x] Den vollständigen Smoke-Test und den relevanten GE-Logabschnitt auf neue MPT-, Lua-, XML-, I3D- oder Preview-Fehler prüfen.

Erwartetes Ergebnis:

- Der Stall bleibt nach dem Speichern ausgewählt, Stallzaun-Joints folgen dem Terrain und Validierung verliert keine ungespeicherten Änderungen.
- Fence- und Gate-Quellenscans zeigen den vorhandenen nativen Fortschrittsdialog; es existiert kein paralleler Katalog- oder Speicherpfad.

Bemerkungen:

Teilabnahme vom 2026-08-29: Sämtliche manuellen Auswahl-, Terrain-, Validierungs- und Katalogfälle bestanden nach vollständigem GE-Neustart. Der Smoke-Test endete mit `43 bestanden, 1 fehlgeschlagen, 0 übersprungen`. Der einzige Fehler lag im erweiterten Phase-5-Fixture: Dessen zweiter beabsichtigter Validierungslauf verglich den Reload-Zähler weiterhin fest mit `1` statt mit der laufenden Scan-Nummer. Die Assertion wurde korrigiert; der Smoke-Nachtest ist offen. Im relevanten Log traten keine neuen Lua-Laufzeitfehler auf.

Abschluss vom 2026-08-29: Der korrigierte vollständige Smoke-Nachtest bestand mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

________________________________________________________________________________

## T83 – Endpunkt-Auswahl und Segment-Einfügung am Gate

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Toolkit beziehungsweise GE nach den Lua-Änderungen vollständig neu starten; `Reload XML Data` allein genügt nicht.
- Einen normalen Zaun mit Gate am Anfang, einen mit Gate am Ende und ein isoliertes Gate bereithalten.

Prüfschritte:

- [x] **Insert New Fence** ausführen und einen Zaun wählen. Danach muss der Endpunkt des ersten Panels im Toolkit-Baum und Scenegraph ausgewählt sein; das Transform-Gizmo muss sofort eine Längenänderung erlauben.
- [x] An einem vorhandenen normalen Zaun **Insert New Fence Section** ausführen. Danach muss der Endpunkt des neuen unabhängigen Abschnitts ausgewählt sein, nicht dessen `fenceSeries_###`-Root.
- [x] Ein `gate_###` mit einem nachfolgenden normalen Panel auswählen und **Insert Segment at Point** ausführen. Das nachfolgende Panel muss am Mittelpunkt geteilt werden; Gate-Breite, Gate-Segment und übrige XML-Nutzdaten bleiben unverändert.
- [x] Den Fall mit einem Gate am Zaunende wiederholen. Wenn kein Panel folgt, muss das vorhergehende normale Panel geteilt werden.
- [x] Ein isoliertes Gate ohne angrenzendes normales Panel auswählen. Die Aktion muss verständlich abbrechen und darf weder XML noch Vorschau ändern.
- [x] Auswahl, Backup, XML-Diff und partielle Vorschauaktualisierung kontrollieren; danach Map speichern, GE vollständig neu starten und die bearbeiteten Zäune erneut prüfen.
- [x] Den vollständigen Smoke-Test ausführen und den relevanten GE-Logabschnitt auf neue MPT-, Lua-, XML-, I3D- oder Preview-Fehler prüfen.

Erwartetes Ergebnis:

- Neue Zäune und Abschnitte sind direkt am verlängerbaren Endpunkt ausgewählt.
- Bei Gate-Auswahl wird ausschliesslich ein angrenzendes normales Panel geteilt; das Gate selbst bleibt eine starre Einheit.

Bemerkungen:

Abnahme vom 2026-08-29: Sämtliche T83-Fälle bestanden; der vollständige Smoke-Test endete mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

________________________________________________________________________________

## T84 – Starres Gate beim Löschen eines äusseren Segments erhalten

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Toolkit beziehungsweise GE nach den Lua-Änderungen vollständig neu starten; `Reload XML Data` allein genügt nicht.
- Einen offenen normalen Zaun vorbereiten, bei dem direkt nach dem ersten normalen Segment ein Gate und danach ein weiteres normales Segment folgt.

Prüfschritte:

- [x] Den äusseren Startpunkt auswählen und **Delete Segment at Point** ausführen.
- [x] Prüfen, dass das erste normale Segment entfernt und das Gate mit beiden Punkten um dasselbe Delta zum bisherigen äusseren Start verschoben wird.
- [x] Prüfen, dass die Gate-Breite unverändert bleibt und das nachfolgende normale Segment weiterhin am zweiten Gate-Punkt beginnt.
- [x] Den gespiegelten Fall am Zaunende prüfen: Das vorhergehende Gate und dessen innere Verbindung müssen ebenfalls starr verschoben werden.
- [x] Einen normalen Randfall ohne Gate wiederholen; das bisherige Verlängerungsverhalten muss unverändert bleiben.
- [x] Backup, XML-Diff, partiellen Preview-Neuaufbau und Reload prüfen.
- [x] Nach der Löschung prüfen, dass die vollständige `gate_###`-Einheit und nicht `gatePoint_###` im Toolkit-Baum und Scenegraph ausgewählt ist.
- [x] Den vollständigen Smoke-Test ausführen und den relevanten GE-Logabschnitt auf neue MPT-, Lua-, XML-, I3D- oder Preview-Fehler prüfen.

Erwartetes Ergebnis:

- Das Gate bleibt nach der Randsegment-Löschung eine starre Einheit; beide Gate-Punkte und genau eine eindeutige innere Anschlussseite werden gemeinsam verschoben.
- Nach dem partiellen Preview-Neuaufbau ist die vollständige verbleibende `gate_###`-Einheit ausgewählt.
- Segment-IDs, Gate-Nutzdaten, übrige Zaunabschnitte und unbeteiligte XML bleiben unverändert.

Bemerkungen:

Ausgangsbefund vom 2026-08-29: Nach dem Löschen des Startpunkts sprang der erste Punkt des folgenden Gates korrekt an den bisherigen Zaunstart, der zweite Gate-Punkt und die innere Verbindung blieben jedoch an ihrer alten Position.

Nachtest vom 2026-08-29: Die starre Verschiebung und die übrigen manuellen Fälle funktionierten; der Smoke-Test bestand mit `44/0/0`. Offen blieb ausschliesslich die Auswahl, weil ein interner Gate-Punkt statt der vollständigen Gate-Einheit ausgewählt wurde.

Abschluss vom 2026-08-29: Nach der Auswahlkorrektur wurde die vollständige `gate_###`-Einheit korrekt ausgewählt. Sämtliche manuellen T84-Fälle und der vollständige Smoke-Test mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen` bestanden nach vollständigem GE-Neustart.

________________________________________________________________________________

## T85 – Lücke zwischen getrennten Doppel-Gates füllen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Toolkit beziehungsweise GE nach den Lua-Änderungen vollständig neu starten; `Reload XML Data` allein genügt nicht.
- Einen normalen Zaun mit zwei direkt gerichteten `end -> start` aufeinanderfolgenden Gates und mindestens einem normalen Panel desselben Zaun-Designs bereithalten.
- XML-Diff und relevanten GE-Logabschnitt ab Testbeginn sichern.

Prüfschritte:

- [x] Eines der beiden vollständigen `gate_###` auswählen und so verschieben, dass sich die beiden zuvor deckungsgleichen gate-lokalen Handles sichtbar trennen.
- [x] **Update Fence Preview** ausführen. Die Lücke zwischen den Gates muss durch genau ein normales Panel gefüllt werden; Gate-Breite und äussere Gate-/Panel-Verbindungen bleiben unverändert.
- [x] **Save Selected Changes** ausführen. Backup und XML-Diff prüfen: Die beiden Gate-Koordinaten ändern sich und genau ein neues normales `newFence.segment` wird am Ende der bestehenden Segmentliste ergänzt; bestehende Segmentindizes, Gate-IDs und unbekannte XML-Nutzdaten bleiben erhalten.
- [x] `Reload XML Data` ausführen. Beide Gates und das neue Panel müssen weiterhin unter genau einem `Zaunabs. ###` erscheinen und einzeln als starre `gate_###`-Einheiten auswählbar sein.
- [x] Eines der Gates wieder bis auf höchstens `0.500 m` an das andere Gate zurückschieben. Die bewegte Gate-Einheit muss exakt am unveränderten Gate-Punkt einrasten; Gate-Breite und äussere Anschlussseite folgen translationsgleich. Bereits in der Vorschau darf kein Panel mehr zwischen den Gates sichtbar sein.
- [x] Den Gegenfall knapp ausserhalb von `0.500 m` prüfen. Dort darf weder ein Snap noch eine Entfernung vorbereitet werden.
- [x] Speichern und XML-Diff prüfen: Genau das zusammengeschobene normale Segment wird entfernt; Gate-Nutzdaten und unbeteiligte Segmente bleiben erhalten.
- [x] Den Entfernungsfall mit einem Segment in der Mitte der XML-Segmentliste prüfen. Alle folgenden Segmente und `gate_###`-Indizes müssen korrekt neu nummeriert werden.
- [x] Den Entfernungsfall zusätzlich mit einem bereits vorhandenen normalen Segment zwischen zwei anderen Gates wiederholen; die Logik darf nicht davon abhängen, dass MPT das Segment zuvor am Listenende erzeugt hat.
- [x] Erneut `Reload XML Data` ausführen. Die beiden Gates müssen direkt verbunden sein und weiterhin genau einen gerichteten Zaunabschnitt bilden.
- [x] Ein Gate über das andere Gate hinweg auf dessen Gegenseite verschieben. Die vollständige Gate-Einheit muss sofort auf ihre letzte gültige Position zurückspringen; die Warnung muss das unzulässige Überqueren des benachbarten Gates eindeutig nennen. Es dürfen weder zusätzliche `Zaunabs. ###` noch Lua- oder `Unknown entity id`-Fehler entstehen. Den Fall direkt verbunden und mit genau einem normalen Segment dazwischen prüfen.
- [x] Einen bereits aufgeteilten Zustand aus Einsegment-Gate, normalem Segment und weiterem Einsegment-Gate wiederherstellen. Bewegte reziprok eindeutige Ränder müssen innerhalb `0.500 m` nacheinander oder an beiden Panel-Seiten gleichzeitig einrasten; nach dem Speichern und Reload erscheint wieder genau eine gerichtete Serie.
- [x] Die Einsegment-Gate-Verbindung mit demselben Zauntyp zusätzlich über zwei Fence-Placeables hinweg prüfen.
- [x] Den Ausgangszustand wiederherstellen und denselben Ablauf mit **Save All Changes** wiederholen.
- [x] Map speichern, GE vollständig neu starten und prüfen, dass weiterhin genau ein Zaunabschnitt und genau ein Füllsegment vorhanden sind; kein zweites Füllsegment darf entstehen.
- [x] Einen normalen Nicht-Doppel-Gate-Fall prüfen. Beim Verschieben eines einzelnen Gates darf kein Füllsegment eingefügt werden.
- [x] Ein direkt verbundenes Doppel-Gate gemeinsam verschieben. Die Gates müssen ihren gemeinsamen Anschluss ohne zusätzliches Füllsegment und ohne Überkreuzwarnung beibehalten.
- [x] Den vollständigen Smoke-Test ausführen und den relevanten GE-Logabschnitt auf neue MPT-, Lua-, XML-, I3D- oder Preview-Fehler prüfen.

Erwartetes Ergebnis:

- Eine neu erzeugte Lücke zwischen zwei zuvor direkt verbundenen Gates erhält genau ein normales Füllsegment. Beim exakten Zusammenschieben wird das einzelne normale Segment zwischen den Gates unabhängig von seiner XML-Position wieder entfernt; beide Zustände bleiben nach jedem Neuaufbau ein einzelner gerichteter Zaunabschnitt.
- Ein Gate kann nicht auf die Gegenseite seines benachbarten Gates geschoben werden; die vollständige Einheit kehrt mit klarer Warnung auf den letzten gültigen Stand zurück, ohne die gerichtete Serie zu verändern.
- Backup, Konfliktschutz, Gate-Starrheit, bestehende Segmentindizes, Auswahl und unbeteiligte XML bleiben erhalten.

Bemerkungen:

Teilbefund vom 2026-08-30: Die ersten manuellen Schritte waren nur teilweise erfolgreich; insbesondere zeigte die Vorschau das neue Füllsegment noch nicht. Das Entfernen beim Zusammenschieben war zu diesem Zeitpunkt noch nicht implementiert.

Nacharbeit vom 2026-08-30: Die Vorschaugeometrie erhält für das temporär angehängte Segment eine neu berechnete gerichtete Topologie. Der synthetische XML-Fixture deckt neu den vollständigen Roundtrip sowie die Entfernung eines bestehenden Segments an einer mittleren XML-Position ab. Fixture-Ausführung und erneute reale GE-Abnahme sind offen.

Entfernungsbefund vom 2026-08-30: Der reale Versuch auf `placeable:103` liess zwischen den Gates noch `0.018 m` Restlänge. Die Entfernung wurde vorbereitet, aber die direkte Gate-Verbindung fehlte in der Nachverifikation; die atomare Transaktion stellte die Original-XML korrekt wieder her. Der Nacharbeitsstand rastet deshalb innerhalb `0.500 m` zuerst die vollständige bewegte Gate-Einheit exakt ein und entfernt das Segment erst danach.

Roundtrip-Abnahme vom 2026-08-30: Auseinanderziehen, sichtbares Füllsegment, Speichern, Reload, erneutes Zusammenschieben, exakter Gate-Snap und Entfernung funktionierten. `placeable:103` wurde danach wiederholt mit vier Segmenten geladen. Beim anschliessenden Verschieben eines Gates über das andere hinaus entstanden zunächst zwei `Unknown entity id ... in link`-Fehler und nach deren Preview-Root-Absicherung weiterhin ein einzelner Zaunabschnitt pro Segment. Der Nacharbeitsstand verhindert diesen strukturellen Seitenwechsel vollständig und setzt die Gate-Einheit vor der Modellübernahme zurück; die reale Bestätigung bleibt offen.

Abnahme der Nacharbeit vom 2026-08-30: Die einzeln gespeicherten Gate-/Panel-Serien konnten wieder zu einem gerichteten Zaunabschnitt zusammengesetzt werden. Das anschliessende Überkreuzen wurde korrekt zurückgesetzt; erneutes Zusammenschieben und Auseinanderziehen funktionierten. Der vollständige GE-Smoke-Test bestand mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

Erweiterte Abnahme vom 2026-08-30: Ein Einsegment-Gate in einem separaten Fence-Placeable wurde bei demselben Zauntyp erfolgreich mit der normalen Serie zusammengeführt.

Nachtest vom 2026-12-19 in GIANTS Editor 10.0.14 auf Testkarte A (`placeable:104`, `fence12`, 4- und 6-Meter-Gate) mit `Save All Changes`:

- Bei `0.550 m` Abstand blieb das vorhandene Panel an XML-Position 4 erhalten. Die Transaktion meldete weder Einfügen noch Entfernen.
- Innerhalb der Fangdistanz rasteten die Gates exakt ein. Das vorhandene Panel an Position 4 verschwand beim Speichern, die Segmentzahl sank von acht auf sieben und das 6-Meter-Gate wurde von `gate_005` zu `gate_004`.
- Beim erneuten Öffnen der Lücke ergänzte die Vorschau genau ein Füllsegment. `Save All Changes` hängte es als achtes Segment mit `2.295 m` Länge an. Nach XML-Reload lagen beide Gates im selben Zaunabschnitt. Beim erneuten Zusammenschieben entfernte `Save All Changes` genau dieses Füllsegment. Der abschliessende Reload zeigte beide Gates direkt verbunden im selben Abschnitt.

Die Transaktionsbackups und der XML-Vergleich bestätigten die Zustände mit acht, sieben, acht und sieben Segmenten. Nur `placeable:104` wurde verändert. Beide Reloads meldeten keine fehlgeschlagenen Vorschauen und der Testabschnitt im GE-Log enthielt keine Lua-Laufzeitfehler. Der Map-Save mit vollständigem GE-Neustart sowie die Gegenproben für einen Einzel-Gate-Abschnitt und ein gemeinsam verschobenes Doppel-Gate bleiben offen.

Gegenproben vom 2026-12-19 mit GIANTS Editor 10.0.14 und `Save All Changes`:

- **Einzel-Gate bestanden.** Bei `placeable:3` wurde `gate_001` um 0.300 m verschoben. Die Vorschau änderte sich, im XML blieben alle vier Segmente erhalten und es entstand kein Füllsegment.
- **Gemeinsame Bewegung auffällig.** Der Abschnitt `fenceSeries_001` von `placeable:104` wurde mit beiden direkt verbundenen Gates lokal um 0.800 m auf X verschoben. Es blieb bei sieben Segmenten. Der GE meldete jedoch `Blocked crossing over adjacent gate segment 3`. Der zuvor deckungsgleiche Anschluss war nach dem Speichern horizontal um 0.001 m versetzt. Der Fall bleibt zur Klärung offen.

Beide Zaunänderungen aus den Gegenproben wurden mit dem Ausgangsbackup des Testblocks zurückgesetzt.

Abnahme nach der Korrektur vom 2026-12-19 in GIANTS Editor 10.0.14 auf einer Kopie der Testkarte A (`placeable:104`, `fence12`):

- `fenceSeries_001` wurde lokal um `0.800 m` auf X verschoben. `Update Fence Preview` übernahm acht bewegte Punkte ohne Überkreuzwarnung. `Save All Changes` behielt sieben Segmente bei. Nach I3D-Speicherung und vollständigem GE-Neustart lagen beide Gates weiterhin im selben Abschnitt, waren `4.000 m` und `6.000 m` breit und teilten im XML exakt den Anschlusspunkt `-170.348 57.525 690.180`.
- Beim anschliessenden Trennen der Gates ergänzte die Vorschau genau ein `SEGMENT`. Nach `Save All Changes`, erneuter I3D-Speicherung und einem zweiten vollständigen GE-Neustart verband das `2.295 m` lange Füllsegment beide Gates im selben Zaunabschnitt. Im XML standen genau acht Segmente und ein einziges Füllsegment zwischen den Gates.
- Der XML-Vergleich bestätigte, dass in beiden gespeicherten Zuständen nur `placeable:104` geändert wurde. Die Vorschauen wurden mit dem konfigurierten Ordner für extrahierte Mods ohne Ladefehler neu aufgebaut. Der vollständige Smoke-Test ohne vorhandene Vorschauen ergab `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

________________________________________________________________________________

## T86 – Gate-Auswahl nach Save Selected Changes erhalten

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Toolkit beziehungsweise GE nach den Lua-Änderungen vollständig neu starten; `Reload XML Data` allein genügt nicht.
- Einen normalen Zaun mit mindestens einem vollständigen `gate_###` und einem bewegbaren Gate-Anschluss laden.

Prüfschritte:

- [x] Das vollständige `gate_###` im Scenegraph auswählen und horizontal verschieben.
- [x] `Save Selected Changes` ausführen.
- [x] Prüfen, dass nach Cache- und Preview-Neuaufbau wieder das vollständige neu erzeugte `gate_###` im Scenegraph ausgewählt ist.
- [x] Prüfen, dass im Toolkit-Baum dasselbe Gate und nicht der Fence-Root, eine Serie oder ein einzelner Gate-Punkt ausgewählt ist.
- [x] Den Fall nach einer Segment-Neunummerierung und nach einem Fence-Placeable-Merge wiederholen; der aktuelle Gate-Segmentindex muss verwendet werden.
- [x] Den vollständigen Smoke-Test ausführen und den relevanten GE-Logabschnitt auf neue MPT-, Lua-, XML-, I3D- oder Preview-Fehler prüfen.

Erwartetes Ergebnis:

- `Save Selected Changes` erhält dieselbe vollständige Gate-Auswahl wie `Save All Changes`; Scenegraph und Toolkit-Baum zeigen auf die neu aufgebaute `gate_###`-Einheit.

Bemerkungen:

Teilabnahme vom 2026-08-30: Das vollständige Gate blieb nach `Save Selected Changes` ausgewählt. Der vollständige Smoke-Test endete mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Die gesonderte Auswahlprüfung nach einer tatsächlichen Segment-Neunummerierung beziehungsweise einem Fence-Placeable-Merge bleibt offen.

Nachtest vom 2026-12-19 mit GIANTS Editor 10.0.14 auf Testkarte A: Nach dem Verschieben und Speichern meldete das Toolkit die wiederhergestellte Auswahl von `gate_002` bei `placeable:103`. Der XML-Vergleich mit dem Backup zeigte ausschliesslich Koordinatenänderungen an diesem Zaun. Alle 112 Placeable-Einträge und die sieben Segmente des Zauns blieben erhalten. Beide GE-Smoke-Läufe endeten mit `43 bestanden, 0 fehlgeschlagen, 1 übersprungen`. Phase 2 wurde wegen bereits vorhandener temporärer Vorschauen übersprungen. Im Log erschienen keine Lua-Laufzeitfehler. Die Auswahl nach Segment-Neunummerierung oder Fence-Placeable-Merge bleibt offen.

Weiterer GE-Smoke-Lauf am 2026-12-19 um 16:54: Über das Skriptmenü von GIANTS Editor 10.0.14 auf Testkarte A gestartet. Der Editor schloss dabei das Toolkit-Fenster und der Test lief ohne Toolkit-Fenster weiter. Ergebnis `43 bestanden, 0 fehlgeschlagen, 1 übersprungen`. Phase 2 übersprang den Lebenszyklus temporärer Vorschauen, weil bereits Vorschauen im Scenegraph vorhanden waren. Im neuen Logabschnitt erschienen keine Lua-Laufzeitfehler. Die Prüfsumme der Map-Datei `placeables.xml` war vor und nach dem Lauf identisch.

Vollständiger GE-Smoke-Lauf am 2026-12-19 um 16:58 mit GIANTS Editor 10.0.14 auf Testkarte A. `Clear All Previews` entfernte vor dem Start 75 temporäre Vorschauknoten. Der Test wurde über das Symbol ganz rechts in der Editor-Symbolleiste gestartet. Ergebnis `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Der zuvor übersprungene Lebenszyklus temporärer Vorschauen (Phase 2) bestand. Im neuen Logabschnitt erschienen keine Lua-Laufzeitfehler. Die Prüfsumme der Map-Datei `placeables.xml` war vor und nach diesem Lauf identisch.

Abnahme der beiden Restfälle vom 2026-12-19 mit GIANTS Editor 10.0.14. Die geöffnete Testkarte A blieb geladen. Für die Speichertests verwendete das Toolkit eine separate Test-XML mit drei Zauneinträgen auf Basis von `fence02` und einem eigenen Backup-Ordner.

- **Segment-Neunummerierung:** Beim Zusammenschieben der beiden Gates entfernte `Save Selected Changes` das normale Zwischensegment an Position 2. Der Zaun hatte danach drei statt vier Segmente. Das vorher ausgewählte vollständige `gate_003` war als `gate_002` im Scenegraph und im Toolkit-Baum ausgewählt. Die beiden Merge-Testeinträge blieben dabei unverändert.
- **Fence-Placeable-Merge:** Das ausgewählte `gate_001` des Einsegment-Zauns rastete am Ende des Zauns mit zwei Segmenten ein. `Save Selected Changes` führte beide Einträge zusammen. Das Ziel behielt seine `uniqueId`, der Quell-Eintrag verschwand und das vollständige Gate war am dritten Segment als `gate_003` in beiden Ansichten ausgewählt.

Zwei Transaktionsbackups, XML-Vergleich und GE-Log bestätigten die Ergebnisse. Die ursprüngliche `placeables.xml` der Map hatte vor und nach den Tests dieselbe Prüfsumme.

________________________________________________________________________________

## T87 – Vollständiges Gate nach Joint-Löschung auswählen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- Toolkit beziehungsweise GE nach den Lua-Änderungen vollständig neu starten; `Reload XML Data` allein genügt nicht.
- Einen Zaun mit zwei Gates und einem löschbaren Joint in deren unmittelbarem Verbindungsbereich laden.

Prüfschritte:

- [x] Den Joint-Punkt zwischen den beiden Gates auswählen und `Delete Segment at Point` ausführen.
- [x] Prüfen, dass nach dem partiellen Preview-Neuaufbau die vollständige verbleibende `gate_###`-Einheit im Scenegraph ausgewählt ist.
- [x] Prüfen, dass im Toolkit-Baum dasselbe vollständige Gate und kein interner `gatePoint_###` ausgewählt ist.
- [x] Backup und XML-Diff prüfen; die Auswahlkorrektur darf keine zusätzliche Struktur- oder Koordinatenänderung verursachen.
- [x] Den vollständigen Smoke-Test ausführen und den relevanten GE-Logabschnitt auf neue MPT-, Lua-, XML-, I3D- oder Preview-Fehler prüfen.

Erwartetes Ergebnis:

- Jeder Auswahlfallback auf einen Gate-Kontrollpunkt wird nach der Joint-Löschung auf dessen vollständige `gate_###`-Einheit hochgestuft.

Bemerkungen:

Regressionsbefund vom 2026-08-30: Nach dem Löschen eines Joint-Punkts zwischen zwei Gates wurde erneut ein einzelner Gate-Punkt anstatt des vollständigen Gates ausgewählt.

Abschluss vom 2026-08-30: Nach der Korrektur blieb die vollständige Gate-Einheit korrekt ausgewählt. Der vollständige GE-Smoke-Test bestand mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

________________________________________________________________________________

## Abschluss

- Technische Abnahme für ModPlaceableToolkit 1.0.0: [x] freigegeben  [ ] Nacharbeit erforderlich
- Alle anwendbaren Fälle T77–T87 sind bestanden. Bei T80 gilt die dokumentierte Ausnahme für den gesperrten Stallzaun-Randpunkt.
- Release-ZIP in einem frischen Nutzerskript-Ordner installiert und über das Skriptmenü in GIANTS Editor 10.0.14 gestartet. Der Installationspfad von Hauptskript und Zaunmodul wurde im Editor verifiziert.
- Die Testkarte enthielt 112 Placeables. Mit eingerichtetem Abhängigkeitsordner wurden 75 Vorschauen neu geladen und 49 vorhandene zugeordnet. Es gab keine fehlgeschlagene Vorschau. `Validate Data` meldete nach dem Entfernen der Vorschauen `0 Fehler, 0 Warnungen`.
- Der statische Referenzcheck bestand. Der vollständige GE-Smoke-Test mit den aus dem ZIP geladenen Modulen ergab `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- Datum der technischen Abnahme: 2026-12-19
