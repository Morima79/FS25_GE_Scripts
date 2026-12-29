# ModPlaceableToolkit – manuelle Testcheckliste

Stand: 2026-08-09

Diese Checkliste enthält die Tests, die im GIANTS Editor manuell durchgeführt oder abschließend manuell bestätigt werden sollen. Automatisierte Smoke-Tests T01–T10 bleiben in `Lua/Testing/Test.lua` und [`Scenarios.md`](Scenarios.md) dokumentiert.

## Testlauf

- Map/Projekt: ______________________________________________
- Branch/Commit: ____________________________________________
- GIANTS-Editor-Version: **10.0.13**
- Tester: Morima
- Datum: ____________________________________________________
- Sicherheitskopie von `placeables.xml` erstellt: [x] (in Git Versioniert)
- Arbeitsbaum beziehungsweise Ausgangs-Diff gesichert: [ ]

Ergebniskennzeichnung: `[x]` bestanden, `[ ]` offen, `[!]` fehlgeschlagen, `[-]` nicht anwendbar.

Letzter GE-Nachtest am 2026-07-31 nach den kleinen Lade- und UX-Anpassungen:

- [x] `aiSpline`, `pipeEffect` und `pipeEffectSmoke` wurden bei normalen und echten Preplaced-Objekten ausgeblendet.
- [x] Preplaced-Auswahl, Parent-Bestätigung, Dialogverhalten und temporäre Parent-Sperre waren korrekt.
- [x] Zwei Smoke-Testläufe: jeweils `28 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

## T11 – Temporäre Preview-Nodes sicher entfernen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Mindestens zwei temporäre Vorschauen unter `ModPlaceableToolkit_Temporary` laden.
- [x] Mindestens einen echten `preplaced_*`-Node als Sentinel im Scenegraph festhalten.
- [x] Hash oder Diff der `placeables.xml` sichern.

Durchführung:

- [x] `Clear Preview Nodes` anklicken.
- [x] Sicherheitsabfrage bestätigen.
- [x] Scenegraph kontrollieren.
- [x] `placeables.xml` mit dem Ausgangsstand vergleichen.

Erwartetes Ergebnis:

- [x] `ModPlaceableToolkit_Temporary` wurde vollständig entfernt.
- [x] Alle darin enthaltenen temporären Vorschauen wurden entfernt.
- [x] Echte `preplaced_*`-Nodes sind unverändert vorhanden.
- [x] `placeables.xml` wurde nicht verändert.
- [x] Die Release-Validierung meldet keine temporären Vorschauen mehr.

Bemerkungen:

________________________________________________________________________________

## T12 – Preview-Root wird nicht in der Map-I3D gespeichert

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Durchgeführt am: 2026-07-20

Durchführung und Ergebnis:

- [x] Temporäre Vorschau unter `ModPlaceableToolkit_Temporary` geladen.
- [x] Map-I3D gespeichert.
- [x] Map beziehungsweise GIANTS Editor neu geöffnet.
- [x] Temporärer Preview-Root war nicht Bestandteil der gespeicherten Map-I3D.

Bemerkungen:

________________________________________________________________________________

________________________________________________________________________________

## T13 – Fehlende Dependency ergänzen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Test-Mod-Placeable in `placeables.xml` vorhanden.
- [x] Zugehöriger entpackter Mod ist im konfigurierten Extract-Ordner vorhanden.
- [x] Zugehörige Dependency fehlt kontrolliert in `modDesc.xml`.
- [x] Sicherung beziehungsweise Diff von `modDesc.xml` erstellt.

Durchführung:

- [x] Toolkit neu laden.
- [x] `Validate` ausführen und die fehlende Dependency im Report bestätigen.
- [x] `Update Dependencies` ausführen.
- [x] `modDesc.xml` kontrollieren.

Erwartetes Ergebnis:

- [x] Die fehlende Dependency wurde genau einmal ergänzt.
- [x] Die eigene Map-Mod-ID wurde nicht als Dependency ergänzt.
- [x] Bereits vorhandene Dependencies blieben unverändert.
- [x] Die XML bleibt gültig und lässt sich nach einem GE-Neustart laden.
- [x] Eine erneute Validierung meldet die Dependency nicht mehr als fehlend.

Bemerkungen:

________________________________________________________________________________

________________________________________________________________________________

## T14 – Ungenutzte Dependency entfernen (historischer Stand)

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Eine kontrolliert ungenutzte Test-Dependency ist in `modDesc.xml` vorhanden.
- [x] Sicherung beziehungsweise Diff von `modDesc.xml` erstellt.

Durchführung:

- [x] `Validate` ausführen.
- [x] Warnung `UNUSED_DEPENDENCY` kontrollieren.
- [x] `Update Dependencies` ausführen.
- [x] `modDesc.xml` vergleichen.

Erwartetes Ergebnis:

- [x] Die ungenutzte Dependency wird als Warnung gemeldet.
- [x] `Update Dependencies` entfernt genau die ungenutzte Dependency.
- [x] Benötigte Dependencies bleiben eindeutig und unverändert erhalten.
- [x] `modDesc.xml` bleibt gültig.

Bemerkungen:

- Der frühere Test bestand mit der damaligen Vorgabe, ungenutzte Dependencies
  beizubehalten. Am 2026-07-29 wurde gemeldet, dass der nun erwartete Abgleich
  diese Einträge nicht entfernt. Die Implementierung wurde angepasst; der
  anschliessende Testlauf mit allen 25 registrierten Tests war erfolgreich.
- Dieses bestätigte Resultat dokumentiert den damaligen Stand. Die spätere
  konservative Bereinigung zum Schutz von Fahrzeug-Dependencies wird separat
  unter T35 geprüft.

________________________________________________________________________________

________________________________________________________________________________

## T15 – Debug-Listener bei Clear und Close entfernen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Der Debug-Listener-Test bleibt T15. Der frühere ZIP-Extraktionstest entfällt, weil ZIP-Unterstützung nicht mehr zum Funktionsumfang gehört; T16 deckt neu die terrainadaptive Zaunvorschau ab.

Phase 6 ist implementiert; im GIANTS Editor prüfen:

- [x] Debug Draw aktivieren.
- [x] Prüfen, dass normale und echte Preplaced-Gebäude eine passende rote OBB mit Placeable-Namen erhalten.
- [x] Prüfen, dass der ausgewählte Gebäude-Eintrag grün hervorgehoben wird.
- [x] Prüfen, dass normale Zäune und Stallzäune die terrainadaptive cyan-blaue Segmentumrandung statt einer Gesamt-OBB verwenden.
- [x] Prüfen, dass Zäune und RiceFields keine gelbe Linie vom Kartenursprung erhalten.
- [x] `Clear Preview Nodes` ausführen.
- [x] Prüfen, dass keine Boxen, Labels oder Linien weiter gezeichnet werden.
- [x] Neue Vorschau laden und Debug Draw erneut aktivieren.
- [x] Toolkit-Fenster schließen.
- [x] Prüfen, dass der Draw-Listener entfernt wurde und keine GE-Fehler auftreten.
- [x] Toolkit erneut öffnen und prüfen, dass genau ein Listener aktiv ist.

Bemerkungen:

- Am 2026-07-29 bestanden. Debug-Darstellung, Auswahlhervorhebung,
  Fence-Umrandung sowie Listener-Lifecycle bei Clear, Close und erneutem Öffnen
  wurden bestätigt.
- Im anschliessenden Sichttest war die OBB wegen der einbezogenen
  `dynamicallyLoadedPart`-Dekorationen zu gross und das Namenslabel zu schlecht
  lesbar. Die OBB schliesst diesen Teilbaum nun aus; das Label verwendet weisse
  Schrift auf dunklem, halbtransparentem Hintergrund. Die OBB-Korrektur wurde
  bestätigt; beim ersten Label-Nachtest blieb der Hintergrund unsichtbar und
  auch der Versuch über `drawFilledRect`/`new2DLayer` funktionierte nicht, weil
  diese Funktionen im GE 10.0.13 nicht gebunden sind. Der letzte
  Korrekturversuch verwendet deshalb einen nativen Overlay-Handle. Der
  Hintergrund erschien, zeigte wegen der aufgespannten Pixelprobe aber einen
  ungewollten Alpha-Verlauf; alle Overlay-Ecken verwenden nun denselben
  deckenden Texel. Der bestätigte Hintergrund wurde danach dunkler gesetzt und
  erhielt unten mehr Innenabstand. Die dabei neu aufgetretenen PNG-Raw- und
  Mip-Warnungen werden durch eine mip-kompilierte GE-DDS vermieden; der
  Nachtest bestätigte ein warnungsfreies Log. Die zuerst mit 92 Prozent beinahe
  zu dunkle Fläche verwendet nun 80 Prozent Deckkraft. Die abschliessende
  Sichtkontrolle bestätigte Darstellung, Deckkraft und Innenabstand.

________________________________________________________________________________

________________________________________________________________________________

## T16 – Zaunvorschau am Terrain ausrichten

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Durchgeführt am: 2026-07-24

Vorbereitung:

- [x] Einen normalen Zaun mit Pfosten, Panels und Gate auf deutlich unebenem Terrain auswählen.
- [x] Einen Stallzaun auf unebenem Terrain als Vergleich auswählen.
- [x] Ausgangs-Diff der `placeables.xml` sichern.

Durchführung:

- [x] Vorschauen über `Reload XML Data` neu aufbauen.
- [x] Pfosten, Panelverlauf und Gate beider Zauntypen im Viewport kontrollieren.
- [x] Einen normalen Fencepoint verschieben und `Update Fence Preview` ausführen.
- [x] Erneut `Reload XML Data` ausführen.
- [x] `placeables.xml` mit dem Ausgangsstand vergleichen.

Erwartetes Ergebnis:

- [x] Jeder Pfosten steht auf der Terrainhöhe seiner XZ-Position.
- [x] Panels folgen der Höhendifferenz zwischen ihren beiden Terrain-Endpunkten.
- [x] Gates stehen auf dem Terrain, bleiben starr und behalten ihre feste Breite.
- [x] `Update Fence Preview` baut die Geometrie erneut terrainadaptiv auf.
- [x] Terrainanpassung und Reload verändern keine XML- oder Steuerpunktkoordinaten.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

________________________________________________________________________________

________________________________________________________________________________

## T17 – Mod-Placeable hinzufügen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Durchgeführt am: 2026-07-26

Vorbereitung:

- [x] Entpackten Test-Mod unterhalb des konfigurierten Extract-Ordners bereitstellen.
- [x] Sicherung beziehungsweise Ausgangs-Diff von `placeables.xml` und `modDesc.xml` erstellen.

Durchführung:

- [x] `Add Mod Placeable` anklicken und eine gültige Placeable-XML aus dem Test-Mod auswählen.
- [x] Prüfen, dass das Hinzufügen nach der XML-Auswahl ohne zweite Sicherheitsabfrage startet.
- [x] Vorschau im Scenegraph und neuen Eintrag in `placeables.xml` kontrollieren.
- [x] Toolkit erneut öffnen und prüfen, ob der Dateidialog mit dem zuletzt gewählten Pfad startet.

Erwartetes Ergebnis:

- [x] Vor dem XML-Schreibzugriff wurde ein `placeables_bak_<Zeitstempel>.xml` erstellt.
- [x] Der neue Eintrag enthält `modName`, `$moddir$`-Pfad, eindeutige `uniqueId`, Position und Rotation.
- [x] Die temporäre Vorschau ist geladen und ausgewählt.
- [x] Eine fehlende Mod-Dependency wurde genau einmal ergänzt.
- [x] Ein Pfad ausserhalb des Extract-Ordners wird ohne XML-Änderung abgelehnt.

Bemerkungen:

`FS25_ExampleGarden/exampleGarden.xml` wurde als `placeable530bac62ad945036d8e184e1d015df68`
hinzugefügt. Der Backup-Diff enthält ausschliesslich den neuen Placeable-Eintrag.
Der anschliessende Transform-Sync war erfolgreich. `modDesc.xml` ergänzte die
Dependency, serialisierte dabei aber das bestehende `<map>`-Element auf eine Zeile.
Der Nachtest am 2026-07-26 bestätigte zusätzlich das zuletzt gewählte
Dialogverzeichnis und die unveränderte XML bei einem Pfad ausserhalb des
Extract-Ordners. Damit ist T17 vollständig bestanden.

________________________________________________________________________________

## T18 – Referenziertes Preplaced-Placeable hinzufügen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Abgeschlossen am: 2026-07-26

Vorbereitung:

- [x] Geeigneten Scenegraph-Parent und eine Map- oder Basegame-Placeable-XML festlegen.
- [x] Ausgangs-Diff von Map-I3D und `placeables.xml` sichern.

Durchführung:

- [x] Parent im Scenegraph auswählen und `Add Placeable (Reference)` anklicken.
- [x] Name und Indexpfad in der Sicherheitsabfrage kontrollieren und bestätigen.
- [x] Placeable-XML auswählen und das direkte Speichern kontrollieren.

Erwartetes Ergebnis:

- [x] Ohne genau einen ausgewählten Parent wird kein Placeable erstellt.
- [x] Das neue `preplaced_*`-Objekt liegt unter dem bestätigten Parent und enthält eine I3D-Referenz.
- [x] `Placeable.onCreate`, `xmlFilename`, `uniqueId`, `aiSplines` und das Scenegraph-Attribut `boughtWithFarmlandOverwrite="true"` sind korrekt gesetzt.
- [x] Vor dem direkten XML-Schreibzugriff wurde ein Backup erstellt.
- [x] `placeables.xml` enthält sofort genau einen passenden Eintrag mit `isPreplaced="true"` und `boughtWithFarmlandOverwrite="true"`.
- [x] Cache und Toolkit-Tree werden sofort aktualisiert; das neue Placeable ist ausgewählt.

Bemerkungen:

Die Referenz-Erstellung wurde erfolgreich ausgeführt. Beim ersten Test wurde der
XML-Eintrag erst beim Schliessen gespeichert und der Toolkit-Tree nicht korrekt
aktualisiert. Der Workflow wurde daraufhin auf direktes Speichern mit Backup,
Tree-Refresh und automatische Auswahl umgestellt. Der Nachtest mit
`preplaced_chessTable_0b8d1459443bd7ab8b96cb549e26c69fd` bestätigte den direkten
Eintrag von 92 auf 93 Elemente. Alle 92 bestehenden Einträge blieben unverändert;
der GE-Log bestätigt die automatische Auswahl als `placeable:92`. Beim ersten
Test fehlte `boughtWithFarmlandOverwrite="true"` im XML-Eintrag. Der Nachtest mit
`preplaced_oldTable_0e7b8062333bc3f7c8a3b750194b303d4` bestätigte beide XML-
Attribute mit `true`, den Anstieg von 94 auf 95 Elemente und unveränderte 94
bestehende Einträge.
Der abschliessende Negativtest ohne genau einen ausgewählten Parent erstellte
kein Placeable.

## T19 – Importiertes Preplaced-Placeable hinzufügen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Abgeschlossen am: 2026-07-26

Vorbereitung:

- [x] Geeigneten Scenegraph-Parent und dieselbe Test-XML wie in T18 festlegen.
- [x] Ausgangs-Diff von Map-I3D und `placeables.xml` sichern.

Durchführung:

- [x] Parent im Scenegraph auswählen und `Add Placeable (Import)` anklicken.
- [x] Sicherheitsabfrage bestätigen, XML auswählen und das direkte Speichern kontrollieren.

Erwartetes Ergebnis:

- [x] Das neue `preplaced_*`-Objekt liegt unter dem bestätigten Parent.
- [x] Die I3D-Geometrie wurde importiert und nicht als I3D-Referenz angelegt.
- [x] Benutzerattribute und eindeutige ID entsprechen T18.
- [x] Vor dem direkten XML-Schreibzugriff wurde ein Backup erstellt.
- [x] `placeables.xml` enthält sofort genau einen passenden Eintrag mit `isPreplaced="true"` und `boughtWithFarmlandOverwrite="true"`.
- [x] Cache und Toolkit-Tree werden sofort aktualisiert; das neue Placeable ist ausgewählt.
- [x] Referenz- und Import-Modus bleiben im Scenegraph eindeutig unterscheidbar.

Bemerkungen:

Die Import-Erstellung wurde erfolgreich ausgeführt. Der Nachtest mit
`preplaced_gardenSwing_0e555ade7bc5a5b5c49fdc9ed561e215f` bestätigte den direkten
Eintrag von 93 auf 94 Elemente. Alle 93 bestehenden Einträge blieben unverändert;
der GE-Log bestätigt die automatische Auswahl als `placeable:93`. Im aktuellen
Lauf traten keine neuen Lua-Fehler auf. Die gemeinsame Referenz-/Import-
Serialisierung von `boughtWithFarmlandOverwrite="true"` wurde im Referenzmodus
bestätigt. Der separate Import-Nachtest bestätigte diese Serialisierung auch im
Import-Modus.

## T20 – Creator-Usability

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Toolkit mit mindestens drei unterschiedlich benannten XML-Einträgen öffnen.
- [x] Je eine XML für ein Mod- und ein Preplaced-Placeable bereithalten.

Durchführung:

- [x] Reihenfolge der Toolkit-Einträge mit `placeables.xml` vergleichen.
- [x] Nacheinander Mod- und Preplaced-Dateidialog verwenden und Toolkit neu öffnen.
- [x] Je ein Placeable erfolgreich hinzufügen.
- [x] Temporären Toolkit-Root, einen untergeordneten temporären Node, einen Preplaced-Node und einen seiner untergeordneten Nodes als Parent für Referenz/Import auswählen.

Erwartetes Ergebnis:

- [x] Der Toolkit-Tree entspricht auch bei aktiven Quellenfiltern der XML-Reihenfolge.
- [x] Nach `Reload XML Data`, Preview-Updates und schreibenden Aktionen bleibt der zuvor ausgewählte Placeable- beziehungsweise Fencepoint-Node im Toolkit-Tree ausgewählt.
- [x] Mod-, Preplaced- und Browse-XML-Dialog öffnen erneut an ihrem jeweils eigenen letzten Pfad.
- [x] `Add Mod Placeable` fällt auf Extract-Ordner und danach Map-Verzeichnis zurück.
- [x] Referenz/Import fallen auf Map-Verzeichnis und danach den Game-`data`-Ordner zurück.
- [x] `Browse XML` fällt auf das Verzeichnis des tatsächlich sichtbaren `placeables.xml`-Feldwerts und danach das Map-Verzeichnis zurück.
- [x] Nach erfolgreichem Hinzufügen erscheint kein zusätzliches Erfolgsfenster.
- [x] Nach Auswahl einer gültigen Mod-XML startet das Hinzufügen ohne zweite Bestätigung; Referenz/Import bestätigen weiterhin den Scenegraph-Parent.
- [x] Die Statuszeile meldet Ergebnis und `uniqueId`; die Konsole zusätzlich den Backup-Pfad.
- [x] Ein absichtlich ausgelöster Creator-Fehler erscheint genau einmal rot als `printError` in der Konsole sowie zusätzlich im Status und Fehlerdialog; keine zweite schwarze Konsolenzeile entsteht.
- [x] Temporäre Toolkit-Nodes sowie Preplaced-Nodes und deren Kinder werden vor Datei- und Bestätigungsdialog als Parent abgelehnt.

Bemerkungen:

Teilprüfung am 2026-07-25: Der Browse-Fallback auf das Verzeichnis der sichtbaren
Map-`placeables.xml` wurde bestätigt. Der absichtlich ungültige Preplaced-Pfad
erschien im aktuellen GE-Log genau einmal als Fehler. Anschliessend wurden
`preplaced_archwall_0a05b848fa18133f825b3c95bf7672548` und
`placeablef133c0a2ae4d0e8c81b396fb7bd9282a` erfolgreich hinzugefügt. Tree-
Reihenfolge, sämtliche Pfad-Randfälle und Dialogreduktion bleiben separat zu
prüfen. Die Wiederherstellung der zuletzt ausgewählten Placeable- und
Fencepoint-Nodes nach einem Tree-Refresh wurde am 2026-07-25 im GE bestätigt.

Der Parent-Schutz wurde am 2026-07-27 im GE für den temporären Toolkit-Tree
und bestehende Preplaced-Hierarchien erfolgreich geprüft. Der abschliessende
Smoke-Test endete mit `22 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

________________________________________________________________________________

________________________________________________________________________________

## T21 – Keine Preplaced-Transformattribute in XML anlegen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Echtes Preplaced-Placeable im Toolkit-Tree auswählen.
- [x] Bestätigen, dass der zugehörige `isPreplaced="true"`-Eintrag weder `position` noch `rotation` enthält, und den XML-Diff sichern.

Durchführung:

- [x] Preplaced-Node im Scenegraph verschieben oder drehen.
- [x] `boughtWithFarmlandOverwrite` gegenüber dem aktuellen XML-Wert ändern.
- [x] `Save Selected Changes` anklicken.

Erwartetes Ergebnis:

- [x] Im `isPreplaced="true"`-Eintrag wurden weder `position` noch `rotation` angelegt.
- [x] `boughtWithFarmlandOverwrite` entspricht danach dem Scenegraph-Benutzerattribut.
- [x] Vor der Metadatenänderung wird ein Backup erzeugt; bei unverändertem Wert entsteht kein unnötiges Backup.
- [x] Statuszeile meldet, dass die Preplaced-Metadaten synchronisiert, aber keine Transformattribute in XML angelegt wurden.
- [x] Es erscheint kein Erfolgsfenster; die Konsole nennt den gespeicherten Wert von `boughtWithFarmlandOverwrite`.
- [x] Fencepoint-Speichern bleibt von der Transform-Sperre unberührt.

Bemerkungen:

Teilprüfung am 2026-07-25: Das selektive Speichern von
`boughtWithFarmlandOverwrite` ohne Erzeugung von `position` oder `rotation`
wurde bestätigt. Die Erfolgs-MessageBox und die ungenaue Konsolenmeldung wurden
anschliessend entfernt. Der UI-Nachtest wurde am 2026-07-26 vollständig
bestanden.

________________________________________________________________________________

________________________________________________________________________________

## T22 – Backup-Ordner und Aufbewahrung

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Eigenen leeren Testordner über `Backup Folder` auswählen.
- [x] Elf ältere `placeables_bak_*.xml` im Testordner vorbereiten.

Durchführung:

- [x] Einen schreibenden Mod-Placeable-Workflow ausführen.
- [x] Toolkit neu öffnen und den gespeicherten Backup-Pfad kontrollieren.

Erwartetes Ergebnis:

- [x] Das neue Backup liegt im gewählten Ordner und ist eine vollständige Kopie der Ausgangs-XML.
- [x] Nach dem Speichern bleiben genau die zehn neuesten Toolkit-Backups erhalten.
- [x] Andere Dateinamen und Unterordner werden nicht gelöscht.
- [x] Ohne gespeicherten Backup-Ordner wird das Verzeichnis der aktiven Map-`placeables.xml` angezeigt und verwendet.
- [x] Die gespeicherte Fensterhöhe bleibt nach Schliessen und erneutem Öffnen unverändert.

Bemerkungen:

- Am 2026-07-26 vollständig bestanden.
- Am 2026-07-28 wurde eine zu umfangreiche Löschung gemeldet. Die Bereinigung
  wurde auf eindeutige Pfade, korrekte Zeitstempel-/Suffixsortierung und exakt
  die über zehn hinausgehenden ältesten Dateien gehärtet. Der GE-Nachtest war
  danach offen.
- Am 2026-07-29 wurde der eigentliche Backup-Prozess mit zehn verbleibenden
  Backups bestätigt. Das Smoke-Testskript erzeugte jedoch vier Fence-Backups im
  konfigurierten Benutzerordner und löste dadurch dessen Aufbewahrung aus. Die
  Test-Backups wurden isoliert; der anschliessende Testlauf war erfolgreich.

________________________________________________________________________________

________________________________________________________________________________

## T23 – Toolkit-Tree und Scenegraph synchronisieren

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Mindestens ein temporäres Placeable, einen Fencepoint und zwei echte Preplaced-Placeables unter demselben Scenegraph-Parent laden.
- [x] Einen Quellenfilter wählen, der mindestens eines der Testobjekte ausblendet.

Durchführung:

- [x] Placeable, untergeordnete Geometrie und Fencepoint nacheinander im Scenegraph auswählen.
- [x] Placeable, Fencepoint und Preplaced-Parent-Gruppe nacheinander im Toolkit-Tree auswählen.
- [x] `Reload XML Data` ausführen und die Auswahl danach kontrollieren.
- [x] Namen der temporären `mptPreview_*`-Nodes mit den Namen im Toolkit-Tree vergleichen.

Erwartetes Ergebnis:

- [x] Jede Scenegraph-Auswahl markiert den passenden Placeable- beziehungsweise Fencepoint-Eintrag im Toolkit-Tree.
- [x] Ein ausgefiltertes Placeable schaltet für die Synchronisierung automatisch auf `All`.
- [x] Jede Toolkit-Auswahl markiert den passenden Scenegraph-Node; es entsteht keine Auswahlsschleife.
- [x] Preplaced-Placeables sind unter ihrem direkten Scenegraph-Parent gruppiert und die Parent-Zeile selektiert denselben Parent.
- [x] Temporäre Preview-Namen enthalten den kompakten Placeable-Namen, jedoch keinen Status und keinen XML-Pfad.
- [x] Nach dem Tree-Refresh bleibt die zuletzt gewählte Placeable- oder Fencepoint-Auswahl erhalten.
- [x] Beim Schliessen und erneuten Öffnen des Toolkits entstehen keine doppelten Selection-Monitor-Listener und keine neuen Lua-Fehler.

Bemerkungen:

Teilprüfung am 2026-07-25: Tree-Aufbau, Preplaced-Parent-Gruppierung,
Preview-Namen und Toolkit → Scenegraph funktionieren. Scenegraph → Toolkit
reagierte nicht, weil der native GE-Selection-Hook bei der manuellen Auswahl
nicht ausgelöst wurde. Die Synchronisierung wurde danach auf einen
änderungsbasierten Draw-Selection-Monitor umgestellt. Der erste Nachtest war
für Placeables teilweise erfolgreich; Fencepoints übergaben ihre UITree-ID
fälschlich als String. Das Mapping behält nun den originalen Pointer; der
erneute Nachtest bestätigte die fehlerfreie Scenegraph-Auswahl mehrerer
Fencepoints im Toolkit-Tree.

________________________________________________________________________________

## T24 – Fence-Umrandung und Transformvalidierung

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Temporäre Fence-Previews laden, Toolkit schliessen und mit bestehenden Previews erneut öffnen.
- [x] Sicherstellen, dass seit dem Laden keine Placeable-Transforms verändert wurden.

Durchführung:

- [x] Einen normalen Fence und einen Stallzaun im Toolkit-Tree auswählen.
- [x] `Validate Data` ohne vorherige Transformänderung ausführen.
- [x] Danach einen normalen Placeable-Transform sichtbar verändern und erneut validieren.

Erwartetes Ergebnis:

- [x] Die cyan-blaue Umrandung erscheint nach dem erneuten Öffnen für beide Zauntypen.
- [x] Unveränderte Placeables erzeugen keine `TRANSFORM_CHANGED`-Warnung.
- [x] Äquivalente Euler-Rotationen wie `270°` und `-90°` werden als gleiche Ausrichtung erkannt.
- [x] Die sichtbare Teständerung erzeugt weiterhin genau eine passende `TRANSFORM_CHANGED`-Warnung mit Auslöser, XML-/Scenegraph-Werten und Differenz.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

Teilprüfung am 2026-07-25: Die cyan-blaue Fence-Umrandung funktioniert nach
dem erneuten Öffnen wieder. Der erste Quaternion-Vergleich erzeugte wegen
Gleitkommarundung 40 falsche Transformwarnungen. Die Toleranz wurde auf
`0.1°` korrigiert und die Konsolenausgabe um konkrete Differenzwerte ergänzt;
der Nachtest erzeugte danach keine falschen Transformwarnungen mehr. Die
Kontrollprobe mit einer echten Placeable-Transformänderung erzeugte die
erwartete Warnung.

________________________________________________________________________________

## T25 – Ungespeicherte Preview-Änderungen vor Clear und Close schützen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Ein normales Placeable verschieben und einen Fencepoint bewegen.
- [x] Für einen zweiten Fencepoint `Update Fence Preview` ausführen, aber noch nicht speichern.

Durchführung:

- [x] `Clear All Previews` ausführen und zuerst Speichern, danach Verwerfen testen.
- [x] Toolkit mit einer weiteren ungespeicherten Placeable-Änderung schliessen.
- [x] Nach dem Clear ohne temporären Preview-Root erneut validieren.
- [x] Bei ausgewähltem Placeable die `placeables.xml` extern zurücksetzen und `Reload XML Data` ausführen.

Erwartetes Ergebnis:

- [x] Ein noch nicht übernommener Fencepoint wird beim bestätigten Speichern automatisch übernommen und blockiert Clear nicht.
- [x] Speicherbare Transform- und Fencepoint-Änderungen werden vor Clear und beim Schliessen zum Speichern angeboten.
- [x] Speichern erfolgt vor dem Löschen mit Backup; bei einem Fehler bleiben die Preview-Nodes erhalten.
- [x] Verwerfen benötigt nach der abgelehnten Speicherabfrage eine zweite Bestätigung.
- [x] Nach bewusstem Clear entstehen keine einzelnen `MISSING_PREVIEW`-Warnungen für temporäre Placeables.
- [x] Echte Preplaced-Nodes bleiben indexiert und werden weiterhin validiert.
- [x] Der Reload entfernt alte Preview-Nodes sicher, baut alle Vorschauen neu auf und stellt die weiterhin gültige Auswahl ohne Absturz wieder her.

Bemerkungen:

Ausgangsfehler am 2026-07-25: `Clear All Previews` löschte einen geänderten
Placeable-Preview ohne Speicherabfrage. Die Änderung ging verloren; die
anschliessende Validierung meldete 43 erwartungsgemäss nicht mehr geladene
temporäre Vorschauen einzeln als Warnung. Der Schutzworkflow wurde danach
ergänzt; der Nachtest ist offen.

Der erste Nachtest blockierte rohe Fencepoint-Bewegungen korrekt. Nach einem
externen Zurücksetzen der `placeables.xml` stürzte GE beim anschliessenden
`Reload XML Data` ohne Lua-Stack mitten im Preview-Laden ab. Der Reload wurde
daraufhin als geschützte Rebuild-Phase umgesetzt: Auswahl und
Selection-Monitor ruhen, der selektierte alte Preview-Node wird vor dem
Löschen abgewählt und der Tree erst nach dem vollständigen Laden aktualisiert.
Eine im neuen Cache weiterhin gültige Toolkit-Auswahl wird danach auf den neu
geladenen Node gesetzt. Close warnt nur noch in der Konsole; es startet keinen
asynchronen Schreibvorgang. Der Nachtest mit ausgewähltem Placeable und extern
zurückgesetzter XML war erfolgreich. Das GE-Log bestätigt `48 loaded, 44
existing, 0 failed`, die Auswahl von `placeable:66` und keine neuen
Lua-Fehler. Die übrigen Clear-/Close-Prüfungen sind noch offen.

Die Speicherabfrage vor `Clear All Previews` erschien im nächsten Nachtest
zuverlässig. Beim Schliessen fehlte sie jedoch, und `Sync all` meldete für jede
Fence-Vorschau irreführend, dass Fence-Geometrie nicht als Placeable-Transform
gespeichert werden könne. Close fragt speicherbare Transform- und übernommene
Fencepoint-Änderungen nun wieder ab, ohne beim Cache-Refresh auf das geschlossene
Fenster zuzugreifen. Der globale Speicherworkflow wurde danach erweitert:
Rohe Fencepoint-Bewegungen werden beim Speichern automatisch übernommen und
können gemeinsam aus mehreren Zäunen gespeichert werden. Der vollständige
Nachtest wurde am 2026-07-26 bestanden.

________________________________________________________________________________

## T26 – Fencepoints aus mehreren Zäunen direkt speichern

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Mindestens zwei normale Zäune oder Stallzäune mit bearbeitbaren Steuerpunkten laden.
- [x] Ausgangswerte der betroffenen Segmentkoordinaten in `placeables.xml` sichern.

Durchführung:

- [x] Mehrere Fencepoints in mindestens zwei verschiedenen Zäunen verschieben.
- [x] `Update Fence Preview` nicht ausführen.
- [x] Einen beliebigen Nicht-Fence-Node auswählen oder die Scenegraph-Auswahl leeren.
- [x] `Save All Changes` ausführen.

Erwartetes Ergebnis:

- [x] Alle verschobenen Fencepoints werden unabhängig von der Auswahl erkannt.
- [x] Die Zaungeometrie wird automatisch aus den verschobenen Punkten aktualisiert.
- [x] Alle betroffenen `start`-/`end`-Koordinaten werden mit einem gemeinsamen Fencepoint-Backup gespeichert.
- [x] Gate-Paare behalten ihre feste Breite; inkonsistente Gate-Bewegungen brechen den Schreibvorgang mit einer konkreten Konsolenmeldung ab.
- [x] Nicht betroffene Placeable- und Fence-Einträge bleiben unverändert.
- [x] Konsole und Status nennen die Anzahl gespeicherter Transforms und Fencepoints; es erscheint kein Erfolgsfenster.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-07-25 im GE erfolgreich bestätigt. Das Log weist zweimal `2 fence point(s) from 2 fence(s)` mit je einem gemeinsamen Backup sowie `Saved all changes: 0 placeable transform(s), 2 fence point(s)` aus.
- Der anschliessende Smoke-Test endete mit `17 bestanden, 0 fehlgeschlagen, 1 übersprungen`; der Preview-Lifecycle-Test wurde wegen vorhandener Benutzer-Previews erwartungsgemäss übersprungen.

________________________________________________________________________________

## T27 – Fehlende Savegame-Placeables importieren

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Map- und Savegame-`placeables.xml` sichern.
- [x] Fehlende oder doppelte `uniqueId`s in beiden Dateien ausschliessen.
- [x] Mindestens einen bereits vorhandenen und zwei nur im Savegame vorhandene Einträge bestimmen; einer davon enthält Sub-Tags.

Durchführung:

- [x] In der Toolbar unter `Add Placeable` auf `Import Savegame` klicken und die Savegame-`placeables.xml` auswählen.
- [x] Vorschau mit aktuellen Map-, Map-only-, Savegame- und Import-Einträgen kontrollieren und bestätigen.
- [x] Map-XML, Backup, Toolkit-Tree, Vorschauen und Konsole prüfen.
- [x] Dieselbe Savegame-Datei ein zweites Mal importieren.
- [x] Toolkit neu öffnen und prüfen, dass der Savegame-Dialog im zuletzt verwendeten Verzeichnis startet.

Erwartetes Ergebnis:

- [x] Vor dem ersten Schreibzugriff wird genau ein zentrales Backup erstellt.
- [x] Nur fehlende `uniqueId`s werden in ursprünglicher Savegame-Reihenfolge angehängt.
- [x] Sub-Tags und alle übrigen Attribute der importierten Einträge entsprechen der Savegame-Datei.
- [x] `age`, `price` und `farmId` wurden im gesamten importierten Teilbaum nicht übernommen; am Placeable-Wurzelknoten ist `boughtWithFarmlandOverwrite="true"` gesetzt.
- [x] Bereits vorhandene Map-Einträge bleiben strukturell unverändert.
- [x] Cache, Tree und Vorschauen werden nach dem Import neu aufgebaut.
- [x] Fehlende Mod-Abhängigkeiten werden nach dem Import in der `modDesc.xml` ergänzt.
- [x] Der zweite Import meldet keine fehlenden Einträge, erzeugt keine Duplikate und kein Backup.
- [x] Fehlende oder doppelte IDs sowie identische Quell-/Zieldateien brechen ohne XML-Änderung ab.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Nachtest vom 2026-07-28: Alle übrigen T27-Punkte waren erfolgreich. Bei einem
  importierten Placeable blieb jedoch `productionPoint.storage#farmId="1"`
  erhalten.
- Der anschliessende Nachtest bestätigte die rekursive Filterkorrektur ohne
  `farmId` sowie die Ergänzung der fehlenden Mod-Abhängigkeiten. T27 ist damit
  vollständig bestanden.

________________________________________________________________________________

________________________________________________________________________________

## T28 – Ausgewähltes Placeable sicher löschen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Ein temporär geladenes Mod-Placeable und ein entbehrliches echtes Preplaced-Placeable bestimmen.
- [x] Map-I3D und `placeables.xml` zusätzlich manuell sichern.

Durchführung:

- [x] Temporäres Placeable im Toolkit auswählen und `Delete Selected Object` anklicken.
- [x] Name, `uniqueId` und XML-Index kontrollieren, zuerst abbrechen und danach erneut bestätigen.
- [x] Backup, XML, Tree, Vorschau und Konsole prüfen.
- [x] Den Vorgang mit dem entbehrlichen Preplaced-Placeable wiederholen und die Map speichern.

Erwartetes Ergebnis:

- [x] Abbruch verändert weder XML noch Scenegraph.
- [x] Vor jeder bestätigten XML-Löschung wird genau ein zentrales Backup erstellt.
- [x] Genau der ausgewählte XML-Teilbaum wird entfernt; alle übrigen Einträge bleiben strukturell unverändert und rücken lückenlos nach.
- [x] Die temporäre Vorschau verschwindet nach dem Reload.
- [x] Beim Preplaced-Placeable werden XML-Eintrag und realer Scenegraph-Node samt Kindern entfernt.
- [x] Fehlende oder doppelte `uniqueId`s sowie ein nicht verfügbarer Preplaced-Node blockieren die Aktion vor dem Schreiben.
- [x] Nach Map-Save und GE-Neustart bleibt das gelöschte Preplaced-Placeable entfernt.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-07-29 vollständig bestanden. Abbruch, Backups, XML-Löschung,
  lückenlos unveränderte Resteinträge, Preview-Reload und das Löschen eines
  echten Preplaced-Nodes wurden bestätigt. Nach Map-Save und GE-Neustart blieb
  das Preplaced-Placeable entfernt; es traten keine neuen Lua-Fehler auf.
- Danach wurde der Löschworkflow um den Dependency-Abgleich für Mod-Placeables
  erweitert. Der automatisierte Löschtest prüft diesen Aufruf nun mit; der
  erneute Testlauf war erfolgreich.

________________________________________________________________________________

________________________________________________________________________________

________________________________________________________________________________

## T29 – Jump to bewegt nur die Kamera

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Toolkit mit mindestens einem geladenen normalen Placeable, Fencepoint und echten Preplaced-Placeable öffnen.
- [x] `Jump to` zunächst deaktivieren.

Durchführung:

- [x] Nacheinander Einträge im Toolkit-Tree auswählen und die Kamera beobachten.
- [x] `Jump to` aktivieren und dieselben Einträge erneut auswählen.
- [x] Toolkit schliessen, erneut öffnen und den gespeicherten Checkbox-Zustand prüfen.
- [x] `Jump to` wieder deaktivieren und die Tree-/Scenegraph-Auswahl in beide Richtungen prüfen.

Erwartetes Ergebnis:

- [x] Bei deaktiviertem `Jump to` bewegt sich die Kamera nicht.
- [x] Bei aktiviertem `Jump to` rahmt die Kamera das gewählte Placeable, den Fencepoint oder die Preplaced-Parent-Gruppe ein.
- [x] Die Checkbox verändert weder die Scenegraph-Auswahl noch die bidirektionale Auswahlsynchronisierung.
- [x] Der Checkbox-Zustand bleibt nach dem erneuten Öffnen erhalten.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-07-29 vollständig bestanden. Der Kamera-Sprung, der deaktivierte
  Zustand, Placeables, Fencepoints, Preplaced-Parent-Gruppen, die unabhängige
  Auswahlsynchronisierung, die persistierte Einstellung und das GE-Log wurden
  bestätigt.
- Die Checkbox war optisch zu unauffällig und erhielt danach eine hellblaue
  Hintergrundfläche.
- Der gleichzeitig ausgeführte Smoke-Test endete mit
  `24 bestanden, 1 fehlgeschlagen, 0 übersprungen`; Ursache war der im
  synthetischen UI-Modell absichtlich fehlende Preview-Index. Der Nil-Fall wurde
  korrigiert; der erneute Lauf bestand mit
  `25 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

________________________________________________________________________________

________________________________________________________________________________

________________________________________________________________________________

## T30 – Atomare XML-Transaktion für Save All

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Aktuelle Map-I3D und `placeables.xml` manuell sichern.
- [x] Toolkit mit mindestens zwei normalen Placeable-Previews und einem bearbeitbaren Zaun öffnen.
- [x] Anzahl und Zeitstempel der vorhandenen Toolkit-Backups notieren.

Durchführung:

- [x] Zwei Placeable-Transforms und mindestens einen Fencepoint verändern.
- [x] `Save All Changes` einmal ausführen und Statuszeile, Konsole, Backup-Ordner sowie XML-Diff prüfen.
- [x] `Lua/Testing/Test.lua` ausführen.
- [x] GE-Log ab dem Start des Nachtests auf neue Lua-Fehler prüfen.

Erwartetes Ergebnis:

- [x] Für die gemischte Mehrfachänderung entsteht genau ein neues Toolkit-Backup.
- [x] Die Konsole meldet eine atomare XML-Transaktion mit den korrekten Transform-, Metadaten- und Fencepoint-Zahlen.
- [x] Alle Änderungen stehen gemeinsam in der `placeables.xml`; nicht betroffene XML-Teilbäume bleiben unverändert.
- [x] Ein weiterer `Save All Changes` ohne neue Änderung schreibt nichts erneut.
- [x] Der Smoke-Test endet mit `27 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- [x] Der synthetische Transaktionstest bestätigt genau einen Schreib-Handle, genau einen Save und den automatischen Restore nach fehlgeschlagener Nachverifikation.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-07-31 vollständig bestanden. `Save All Changes` schrieb zwei
  Placeable-Transforms und einen Fencepoint gemeinsam mit genau einem Backup.
  Der unveränderte Folgesave meldete keine Änderungen. Nach einem ersten
  erwarteten Skip wegen vorhandener Benutzer-Previews wurden diese bewusst
  entfernt; der vollständige Wiederholungslauf bestand mit
  `27 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Der atomare Smoke-Test und
  das GE-Log zeigten keine neuen Lua-Fehler.

________________________________________________________________________________

## T31 – Hilfs-Nodes, Preplaced-Parent und Ergebnisdialoge

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Toolkit mit einem normalen Placeable öffnen, das mindestens einen der Nodes `aiSpline`, `pipeEffect` oder `pipeEffectSmoke` enthält.
- [x] Ein bestehendes Preplaced-Placeable mit bekanntem Scenegraph-Parent und mindestens einem dieser Hilfs-Nodes bereitstellen.
- [x] GE-Log ab Testbeginn abgrenzen.

Durchführung:

- [x] Toolkit öffnen beziehungsweise `Reload XML Data` ausführen und die Sichtbarkeit der vorhandenen Hilfs-Nodes bei normalen sowie echten Preplaced-Objekten prüfen.
- [x] Einen untergeordneten Node des bestehenden Preplaced-Placeables auswählen und `Add Placeable (Reference)` oder `Add Placeable (Import)` starten.
- [x] Die Parent-Bestätigung abbrechen, ohne ein neues Placeable zu erstellen.
- [x] `Validate`, `Add Missing Unique IDs` ohne fehlende IDs, `Update Dependencies` und `Reset Window Size` einzeln prüfen.
- [x] `Lua/Testing/Test.lua` ausführen.

Erwartetes Ergebnis:

- [x] Nodes mit den exakten Namen `aiSpline`, `pipeEffect` und `pipeEffectSmoke` sind rekursiv unsichtbar; ähnlich benannte reguläre Nodes bleiben unverändert.
- [x] Das Toolkit selektiert automatisch den direkten Parent des bestehenden Preplaced-Placeables und nennt ihn im Bestätigungsdialog.
- [x] Temporäre Toolkit-Nodes bleiben weiterhin als Parent gesperrt.
- [x] Reine Erfolgs- und Ergebnisaktionen zeigen kein Meldungsfenster; Statuszeile und Konsole enthalten das Resultat.
- [x] Sicherheitsbestätigungen, die Preplaced-Parent-Bestätigung und echte Fehlerdialoge bleiben sichtbar.
- [x] Der Smoke-Test endet mit `28 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-07-31 vollständig bestanden. Die drei Hilfs-Nodes waren bei normalen
  und echten Preplaced-Objekten unsichtbar, der direkte Parent wurde bei einer
  Preplaced-Kindauswahl automatisch selektiert und korrekt bestätigt, und
  temporäre Toolkit-Nodes blieben als Parent gesperrt. Reine Ergebnisaktionen
  verwendeten Statuszeile und Konsole; Sicherheitsbestätigungen und echte
  Fehlerdialoge blieben sichtbar. Zwei vollständige Smoke-Testläufe endeten
  jeweils mit `28 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im GE-Log
  traten keine neuen Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T32 – Mehrfeld-RiceField und Preplaced-Debuggeometrie

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Basegame-Map AS mit dem RiceField-Eintrag öffnen, der zwei `field`-Blöcke enthält.
- [x] Ein echtes Preplaced-Objekt mit den Geschwistergruppen `placeable` und `props` bereitstellen.

Durchführung:

- [x] Toolkit neu laden und beim Mehrfeld-RiceField beide Feldkonturen und Pumpen prüfen.
- [x] `Debug Draw` aktivieren und die Bounding-Box eines echten Preplaced-Objekts prüfen.
- [x] `Lua/Testing/Test.lua` ausführen.

Erwartetes Ergebnis:

- [x] Pro `field`-Block erscheint genau eine Pumpe auf `worldHeight` am Mittelpunkt der jeweiligen ersten Feldkante.
- [x] Die Preplaced-Bounding-Box verwendet ausschliesslich den direkten `placeable`-Teilbaum; `props` und andere Geschwistergruppen bleiben ausgeschlossen.
- [x] Der Smoke-Test endet mit `29 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-08-01 vollständig bestanden. Die Map-AS-Vorschau zeigte beim
  RiceField mit zwei `field`-Blöcken je eine korrekt zugeordnete Pumpe. Die
  Debug-Box echter Preplaced-Objekte verwendete nur den direkten
  `placeable`-Teilbaum. Der vollständige Smoke-Test endete mit `29 bestanden,
  0 fehlgeschlagen, 0 übersprungen`; im relevanten GE-Logabschnitt traten keine
  neuen Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T33 – Einheitliche Placeable-Geometrie für Debug-Boxen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Eine normale Vorschau und ein echtes Preplaced-Objekt mit direktem `placeable`-Teilbaum sowie weiteren Geschwistergruppen laden.

Durchführung:

- [x] `Debug Draw` aktivieren und die Bounding-Box beider Objekte prüfen.
- [x] `Lua/Testing/Test.lua` ausführen.

Erwartetes Ergebnis:

- [x] Beide Bounding-Boxes verwenden ausschliesslich den direkten `placeable`-Teilbaum.
- [x] `props`, `aiSplines`, `dynamicallyLoadedParts` und andere Geschwistergruppen bleiben ausgeschlossen.
- [x] Der Smoke-Test endet mit `29 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-08-01 vollständig bestanden. Die visuelle Kontrolle bestätigte bei
  normalen und echten Preplaced-Objekten eine Bounding-Box ausschliesslich aus
  dem direkten `placeable`-Teilbaum. Der Smoke-Test endete mit `29 bestanden,
  0 fehlgeschlagen, 0 übersprungen`; im relevanten GE-Logabschnitt traten keine
  neuen Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T34 – Spielkonforme Transformpräzision

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Ein normales Placeable mit speicherbarem Transform laden und den XML-Eintrag vor dem Test sichern.
- [x] Die geöffnete Savegame-`placeables.xml` als Formatvergleich bereithalten.

Durchführung:

- [x] Toolkit öffnen beziehungsweise `Reload XML Data` ausführen und ohne Scenegraph-Änderung direkt `Save All Changes` anklicken.
- [x] Position und Rotation im Scenegraph ändern und `Save Selected Changes` oder `Save All Changes` ausführen.
- [x] Den gespeicherten XML-Eintrag prüfen und denselben Transform nochmals speichern.
- [x] `Lua/Testing/Test.lua` ausführen.

Erwartetes Ergebnis:

- [x] Direkt nach dem Öffnen oder Reload wird keine Transformänderung gefunden; äquivalente `180`-/`-180`-Eulerwerte gelten als unverändert.
- [x] `position` besitzt pro Komponente genau drei Dezimalstellen.
- [x] `rotation` besitzt pro Komponente genau zwei Dezimalstellen.
- [x] Der identische Folgesave meldet keine erneute Transformänderung.
- [x] Der Smoke-Test endet mit `29 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-08-01 vollständig bestanden. Die gespeicherten Transformwerte
  entsprachen der Savegame-Referenz mit drei Dezimalstellen für `position` und
  zwei für `rotation`. Direkt nach Öffnen beziehungsweise Reload sowie beim
  identischen Folgesave wurden keine Änderungen gefunden. Äquivalente
  `180`-/`-180`-Eulerwerte lösten keine Scheinspeicherung mehr aus. Der
  vollständige Smoke-Test endete mit `29 bestanden, 0 fehlgeschlagen, 0
  übersprungen`; im relevanten GE-Logabschnitt traten keine neuen
  Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T35 – Fahrzeug-Dependencies bei Placeable-Abgleich schützen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] In `modDesc.xml` eine von `vehicles.xml` benötigte Mod-Dependency kontrollieren.
- [x] Zwei Test-Placeables desselben anderen Mods sowie deren Dependency bereithalten.
- [x] Sicherung beziehungsweise Diff von `modDesc.xml` und `placeables.xml` erstellen.

Durchführung:

- [x] `Validate` und danach `Update Dependencies` ausführen; `modDesc.xml` vergleichen.
- [x] Das erste der beiden Test-Placeables mit `Delete Selected Object` entfernen.
- [x] Das zweite Test-Placeable entfernen und `modDesc.xml` erneut vergleichen.
- [x] `Lua/Testing/Test.lua` ausführen.

Erwartetes Ergebnis:

- [x] Die Fahrzeug-Dependency bleibt bei allen Schritten unverändert erhalten.
- [x] `Validate` meldet die Fahrzeug-Dependency nicht als `UNUSED_DEPENDENCY`.
- [x] Eine fehlende Fahrzeug-Dependency aus `vehicles.xml` wird ergänzt.
- [x] Das manuelle Dependency-Update entfernt keine unbekannte bestehende Dependency.
- [x] Nach der ersten Löschung bleibt die Placeable-Dependency erhalten.
- [x] Nach der zweiten Löschung wird nur die Dependency des gelöschten Placeable-Mods entfernt.
- [x] Der Smoke-Test endet ohne Fehler oder ungeklärte Übersprünge.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-08-02 vollständig bestanden. Fahrzeug- und unbekannte Dependencies
  blieben erhalten; die gezielte Placeable-Dependency wurde erst entfernt, als
  weder ein weiteres Placeable noch ein Fahrzeug sie benötigte. Der GE-Smoke-Test
  endete mit `29 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten
  GE-Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.

## T36 – Offizielle Preplaced-Benutzerattribute ergänzen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Einen Preplaced-Root mit `onCreate = Placeable.onCreate`, aber ohne passenden Eintrag in `placeables.xml`, weitere offizielle Attribute oder `aiSplines`-Node vorbereiten.
- [x] Ein eindeutig über `uniqueId` oder `xmlFilename` zuordenbares Preplaced-Placeable mit fehlendem `onCreate` vorbereiten.
- [x] An einem zweiten Preplaced-Placeable kontrollierte bestehende offizielle Werte als Vergleich festhalten.

Durchführung:

- [x] Toolkit öffnen beziehungsweise `Reload XML Data` ausführen.
- [x] Die Benutzerattribute beider Preplaced-Roots im Scenegraph kontrollieren.
- [x] Einen zuvor leeren Stringwert bearbeiten und nochmals `Reload XML Data` ausführen.
- [x] Bei einem eindeutig zugeordneten Preplaced-Placeable `customImageFilename` setzen und `Save Selected Changes` ausführen.
- [x] Danach `customImageFilename` leeren und erneut `Save Selected Changes` ausführen.
- [x] `customImageFilename` nochmals setzen und zusammen mit einer weiteren Änderung über `Save All Changes` speichern.
- [x] `Lua/Testing/Test.lua` ausführen.

Erwartetes Ergebnis:

- [x] Alle sechs offiziellen Attribute `onCreate`, `xmlFilename`, `uniqueId`, `boughtWithFarmlandOverwrite`, `customImageFilename` und `aiSplines` sind vorhanden.
- [x] Fehlende XML-Bezüge und ein fehlender `aiSplines`-Node ergeben editierbare leere Strings beziehungsweise `false`.
- [x] Kein bereits vorhandenes offizielles Benutzerattribut wird überschrieben.
- [x] Der manuell bearbeitete Benutzerattributwert bleibt beim Toolkit-Reload unverändert.
- [x] Ein gesetztes `customImageFilename` wird als `.customImage#filename` gespeichert; ein leerer Wert entfernt den vollständigen `customImage`-Knoten wieder.
- [x] `Save All Changes` speichert denselben Wert über die gemeinsame atomare Transaktion.
- [x] Nicht bearbeitete Metadaten des Preplaced-Eintrags bleiben unverändert.
- [x] `position` und `rotation` werden weder als Benutzerattribute noch in `placeables.xml` angelegt oder verändert.
- [x] Der Smoke-Test endet ohne Fehler oder ungeklärte Übersprünge.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-08-02 vollständig bestanden. Nach der Korrektur wird beim Leeren von
  `customImageFilename` auch der vollständige `<customImage/>`-Knoten entfernt;
  alle übrigen Attribut-, Speicher-, Transform-, Smoke- und GE-Log-Prüfungen
  waren ebenfalls erfolgreich.

________________________________________________________________________________

## T37 – Blaue Zaunmarkierung bei leerer GE-Auswahl entfernen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Einen geladenen Zaun oder einen seiner sichtbaren Kontrollpunkte auswählen und die blaue Markierung kontrollieren.

Durchführung:

- [x] Die GE-Auswahl vollständig aufheben.
- [x] Einen beliebigen Scenegraph-Node ausserhalb des Toolkits auswählen.
- [x] Den Zaun danach erneut auswählen und nochmals abwählen.
- [x] `Lua/Testing/Test.lua` ausführen.

Erwartetes Ergebnis:

- [x] Die blaue Zaunmarkierung verschwindet unmittelbar bei leerer GE-Auswahl.
- [x] Die blaue Markierung bleibt auch bei Auswahl eines toolkitfremden Nodes entfernt.
- [x] Die interne Placeable- und Fencepoint-Auswahl bleibt nach dem Abwählen nicht gesetzt.
- [x] Eine erneute Zaun- oder Kontrollpunktauswahl wird weiterhin korrekt blau dargestellt.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-08-02 vollständig bestanden. Leere Auswahl, toolkitfremder Node,
  erneute Zaunauswahl, Smoke-Test und GE-Log waren erfolgreich.

________________________________________________________________________________

## T38 – Optionales canBeDeletedOverwrite verwalten

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Ein normales Placeable und ein echtes Preplaced-Placeable ohne `canBeDeletedOverwrite` in Node und `placeables.xml` vorbereiten.
- [x] Beim Preplaced-Placeable `boughtWithFarmlandOverwrite="true"` im XML setzen und das Benutzerattribut vor dem Laden am Scenegraph-Root entfernen.
- [x] Aktuelle Fenstergrösse sowie die GE-Logposition vor dem Test festhalten.

Durchführung:

- [x] Toolkit öffnen und beide Placeables nacheinander auswählen.
- [x] Prüfen, dass das fehlende Attribut beim Laden nicht automatisch am jeweiligen Scenegraph-Node ergänzt wird.
- [x] Checkbox deaktivieren und `Add / Update Attribute` am normalen Placeable ausführen.
- [x] Checkbox aktivieren und `Add / Update Attribute` am normalen Placeable erneut ausführen.
- [x] Den vorhandenen Scenegraph-Wert manuell ändern und über `Save Selected Changes` sowie `Save All Changes` synchronisieren.
- [x] `Delete Attribute` am normalen Placeable ausführen.
- [x] Hinzufügen mit `false`, Aktualisieren mit `true` und Löschen am echten Preplaced-Placeable wiederholen.
- [x] An einer normalen Vorschau `canBeDeletedOverwrite="false"` setzen, eine weitere Metadatenänderung erzeugen und `Clear Preview Nodes` mit Speichern bestätigen.
- [x] Toolkit mehrfach schliessen und wieder öffnen; dabei die Logwerte `requested` und `initialized` vergleichen.
- [x] `Lua/Testing/Test.lua` ausführen.

Erwartetes Ergebnis:

- [x] Die Checkbox bestimmt ausschliesslich den zu setzenden Boolean-Wert; deaktiviert schreibt ausdrücklich `false`, aktiviert schreibt `true`.
- [x] `Add / Update Attribute` ergänzt oder aktualisiert das Attribut am Scenegraph-Node und im eindeutig zugeordneten XML-Eintrag mit genau einem Backup.
- [x] Normale Vorschauen verwenden `mpt01_canBeDeletedOverwrite`; echte Preplaced-Roots verwenden `canBeDeletedOverwrite` ohne Toolkit-Präfix.
- [x] Das fehlende Preplaced-Benutzerattribut `boughtWithFarmlandOverwrite` wird mit dem vorhandenen XML-Wert `true` ergänzt und nicht vorzeitig mit dem Standardwert `false` belegt.
- [x] Ein vorhandener, manuell geänderter Scenegraph-Wert wird von den normalen Speicherpfaden in die XML übernommen.
- [x] `Delete Attribute` entfernt das Attribut vollständig aus Scenegraph und XML; ein anschliessender Reload legt es nicht erneut an.
- [x] `Clear Preview Nodes` speichert die übrige Metadatenänderung trotz explizitem `canBeDeletedOverwrite="false"`, verifiziert sie ohne Rollback und löscht danach die Vorschauen.
- [x] Beim echten Preplaced-Eintrag werden `position` und `rotation` weder angelegt noch verändert.
- [x] Andere Metadaten und XML-Teilbäume bleiben unverändert.
- [x] Die neue Toolbar-Gruppe ist vollständig sichtbar; das Fenster wächst beim wiederholten Öffnen nicht und `requested`/`initialized` bleiben plausibel.
- [x] Der Smoke-Test endet mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-08-02 vollständig bestanden. Fehlendes Attribut, explizites `false`
  und `true`, beide Scenegraph-Namensvarianten, manuelle Metadatensynchronisierung,
  vollständige Löschung, Preplaced-Transformschutz und das korrekte Laden von
  `boughtWithFarmlandOverwrite="true"` wurden bestätigt. `Clear Preview Nodes`
  speicherte die Metadatenänderung und löschte danach 48 Vorschauen. Das Fenster
  blieb bei wiederholtem Öffnen mit `requested 1469 × 1140` und `initialized
  1469 × 1140` stabil. Der finale Smoke-Test endete mit `30 bestanden, 0
  fehlgeschlagen, 0 übersprungen`; im relevanten Logabschnitt traten keine neuen
  Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T39 – Externe Attributentfernung und verlustfreies Löschen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Ein normales und ein echtes Preplaced-Placeable mit `canBeDeletedOverwrite` in Scenegraph und XML vorbereiten.
- [x] Zwei weitere temporäre Placeable-Vorschauen mit eindeutigen `uniqueId`s laden.

Durchführung:

- [x] `canBeDeletedOverwrite` bei beiden Test-Placeables extern aus der XML entfernen und `Reload XML Data` ausführen.
- [x] Eine temporäre Vorschau sichtbar verschieben, ohne sie zu speichern.
- [x] Die andere temporäre Vorschau über `Delete Selected Object` löschen.
- [x] Prüfen, dass danach der nächste sichtbare Nachbareintrag beziehungsweise am Listenende der vorherige im Toolkit-Tree ausgewählt ist.
- [x] Position der verschobenen Vorschau und deren Änderungsstatus kontrollieren; danach `Save All Changes` ausführen.
- [x] XML, Scenegraph und GE-Log prüfen sowie `Lua/Testing/Test.lua` ausführen.

Erwartetes Ergebnis:

- [x] `canBeDeletedOverwrite` ist nach dem Reload bei normaler Vorschau und echtem Preplaced-Root aus dem Scenegraph entfernt.
- [x] Beim Löschen wird nur die gewählte Vorschau inklusive zugehöriger Hilfsvorschauen entfernt.
- [x] Der erwartete Nachbareintrag ist im Toolkit-Tree und im Scenegraph ausgewählt.
- [x] Die ungespeicherte Position der anderen Vorschau bleibt im Scenegraph unverändert und wird weiterhin als Änderung erkannt.
- [x] `Save All Changes` schreibt diese erhaltene Position mit drei Dezimalstellen korrekt in den durch `uniqueId` neu zugeordneten XML-Eintrag.
- [x] Der gelöschte XML-Eintrag bleibt entfernt; andere XML-Teilbäume und Metadaten bleiben unverändert.
- [x] Der Smoke-Test endet mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- [x] Im GE-Log treten keine neuen Lua-Fehler auf.

Bemerkungen:

- Am 2026-08-02 vollständig bestanden. Extern entfernte
  `canBeDeletedOverwrite`-Attribute verschwanden nach dem Reload aus normaler
  Vorschau und echtem Preplaced-Root. Beim gezielten Löschen blieb die
  ungespeicherte Verschiebung der anderen Vorschau erhalten und wurde danach
  korrekt gespeichert; Toolkit-Tree und Scenegraph wählten den erwarteten
  Nachbareintrag. Der Smoke-Test bestand mit `30 bestanden, 0 fehlgeschlagen,
  0 übersprungen`; im relevanten Logabschnitt traten keine neuen
  Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T40 – Lokale Zaun-Preview-Transforms

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Einen normalen Zaun mit mindestens einem abgewinkelten `fencePoint_*_joint` laden.
- [x] Zaunvorschau nach der erweiterten Anpassung neu laden.

Durchführung:

- [x] Rotation eines `fencePoint_*_joint` und seines sichtbaren Poles prüfen; Punkt verschieben und `Update Fence Preview` ausführen.
- [x] Rotation eines `fencePoint_*_start`, des normalen `mptPreview_*`-Roots und der zugehörigen Pole kontrollieren.
- [x] Position von `fenceGeometry` vor und nach einer Punktverschiebung kontrollieren.
- [x] `Lua/Testing/Test.lua` ausführen und GE-Log auf neue Lua-Fehler prüfen.

Erwartetes Ergebnis:

- [x] `fencePoint_*_joint` übernimmt die korrekte Pole-Rotation ohne doppelte sichtbare Rotation und aktualisiert sie nach dem Verschieben.
- [x] `fencePoint_*_start` übernimmt dieselbe lokale Pole-Ausrichtung.
- [x] Der normale `mptPreview_*`-Root steht am ersten Zaunpunkt und folgt der Rotation des ersten Segments.
- [x] `fenceGeometry` bleibt lokal bei Position `0 0 0`; Geometrie, Terrainanpassung und XML-Koordinaten bleiben korrekt.

Bemerkungen:

- Am 2026-08-03 vollständig bestanden. Die manuellen GE-Prüfungen bestätigten Joint-, Startpunkt-, Preview-Root- und `fenceGeometry`-Transforms. Nach der Korrektur des synthetischen Preview-Parents bestanden zwei vollständige Smoke-Testläufe mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

________________________________________________________________________________

## T41 – Einheitlicher Preview-Aufbau für Stallzäune

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Einen Stallzaun mit mehreren Segmenten und mindestens einem inneren Kontrollpunkt laden.

Durchführung:

- [x] Root-Position/-Rotation sowie `fenceGeometry`-Transform mit einem normalen Zaun vergleichen.
- [x] Einen erlaubten inneren Kontrollpunkt verschieben und `Update Fence Preview` ausführen.
- [x] Stallzaun-Root, offenen Endpunkt und Gate-Punkt zu verschieben versuchen.
- [x] `Lua/Testing/Test.lua` ausführen und GE-Log prüfen.

Erwartetes Ergebnis:

- [x] Der Stallzaun-Root steht am ersten Punkt und folgt der Rotation des ersten Segments; `fenceGeometry` bleibt lokal bei Position `0 0 0`.
- [x] Geometrie, Pole- und Punktrotationen werden wie beim normalen Zaun aufgebaut und nach einer erlaubten Punktänderung neu ausgerichtet.
- [x] Ganzzaun-Verschiebung, offene Endpunkte und Gate-Punkte bleiben für Stallzäune gesperrt.
- [x] XML-Koordinaten bleiben bis zum ausdrücklichen Speichern unverändert.

Bemerkungen:

- Am 2026-08-03 vollständig bestanden. Preview-Root, lokale `fenceGeometry`, Geometrie- und Punktrotationen sowie die Stallzaun-Bearbeitungssperren wurden im GE bestätigt. Der Smoke-Test bestand mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T42 – Ganzzaun-Rotation und Reset gesperrter Stallzaunpunkte

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Einen normalen `newFence` und einen Stallzaun mit gesperrtem Start- und Endpunkt laden.
- [x] Vor dem Test eine Kopie beziehungsweise einen Diff-Ausgangspunkt der `placeables.xml` bereitstellen.

Durchführung:

- [x] Den normalen `mptPreview_*`-Root deutlich verschieben und um die Y-Achse drehen; dabei Root, ersten Steuerpunkt, ersten sichtbaren Pole und Zaungeometrie beobachten.
- [x] `Save Selected Changes` ausführen, die gespeicherten `newFence.segment(*)#start/#end`-Werte prüfen und danach Vorschau beziehungsweise XML neu laden.
- [x] Einen einzelnen normalen `fencePoint_*_joint` verschieben und direkt speichern; Root- und Punkt-Transforms vor und nach dem Speichern vergleichen.
- [x] Den normalen Zaun erneut nur drehen und den Speichervorgang über `Save All Changes` wiederholen.
- [x] Ohne einen Punkt zu bewegen `Update Fence Preview` zuerst mit ausgewähltem Fencepoint und danach mit ausgewähltem `mptPreview_*`-Root ausführen.
- [x] Beim Stallzaun den gesperrten Startpunkt verschieben und rotieren, danach `Update Fence Preview` ausführen.
- [x] Den gesperrten Endpunkt verschieben und rotieren, danach direkt `Save Selected Changes` beziehungsweise `Save All Changes` ausführen.
- [x] Die normale Zaunvorschau mit einer ungespeicherten Root-Transformation über `Delete Selected Object` löschen.
- [x] Einen normalen Zaun als Ganzes ungespeichert verschieben beziehungsweise drehen und danach `Reload XML Data` ausführen.
- [x] `Lua/Testing/Test.lua` ausführen und das GE-Log ab Testbeginn auf neue Lua-Fehler prüfen.

Erwartetes Ergebnis:

- [x] Root, Steuerpunkte, sichtbare Pole, Geometrie und Debug-Umrandung des normalen Zauns bleiben beim Verschieben und Drehen deckungsgleich.
- [x] Einzelpunkt- und Ganzzaun-Speicherung lesen die aktuellen Weltpositionen der Steuerpunkt-Nodes direkt; Root, Steuerpunkte und Geometrie springen beim Speichern weder in Position noch Rotation.
- [x] Die Y-Rotation steht ausschliesslich in den direkt übernommenen Segmentkoordinaten; Metadaten und nicht betroffene XML-Teilbäume bleiben unverändert.
- [x] Nach Reload entspricht die normale Zaunvorschau exakt dem zuvor gespeicherten Zustand; ein unveränderter Folgesave schreibt nichts erneut.
- [x] `Update Fence Preview` baut die Geometrie auch ohne Bewegung neu auf; nach jedem erfolgreichen Zaunspeichern entspricht die sichtbare Geometrie sofort dem gespeicherten Modell.
- [x] Eine Gate-Ganzzaunrotation bleibt deckungsgleich; die blaue Umrandung wird nicht gespiegelt und der Root steht nach der Übernahme auf `0 / Y / 0` statt `-180 / Y / -180`.
- [x] Nach Reload und ohne weitere Bearbeitung werden beim Löschen keine Fencepoint-Verschiebungen erkannt.
- [x] Gesperrte Stallzaunpunkte springen bei Vorschauaktualisierung und vor dem Speichern automatisch auf ihre gültige Position und Rotation zurück.
- [x] Das Löschen verlangt nicht, die frühere Root-Position oder -Rotation manuell wiederherzustellen.
- [x] `Reload XML Data` verwirft einen ungespeicherten Ganzzaun-Transform nicht still, sondern bietet Speichern oder eine separate Verwerfbestätigung an.
- [x] X-/Z-Rotationen eines normalen Zaunroots werden automatisch entfernt, während Position und Y-Rotation erhalten bleiben; der Stallzaun-Root wird vollständig auf seinen gültigen Transform zurückgesetzt.
- [x] Versehentliche X-/Z-Rotationen eines Joint-Nodes werden vor Update beziehungsweise Speichern zurückgesetzt, ohne seine Position zu verändern.
- [x] `Save Selected Changes` speichert Fence-Änderungen ohne zusätzliche Ja/Nein-Bestätigung; Backup, Status und Konsolenausgabe bleiben erhalten.
- [x] Der Smoke-Test besteht vollständig und im relevanten GE-Log treten keine neuen Lua-Laufzeitfehler auf.

Bemerkungen:

- Teilweise ausgeführt und fehlgeschlagen: Beim Speichern sprang der normale Zaun deutlich vom `mptPreview_*`-Root weg, reine Rotation konnte nicht über `Save All Changes` gespeichert werden und die Root-Rotation entsprach danach nicht mehr dem Startpunkt. Der Speicherpfad wurde daraufhin auf direkt gelesene Scenegraph-Weltpositionen ohne Preview-Neuaufbau umgestellt; der Nachtest ist offen.
- Zweiter Teillauf ebenfalls fehlgeschlagen: Ein Neuaufbau ohne Bewegung war nicht möglich, nach dem Speichern blieb die Geometrie unverändert, eine Gate-Ganzzaunrotation spiegelte sofort die blaue Umrandung und GE zeigte dafür X/Z-Rotationen von `-180`. Beim Löschen wurden nach Reload ohne neue Bearbeitung 43 Fencepoint-Verschiebungen erkannt. Der Smoke-Test erreichte `29 bestanden, 1 fehlgeschlagen, 0 übersprungen`; die Abweichung entstand in `Test.lua` beim mit `1e-6` verglichenen Y-Drehversatz. Die daraus abgeleiteten Korrekturen sind implementiert, aber noch nicht im GE nachgetestet.
- Dritter Teillauf weitgehend erfolgreich: Die normalen Punkt-, Ganzzaun-, Gate-, Geometrie-, Umrandungs- und Löschpfade wurden bestätigt. Ein ungespeicherter Ganzzaun-Transform konnte beim Reload jedoch noch ohne Hinweis verworfen werden, und Position/Rotation des Stallzaun-Preview-Roots wurden nicht sauber zurückgesetzt. Der reale Smoke-Test erreichte erneut `29 bestanden, 1 fehlgeschlagen, 0 übersprungen`; diesmal scheiterte ausschliesslich die veraltete Erwartung `Unsupported whole-fence tilt was not rejected` in `Test.lua:2879`. Reload-Schutz, automatische X-/Z-Bereinigung, vollständiger Stallzaun-Root-Reset und Test wurden daraufhin angepasst; der Nachtest ist offen.
- Vierter Lauf: Zwei reale Smoke-Tests bestanden mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Trotz des grünen Ergebnisses erzeugte das synthetische Fixture noch eine rote Meldung für die nicht existente `$data/placeables/wholeFence.xml`. Zusätzlich wurden die redundante `Save Selected Changes`-Bestätigung und ein real beobachteter fehlender X-/Z-Reset eines Joint-Nodes gemeldet. Fixture-Zuordnung, direkter Save und Punktrotations-Reset sind korrigiert; ein sauberer Nachtest ist offen.
- Am 2026-08-04 vollständig bestanden. Der finale GE-Lauf bestätigte den automatischen Joint-X-/Z-Reset, den direkten Fence-Save ohne redundante Bestätigung sowie alle vorherigen normalen und Stallzaun-Prüfpunkte. Der anschliessende Smoke-Test bestand sauber mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`; die frühere rote `wholeFence.xml`-Fixture-Meldung trat nicht mehr auf.

________________________________________________________________________________

________________________________________________________________________________

## T43 – Stallobjekt-gebundene Zaunvorschau und starre Gate-Auswahl

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [x] Einen echten Preplaced-Stall mit `husbandryFence`, eine über `Import Savegame` übernommene Tierhaltung mit Stallzaun und einen normalen `newFence` mit mindestens einem Gate laden.
- [x] Vor dem Test einen Diff-Ausgangspunkt der Map-I3D und der `placeables.xml` bereitstellen.

Durchführung:

- [x] Im Scenegraph prüfen, dass `mptPreview_* Fence` direkt unter dem Stallobjekt liegt, `mptTemporary=true` trägt und vom I3D-Speichern ausgeschlossen ist.
- [x] Prüfen, dass auch der Stallzaun der importierten Tierhaltung direkt unter deren temporärem `mptPreview_*`-Placeable geladen und über den Runtime-Key `placeable:*:husbandryFence` gefunden wird.
- [x] Das Stallobjekt deutlich verschieben und um die Y-Achse drehen; Stall, Zaungeometrie, Start-, End- und Verbindungspunkte beobachten.
- [x] Startpunkt, Endpunkt und internen Stallzaun-Preview-Root einzeln zu verschieben und zu drehen versuchen; danach `Update Fence Preview` und `Save All Changes` ausführen.
- [x] Den Stallobjekt-Transform mit `Save All Changes` übernehmen, die `husbandryFence.fence.segment(*)#start/#end`-Werte prüfen und anschliessend XML sowie Vorschauen neu laden.
- [x] Beim normalen Zaun ein komplettes `gate_###` im Viewport oder Scenegraph auswählen, verschieben und um Y drehen; danach zuerst `Update Fence Preview` und anschliessend `Save Selected Changes` ausführen.
- [x] Beim Gate zusätzlich Skalierung sowie eine X- oder Z-Neigung versuchen und den Schutzpfad prüfen.
- [x] `Clear Preview Nodes`, Map-Save und GE-Neustart ausführen; danach Stallobjekt und gespeicherte Gate-Position erneut kontrollieren.
- [x] `Lua/Testing/Test.lua` ausführen und das GE-Log ab Testbeginn auf neue Lua-Fehler prüfen.

Erwartetes Ergebnis:

- [x] Die Stallzaun-Vorschau ist eine temporäre Unterhierarchie des Stallobjekts und folgt dessen Verschiebung sowie Y-Rotation vollständig und deckungsgleich.
- [x] Start, Ende, gesperrte Punkte und interner Stallzaun-Preview-Root lassen sich nicht als eigenständige gültige Änderung übernehmen; eindeutige innere Nicht-Gate-Verbindungspunkte bleiben wie bisher bearbeitbar.
- [x] Nach dem Speichern enthalten alle betroffenen Stallzaun-Segmentseiten die transformierten Weltkoordinaten; Reload erzeugt keine erneute Scheinspeicherung.
- [x] Das komplette normale Gate ist als eine Einheit auswählbar, verschiebbar und um Y drehbar; Geometrie und beide Endpunkte bleiben deckungsgleich und die Gate-Breite bleibt unverändert.
- [x] Gate-Skalierung, X-/Z-Neigung und einzelne Endpunktmanipulationen werden abgelehnt oder auf den gültigen starren Zustand zurückgesetzt.
- [x] `Clear Preview Nodes` entfernt auch den eingebetteten temporären Stallzaun, ohne das echte Stallobjekt zu löschen; Map-Save und GE-Neustart hinterlassen keinen temporären Node.
- [x] Der Smoke-Test besteht vollständig und im relevanten GE-Log treten keine neuen Lua-Laufzeitfehler auf.

Bemerkungen:

- Erster Import-Teillauf am 2026-08-05 fehlgeschlagen: Die importierte Pferdeweide `placeable:96` wurde als temporäres Placeable geladen, ihr Stallzaun jedoch wegen des fehlenden Preplaced-Matches abgelehnt. Zusätzlich meldete die Validierung die unverändert aus dem Savegame stammende Differenz von 7 mm zwischen `segment(0)#end` und `segment(1)#start` als gebrochene Segmentkette.
- Der Lader akzeptiert danach auch temporäre Placeable-Parents, die verschachtelte Preview-Indexierung wurde ergänzt und ausschliesslich die Kettenvalidierung auf eine Toleranz von knapp 1 cm angepasst. Der GE-Nachtest ist offen.
- Zweiter Teillauf: Die importierte Pferdeweide und ihr Stallzaun wurden vollständig geladen (`6` Stallzäune, `0` fehlgeschlagen), Reload meldete `59` geladene Vorschauen und die Validierung `0 Fehler, 0 Warnungen`. Der Smoke-Test bestand mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Nicht erfüllt waren das automatische Zurücksetzen einer X-/Z-Neigung am Gate beziehungsweise Stall und das Mitspeichern der Stallzaun-Verschiebung über `Save Selected Changes` am Stallobjekt.
- Gate- und Stall-X-/Z-Reset sowie der auf den ausgewählten Stall begrenzte gemeinsame Placeable-/Stallzaun-Speicherpfad sind nachkorrigiert. Der abschliessende Nachtest ist offen.
- Dritter Lauf: Alle manuellen T43-Prüfungen wurden am 2026-08-05 erfolgreich bestätigt. Das Log belegt insbesondere den automatischen Stall-X-/Z-Reset und den Reset eines vollständigen Gates. Der Smoke-Test endete jedoch mit `29 bestanden, 1 fehlgeschlagen, 0 übersprungen`: Das neue Auswahlfilter-Fixture verwendete in `Test.lua:2994` den im lokalen GE-Skript-Namespace nicht verfügbaren Namen `ModPlaceableToolkit`. Der Test verwendet nun die vom Testläufer aufgelöste Toolkit-Klasse; nur dessen Wiederholung ist noch offen.
- Abschliessender Nachtest am 2026-08-05 erfolgreich: Nach der Fixture-Korrektur endete der vollständige Smoke-Test mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`. T43 ist damit zusammen mit den zuvor bestätigten manuellen Prüfungen vollständig bestanden.

________________________________________________________________________________

## Abschliessender Real-Map-Regressionstest

Status: [x] bestanden  [ ] fehlgeschlagen

- [x] Ein Basegame-Placeable wird korrekt geladen.
- [x] Ein Map-Placeable wird korrekt geladen.
- [x] Ein Mod-Placeable wird korrekt geladen.
- [x] Ein Parent-Placeable mit `deletedNodes` wird optisch korrekt geladen.
- [x] Ein echtes Preplaced-Placeable wird erkannt und nicht dupliziert.
- [x] Normale Zäune und Stallzäune folgen auf unebenem Gelände sichtbar dem Terrain.
- [x] `Save All Changes` erstellt vor mehreren Änderungen die erforderlichen Backups.
- [x] Ein absichtlich fehlerhafter Eintrag verhindert die Verarbeitung gültiger Einträge nicht.
- [x] `Clear Preview Nodes` entfernt keine echten Map-Inhalte.
- [x] Map-Save und GE-Neustart funktionieren ohne temporären Preview-Root.
- [x] Abschliessende Validierung enthält keine ungeklärten Fehler.
- [x] XML-Diff enthält keine unerwarteten Attribut- oder Sub-Tag-Änderungen.

Gesamtbemerkungen:

- Am 2026-07-30 vollständig bestanden. Basegame-, Map-, Mod-, Parent- und
  Preplaced-Placeables, terrainadaptive Zäune, Mehrfachspeicherung mit Backups,
  Fehlerisolation, Clear, Map-Save, GE-Neustart, Abschlussvalidierung und
  XML-Diff wurden erfolgreich geprüft.

________________________________________________________________________________

## T44 – Entfernung der unveröffentlichten Legacy-Root-Kompatibilität

- [x] Das Toolkit lädt mit der aktuellen Preview-Struktur ohne Legacy-Sonderpfad.
- [x] Preview-Indexierung, Clear und Validierung funktionieren weiterhin.
- [x] Der Smoke-Test läuft nach Entfernung von `getLegacyRoot`, `includeLegacy` und `LEGACY_PREVIEW_ROOT` erfolgreich durch.

Ergebnis:

- Am 2026-08-06 vom Benutzer erfolgreich bestätigt. Eine konkrete Testanzahl wurde nicht gemeldet.

________________________________________________________________________________

## T45 – Clear-Randfall, XML-Handle und Validierungs-Deduplizierung

- [x] Eine eingebettete `:husbandryFence`-Vorschau ohne `ModPlaceableToolkit_Temporary`-Root wird über den normalen Clear-Aufrufer entfernt.
- [x] Der echte Stall- beziehungsweise Preplaced-Parent bleibt dabei bestehen.
- [x] Der Preplaced-Konfigurationsscan liefert den erwarteten Eintrag und verursacht keine Handle- oder Sharing-Fehler.
- [x] `MISSING_UNIQUE_ID` und `MISSING_MOD` erscheinen pro betroffenem XML-Eintrag genau einmal.
- [x] `DUPLICATE_UNIQUE_ID` erscheint genau einmal für jeden betroffenen XML-Eintrag.
- [x] Der vollständige Smoke-Test endet ohne Fehler oder ungeklärte Übersprünge.
- [x] Im relevanten GE-Log treten keine neuen Lua-Laufzeitfehler auf.

Ergebnis:

- Am 2026-08-06 vollständig bestanden. Der Lauf mit geladenen Vorschauen endete mit `29 bestanden, 0 fehlgeschlagen, 1 übersprungen`; ausschliesslich T05 wurde zum Schutz der vorhandenen Vorschauen erwartungsgemäss nicht ausgeführt. Nach `Clear All Previews` bestand der vollständige Lauf mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Das Log bestätigte für den neuen Randfall `Cleared 1 temporary preview nodes`, die erfolgreiche Phase-5-Validierungs-/XML-Prüfung und keine neuen Lua-Laufzeitfehler.

________________________________________________________________________________

## T46 – Skalierung und Laufzeit

- [x] Toolkit auf der aktuellen Testkarte öffnen; bestehende normale und eingebettete Stallzaun-Vorschauen werden ohne Duplikate erkannt.
- [x] `Reload XML Data` ausführen; Preplaced-Objekte bleiben den richtigen XML-Einträgen zugeordnet und die Auswahl bleibt funktionsfähig.
- [x] `Validate` ausführen; Preview-Anzahl und Befunde bleiben korrekt und werden nicht doppelt ausgegeben.
- [x] Einen normalen Zaun verschieben und um Y drehen; die türkisfarbene Umrandung folgt weiterhin exakt der Vorschau.
- [x] `Clear All Previews` entfernt normale und eingebettete Vorschauen mit korrekter Anzahl, ohne echte Preplaced- beziehungsweise Stall-Parents zu löschen.
- [x] Smoke-Test mit geladenen Vorschauen ausführen; ausschliesslich der geschützte Lifecycle-Test darf erwartungsgemäss übersprungen werden.
- [x] Nach `Clear All Previews` den Smoke-Test erneut ausführen; alle Tests bestehen ohne Fehler oder Übersprünge.
- [x] Im relevanten GE-Log treten keine neuen Lua-Laufzeitfehler auf.
- [x] Öffnen, Reload, Validate und Clear zeigen auf der Testkarte keine auffällige neue Verzögerung.

Ergebnis:

- Am 2026-08-06 vollständig bestanden. Der Benutzer bemerkte keine funktionale oder visuelle Regression und empfand die Abläufe eher als schneller. Mit geladenen Vorschauen endete der Smoke-Test bei `29 bestanden, 0 fehlgeschlagen, 1 übersprungen`; ausschliesslich der geschützte Lifecycle-Test wurde erwartet ausgelassen. Reload meldete `50 geladen, 44 vorhanden, 0 fehlgeschlagen`, Validate korrekt genau einen Fehler wegen `50` vorhandener temporärer Vorschauen und Clear entfernte diese `50` Vorschauen. Danach bestand der vollständige Smoke-Test mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T47 – Clear-Ergebnis und Mods-Root-UI

- [x] Ohne ungespeicherte Änderungen `Clear All Previews` ausführen; es erscheint kein Dialog und die Statuszeile nennt direkt die tatsächlich gelöschte Anzahl.
- [x] Bei erkannten ungespeicherten Änderungen erscheint genau ein Speicherdialog; `Yes` speichert die Änderungen und löscht anschliessend die Vorschauen.
- [x] Den Ablauf mit weiteren ungespeicherten Änderungen wiederholen; `No` verwirft die Änderungen und löscht die Vorschauen ohne zweiten Dialog.
- [x] In den Einstellungen ist `Extracted Mod Folder` mit der Aktion `Select Mod Folder` vollständig lesbar.
- [x] Den gemeinsamen Ordner der entpackten Mods auswählen; Status und Konsole zeigen einen tatsächlichen vollständigen Mod-Unterordner (beispielsweise `D:/FS25/ExtractedMods/FS25_ExamplePlaceable/`), und die Mod-Placeables bleiben auflösbar.
- [x] Der Smoke-Test mit geladenen Vorschauen endet ohne Fehler und nur mit dem erwarteten Lifecycle-Skip.
- [x] Nach dem bestätigten Clear endet der vollständige Smoke-Test ohne Fehler oder Übersprünge.
- [x] Im relevanten GE-Log treten keine neuen Lua-Laufzeitfehler auf.

Ergebnis:

- Am 2026-08-06 vollständig bestanden. Der vereinfachte Clear-Ablauf ohne redundante Löschbestätigung sowie die Speicher- und Verwerfen-Varianten wurden im realen GE-Test bestätigt. Die endgültige Beschriftung `Extracted Mod Folder` / `Select Mod Folder` war vollständig sichtbar und passend. Status und Konsole zeigten `D:/FS25/ExtractedMods/FS25_ExamplePlaceable/`; der vollständige Smoke-Test nach Clear bestand mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`, und im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T48 – Placeable-Konvertierung und Löschbutton

Status: [ ] bestanden  [ ] fehlgeschlagen

- [x] Map-I3D und `placeables.xml` auf einer Arbeitskopie als Diff-Ausgangspunkt sichern.
- [x] Ein geladenes Basegame-Placeable verschieben und drehen, im Toolkit auswählen und `Convert Placeable` bestätigen.
- [x] Prüfen, dass bei Bedarf genau eine Transform Group `preplacedPlaceables` direkt unter dem Scenegraph-Root erstellt wird.
- [x] Prüfen, dass darunter ein echtes gesperrtes `preplaced_*`-Objekt mit `placeable`, `props`, `aiSplines`, `Placeable.onCreate`, korrektem `xmlFilename` und unveränderter `uniqueId` liegt.
- [x] Transform und sichtbare Geometrie vor und nach der Konvertierung vergleichen; es darf kein Positions- oder Rotationssprung entstehen.
- [x] Die `placeables.xml` prüfen: gleicher Eintragsindex und gleiche `uniqueId`, `isPreplaced="true"`, keine `filename`-, `position`-, `rotation`- oder `modName`-Attribute, unterstützte Metadaten erhalten, genau ein neues Backup.
- [x] Ein zweites geeignetes Placeable ohne geladene Vorschau konvertieren und prüfen, dass dessen XML-Transform übernommen wird und die bestehende Transform Group wiederverwendet wird.
- [x] Ein Map-Placeable konvertieren und die korrekte map-relative `xmlFilename` am Scenegraph-Node prüfen.
- [x] Ein Placeable mit `configuration`- oder anderen Sub-Elementen konvertieren; sämtliche Sub-Elemente und deren Werte müssen unverändert erhalten bleiben.
- [x] Einen Basegame-Stall mit `husbandryFence` konvertieren; Stallgebäude, Transform, `husbandryFence`-Sub-Elemente und deren Werte bleiben vollständig erhalten.
- [x] Prüfen, dass der Stallzaun nach der Konvertierung automatisch und deckungsgleich unter dem neuen Preplaced-Stall nachgeladen wird.
- [ ] Einen Map-Stall mit `husbandryFence` konvertieren; die map-relative `xmlFilename` am Scenegraph-Node und sämtliche Stallzaun-Sub-Elemente bleiben korrekt.
- [x] Mod-Placeable, echtes Preplaced-Placeable, normalen Zaun und Reisfeld nacheinander auswählen; jede Konvertierung muss ohne XML- oder Scenegraph-Änderung verständlich abgelehnt werden.
- [x] Nach erfolgreicher Konvertierung `Save Selected Changes`, `Validate Data`, Map-Save und GE-Neustart ausführen; das Objekt bleibt eindeutig zugeordnet und wird nicht als temporäre Vorschau dupliziert.
- [x] Den Löschbutton prüfen: orange Warnfarbe, sichtbar grösserer Abstand zu `Save Selected Changes`, unveränderte Sicherheitsabfrage und unverändertes Löschverhalten.
- [x] `Lua/Testing/Test.lua` ausführen; alle Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab Testbeginn prüfen; es treten keine neuen Lua-Laufzeitfehler auf.
- [x] Abschliessende Diffs von Map-I3D und `placeables.xml` auf ausschliesslich erwartete Änderungen prüfen.

Ergebnis:

- Teilabnahme am 2026-08-07 erfolgreich: Die Konvertierung von Basegame- und Map-Placeables sowie eines Basegame-Stalls wurde vom Benutzer bestätigt. Das GE-Log belegt nach der Stall-Konvertierung den gezielten Reload des erhaltenen Stallzauns mit 7 Segmenten und keine fehlgeschlagenen Toolkit-Ladevorgänge. Offen bleibt ausschliesslich der Map-Stall-Fall mangels geeignetem Testobjekt.

________________________________________________________________________________

## T49 – Map-lokale Placeables aus dem Savegame importieren

Status: [x] bestanden  [ ] fehlgeschlagen

- [x] Den fehlerhaft als Mod importierten `nl1622_2000`-Eintrag aus der Map-Arbeitskopie entfernen oder einen neuen Savegame-Eintrag mit anderer `uniqueId` bereitstellen.
- [x] `Import Savegame` erneut ausführen und den map-eigenen Silo-Eintrag importieren.
- [x] Prüfen, dass der importierte XML-Eintrag kein `modName` besitzt und `filename="placeables/nl1622_2000_multi/nl1622_2000Multi.xml"` verwendet.
- [x] Prüfen, dass der vollständige `<silo>`-Unterbaum und alle übrigen nicht savegamespezifischen Daten unverändert erhalten bleiben.
- [x] Reload und Preview-Load ausführen; das Silo wird im Toolkit als Map-Placeable klassifiziert und korrekt geladen.
- [x] Zusätzlich ein echtes externes Mod-Placeable importieren; dessen `modName` und `$moddir$`-Dateiname bleiben unverändert erhalten.
- [x] Dependency-Abgleich prüfen; für das map-eigene Silo wird keine Abhängigkeit zur eigenen Map ergänzt.
- [x] `Lua/Testing/Test.lua` ausführen und GE-Log auf neue Lua-Laufzeitfehler prüfen.

Ergebnis:

- Am 2026-08-07 vollständig bestanden. Das map-eigene `nl1622_2000`-Silo wurde ohne `modName`, mit map-relativem Dateipfad und unverändertem Silo-Unterbaum importiert und nach Reload als Map-Placeable geladen. Ein echter externer Mod blieb unverändert, für die eigene Map entstand keine Dependency. Das GE-Log zeigt erfolgreiche Import- und Reload-Läufe ohne Toolkit-Fehler; der Smoke-Test bestand mit `31 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

________________________________________________________________________________

## T50 – Preplaced-Synchronisation vor dem Savegame-Import

Status: [x] bestanden  [ ] fehlgeschlagen

- [x] Auf einer Arbeitskopie sicherstellen, dass alle echten Preplaced-Scenegraph-Objekte und alle `isPreplaced`-Einträge in `placeables.xml` dieselbe vollständige `uniqueId` besitzen; `Validate Data` darf keinen `PREPLACED_*`-Befund melden.
- [x] Ein echtes `Placeable.onCreate`-Objekt mit einer nicht in der XML vorhandenen `uniqueId` sowie gesetztem `boughtWithFarmlandOverwrite`, explizitem `canBeDeletedOverwrite="false"` und `customImageFilename` erzeugen; `Validate Data` meldet `PREPLACED_SCENE_WITHOUT_XML` und bietet die Rekonstruktion an.
- [x] Die Rekonstruktion mit `Yes` bestätigen. Genau ein Backup und ein `isPreplaced="true"`-Eintrag mit derselben `uniqueId` sowie denselben unterstützten Metadaten werden erstellt; `filename`, `position` und `rotation` fehlen weiterhin.
- [x] Den Scenegraph-ohne-XML-Fall wiederholen und `No` wählen. Das Scenegraph-Objekt und seine Kinder werden gelöscht, die XML bleibt unverändert und der Dialog weist auf das erforderliche Speichern der Map hin.
- [x] Einen `isPreplaced`-XML-Eintrag ohne passendes Scenegraph-Objekt erzeugen; `Validate Data` meldet `PREPLACED_XML_WITHOUT_SCENE` und erklärt, dass eine Rekonstruktion mangels Geometrie und Transform nicht möglich ist.
- [x] Die Löschabfrage zuerst mit `No` ablehnen; XML und Backups bleiben unverändert. Danach erneut validieren und mit `Yes` löschen; genau ein Backup entsteht und nur der verwaiste XML-Eintrag wird entfernt.
- [x] Am Testobjekt die `uniqueId` entfernen; `Validate Data` meldet `PREPLACED_SCENE_MISSING_UNIQUE_ID` mit dem Scenegraph-Namen.
- [x] Zwei echte Preplaced-Testobjekte mit derselben `uniqueId` versehen; `Validate Data` meldet `DUPLICATE_PREPLACED_SCENE_UNIQUE_ID`.
- [x] Für jeden der vier Fehlerzustände `Import Savegame` starten; der Import wird vor dem Bestätigungsdialog mit den vier Befundanzahlen abgebrochen und verändert weder XML noch Scenegraph noch Backups.
- [x] Im synchronen Ausgangszustand `Import Savegame` erneut ausführen; Vorschau, Bestätigung, Backup, Import, Dependency-Abgleich und Reload funktionieren unverändert.
- [x] Zwischen Importvorschau und Bestätigung einen Preplaced-Synchronisationsfehler erzeugen; die zweite Prüfung bricht vor dem Schreiben ab.
- [x] `Lua/Testing/Test.lua` ausführen; alle Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab Testbeginn prüfen; es treten keine neuen Lua-Laufzeitfehler auf.

Ergebnis:

- Am 2026-08-08 vollständig bestanden. Der Benutzer bestätigte alle dokumentierten Befunde, die XML-Rekonstruktion aus den Scenegraph-Benutzerattributen, beide Löschrichtungen und die Import-Sperren. Das Log zeigt die erwarteten `PREPLACED_*`-Codes, erfolgreiche Backups und Reparaturen, einen erfolgreichen Savegame-Import sowie den gezielten Abbruch bei einer nach der Importvorschau geänderten XML. Der abschliessende Smoke-Test bestand mit `32 bestanden, 0 fehlgeschlagen, 0 übersprungen`; in dessen Logabschnitt traten keine Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T51 – Automatischer XML-Cache-Refresh vor Validate

Status: [x] bestanden  [ ] fehlgeschlagen

- [x] Einen `isPreplaced`-Eintrag extern aus der geöffneten Map-`placeables.xml` entfernen, ohne `Reload XML Data` anzuklicken.
- [x] Direkt `Validate Data` ausführen; `PREPLACED_SCENE_WITHOUT_XML` wird beim ersten Lauf erkannt und die korrekte Reparatur angeboten.
- [x] Den XML-Eintrag wieder extern ergänzen oder einen verwaisten `isPreplaced`-Eintrag hinzufügen und erneut direkt validieren; der aktuelle externe Zustand wird ohne manuellen Reload erkannt.
- [x] Prüfen, dass vorhandene Preview-Nodes dabei weder neu aufgebaut noch gelöscht werden und ungespeicherte Preview-Transforms erhalten bleiben.
- [x] `Lua/Testing/Test.lua` ausführen; alle `32` Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab Testbeginn prüfen; es treten keine neuen Lua-Laufzeitfehler auf.

Ergebnis:

- Am 2026-08-08 vollständig bestanden. Der Benutzer bestätigte, dass externe Änderungen der geöffneten `placeables.xml` beim direkten Aufruf von `Validate Data` ohne vorgängigen manuellen Reload erkannt werden. Der anschliessende Smoke-Test bestand mit `32 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im zugehörigen Logabschnitt traten keine Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T52 – Einheitliche Toolkit-Dialoge

Status: [x] bestanden  [ ] fehlgeschlagen

- [x] `Lua/Testing/TestMPTDialogs.lua` im GIANTS Editor ausführen; die sechs nummerierten Dialoge erscheinen ohne Überlappung nacheinander.
- [x] Im echten Toolkit ohne gespeicherten Versatz einen Dialog auslösen und prüfen, dass er über dem aktuellen Toolkit-Fenster zentriert erscheint.
- [x] Im visuellen Test den ersten Dialog verschieben; alle weiteren Dialoge der Sequenz öffnen mit demselben relativen Versatz zum simulierten Toolkit-Fenster.
- [x] Danach das Toolkit-Skript neu starten, dessen Hauptfenster verschieben und prüfen, dass der nächste echte Toolkit-Dialog mit dem gespeicherten Versatz über dem aktuellen Hauptfenster erscheint.
- [x] Prüfen, dass alle Informationsdialoge dieselbe Breite verwenden und ihre Höhe passend zum Inhalt wächst.
- [x] In den Fällen mit Absätzen und langem Fliesstext prüfen, dass sämtliche Zeilen einschliesslich der genannten Abschlussmarkierungen sichtbar bleiben.
- [x] Im Pfad-/ID-Fall prüfen, dass Pfad und `uniqueId` kontrolliert umgebrochen und nicht am Fensterrand abgeschnitten werden.
- [x] Im hohen Dialog prüfen, dass alle zehn nummerierten Zeilen, `FINAL-MARKER-FIVE` und der `OK`-Button sichtbar sind.
- [x] Mindestens einen Informationsdialog und den Ja/Nein-Dialog über `X` schliessen. Das bisherige Fenster verschwindet vollständig, bevor genau der nächste Dialog erscheint; Text, gleich grosse Buttons und Abstände bleiben sichtbar. `Confirm` und `Cancel` führen die Sequenz ebenfalls korrekt weiter.
- [x] Einen echten langen Toolkit-Fehler- oder Sicherheitsdialog auslösen und prüfen, dass Darstellung und Callback-Verhalten unverändert funktionieren.
- [x] `Lua/Testing/Test.lua` ausführen; alle Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab dem abschliessenden Neustart prüfen; es treten keine neuen Lua-Laufzeitfehler auf.

Ergebnis:

- Am 2026-08-08 vollständig bestanden. Der Benutzer bestätigte Darstellung, Umbruch, Grössenanpassung, relative Positionierung und die vollständige Dialogsequenz einschliesslich Schliessen über `X`. Nach Entfernung der unnötigen XML-Abhängigkeiten aus dem visuellen Test war einmalig ein GE-Neustart erforderlich, um die zuvor beschädigten globalen XML-Klassen neu zu laden. Der Log belegt danach einen vollständigen Toolkit-Start bis zur angeforderten und initialisierten Fenstergrösse `1469 x 1140` ohne nachfolgenden Lua-Laufzeitfehler. Der abschliessend geprüfte echte lange Toolkit-Dialog behielt Darstellung und Callback-Verhalten bei.

________________________________________________________________________________

## T53 – Mapbezogene Einstellungen

Status: [x] bestanden  [ ] fehlgeschlagen

- [x] Vor dem ersten Lauf beachten, dass bisherige globale Map-Einstellungen bewusst nicht übernommen werden; Map A startet einmalig mit den automatisch ermittelten beziehungsweise leeren Standardwerten.
- [x] Map A öffnen und für `Map placeables XML`, `Extracted Mod Folder` sowie Backup-Verzeichnis eindeutig erkennbare Werte von Map A wählen. Je einen Dateidialog für `Browse XML`, `Import Savegame`, `Add Mod Placeable` und `Add Placeable (Reference/Import)` öffnen und dessen letzten Map-A-Pfad setzen.
- [x] Toolkit schliessen und erneut öffnen; alle sichtbaren und zuletzt verwendeten Map-A-Pfade werden unverändert wiederhergestellt.
- [x] Map B öffnen und Toolkit starten; keine Map-Einstellung von Map A wird übernommen. Für Map B andere Werte und Dialogpfade setzen, danach Toolkit schliessen und erneut öffnen; alle Map-B-Einstellungen werden wiederhergestellt.
- [x] Zurück zu Map A wechseln; automatisch erscheinen wieder sämtliche Map-A-Einstellungen. Erneut zu Map B wechseln und dasselbe für Map B bestätigen.
- [x] Eine Testkopie der Map A an einen anderen vollständigen Pfad verschieben oder kopieren und die ursprüngliche Kopie vorübergehend umbenennen. Bei unveränderter `modDesc.maps.map#id` stellt das Toolkit das Map-A-Profil trotz geändertem I3D-Pfad wieder her.
- [x] Für Map A und Map B unterschiedliche Fensterpositionen/-grössen, Dialogpositionen und `Jump to`-Werte setzen. Beim Wechsel stellt jede Map ihre eigenen Werte wieder her.
- [x] Beide Maps gleichzeitig in getrennten GE-Instanzen öffnen, in beiden Toolkits unterschiedliche Einstellungen ändern und nacheinander schliessen. Beim erneuten Öffnen sind beide vollständigen Profile erhalten.
- [x] Über der Gruppe `Data` steht in beiden Toolkit-Fenstern ausschliesslich der jeweils korrekte Mapname fett, sodass die Fenster auch nebeneinander eindeutig unterscheidbar sind.
- [x] Vor `Lua/Testing/Test.lua` den `backupFolder` der aktiven Map notieren. Nach dem Test und erneutem Toolkit-Start ist derselbe Wert weiterhin gespeichert; kein `mpt_*`-Testpfad steht im echten Profil.
- [x] `Lua/Testing/Test.lua` ausführen; das neue XML-Roundtrip-Fixture und alle übrigen Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab Testbeginn prüfen; es treten keine neuen Lua-Laufzeitfehler auf.

Ergebnis:

- Am 2026-08-08 vollständig bestanden. Die manuellen Wechsel zwischen Map A und Map B, die Wiedererkennung über `modDesc.maps.map#id` nach einer Pfadänderung, getrennte Fenster-/Dialogpositionen und `Jump to`-Werte sowie zwei parallele GE-Instanzen bestätigten die vollständige Profiltrennung. Der Mapname kennzeichnete beide Fenster korrekt, und das isolierte Testskript liess den echten `backupFolder` unverändert. Zwei abschliessende Läufe bestanden mit jeweils `34 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.

________________________________________________________________________________

## T54 – Zugeklappte Zaun-Nodes im Toolkit-Tree

Status: [x] bestanden  [ ] fehlgeschlagen

- [x] Eine Map mit normalen Zäunen und mindestens einem Stallzaun öffnen und das Toolkit starten.
- [x] Prüfen, dass jeder normale `[FENCE]`-Eintrag initial zugeklappt ist und seine Fencepoints erst nach manuellem Aufklappen sichtbar werden.
- [x] Prüfen, dass jeder vollständige `[STALL]`-Eintrag mit Stallzaun initial zugeklappt ist; nach dem Aufklappen bleibt sein untergeordneter `Fence`-Node normal erreichbar.
- [x] Einen normalen Zaun und einen Stallzaun manuell aufklappen; Fencepoints lassen sich weiterhin auswählen und synchronisieren korrekt mit dem Scenegraph.
- [x] Einen reinen Tree-Refresh und danach `Reload XML Data` auslösen: Der Tree-Refresh kann den Joint-Punkt wiederherstellen; nach dem vollständigen Preview-Neuaufbau selektiert `Reload XML Data` bewusst nur den zugehörigen Zaun beziehungsweise Stall.
- [x] Auf der grossen Map kontrollieren, dass die über 300 Placeables ohne automatisch aufgeklappte Zaunpunkte übersichtlich geladen werden.
- [x] `Lua/Testing/Test.lua` ausführen; das Tree-Fixture und alle übrigen Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab Testbeginn prüfen; es treten keine neuen Lua-Laufzeitfehler auf.

Ergebnis:

- Am 2026-08-08 vollständig bestanden. Normale Zäune und vollständige Stall-Nodes werden auf der Map mit über 300 Placeables korrekt zugeklappt. Auswahl und Scenegraph-Synchronisierung funktionieren; der sichere Rückfall auf Zaun beziehungsweise Stall nach `Reload XML Data` wurde als beabsichtigt bestätigt. Smoke-Test und GE-Log waren erfolgreich. Die zusätzlich beobachteten Fehler standen laut Benutzer nicht mit den zu- oder aufgeklappten Nodes in Zusammenhang.

________________________________________________________________________________

## T55 – Vorschauen auf Testkarte B und getrennte Zaunläufe

Status: [ ] bestanden  [ ] fehlgeschlagen

- [x] Testkarte B mit dem bereitgestellten Ordner der entpackten Abhängigkeiten öffnen und das Toolkit starten.
- [x] `Reload XML Data` ausführen und prüfen, dass die zuvor 41 fehlgeschlagenen Mod-Placeables geladen werden; insbesondere `farmStableDE`, `farmShedDE02`, `agrariaHall` und `bunkerSilo` kontrollieren.
- [x] Prüfen, dass die beiden Stallzäune der zuvor fehlgeschlagenen `farmStableDE`-Placeables ebenfalls geladen werden.
- [x] `Validate Data` ausführen; es erscheinen keine `UNRESOLVED_I3D`, `MISSING_PREVIEW`, `FENCE_SEGMENT_CHAIN_BROKEN` oder `HUSBANDRY_FENCE_SEGMENT_CHAIN_BROKEN` aus dem bisherigen Lauf.
- [x] Im Ladebericht erscheinen für `hedges01.xml` und `hedges02.xml` keine Meldungen `has no panels`; die Hecken-Geometrie ist sichtbar.
- [x] `Validate Data` meldet für die unveränderten Placeables 158 und 302–305 keine nur durch ±90-Grad-Rundung ausgelösten `TRANSFORM_CHANGED`-Warnungen.
- [x] Die grossen Hecken-, Wiesen- und Stallzäune im Toolkit-Tree stichprobenweise aufklappen; getrennte Läufe besitzen getrennte gesperrte Randpunkte, während echte Verbindungen weiterhin als Joint bearbeitbar sind.
- [ ] Einen normalen zusammenhängenden Joint verschieben, die Vorschau aktualisieren und die Änderung wieder zurücksetzen; das bestehende Zaunverhalten bleibt erhalten.
- [x] Ohne eigene Änderungen `Reload XML Data` erneut ausführen; es erscheint keine Abfrage mit `48 changed metadata set(s)`.
- [ ] Stichprobenweise je einen XML-Eintrag ohne, mit `boughtWithFarmlandOverwrite="false"` und mit `boughtWithFarmlandOverwrite="true"` prüfen: Im Scenegraph fehlt das Attribut beziehungsweise ist ausdrücklich `false` oder `true`.
- [x] Bei aktiviertem `Jump to` den Root von `hedges01.xml` und `hedges02.xml` im Toolkit-Tree auswählen; die Kamera fokussiert den Wrapper am ersten Segmentstart statt der Gesamtmitte aller verteilten Heckenläufe.
- [x] `Lua/Testing/Test.lua` ausführen; alle Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab Testbeginn prüfen; es treten keine neuen Lua-Laufzeitfehler oder ungeklärten Toolkit-Ladefehler auf.

Ergebnis:

- Teilprüfung am 2026-08-08 erfolgreich. Der Log bestätigt `375 geladen, 0 vorhanden, 0 fehlgeschlagen`, `8` geladene Stallzäune ohne Fehler und `137` dynamische Teile ohne Fehler. Die alten Segmentkettenbefunde fehlen. Der Smoke-Test bestand mit `33 bestanden, 0 fehlgeschlagen, 1` erwartetem Skip, weil die Benutzer-Vorschauen geladen blieben. Der anschliessende Reload bestätigte zudem, dass die falsche Meldung über 48 geänderte Metadatensätze nicht mehr erscheint. `Jump to` fokussierte beide über die Map verteilten Hecken-Previews korrekt an ihrem ersten Segmentstart. Offen ist der Nachlauf für die fünf Rundungswarnungen der Transformvalidierung und die stichprobenweise Kontrolle der drei optionalen `boughtWithFarmlandOverwrite`-Zustände.
- Die damals erwarteten gesperrten Randpunkte getrennter normaler Zaunläufe werden durch T58 gezielt abgelöst. Stallzaun-Randpunkte bleiben weiterhin gesperrt.

________________________________________________________________________________

## T56 – boughtWithFarmlandOverwrite über die Toolbar verwalten

Status: [x] bestanden  [ ] fehlgeschlagen

- [x] Toolkit öffnen und prüfen, dass der Abschnitt `boughtWithFarmlandOverwrite` direkt zwischen `Delete Selected Object` und `canBeDeletedOverwrite` erscheint; keine Schaltfläche oder Beschriftung ist abgeschnitten.
- [x] Je ein normales und ein echtes Preplaced-Placeable ohne `boughtWithFarmlandOverwrite` auswählen. Die Checkbox zeigt keinen erfundenen XML-Standardwert; erst `Add / Update Attribute` erzeugt das Attribut.
- [x] Bei beiden Placeables nacheinander explizites `false` und `true` mit `Add / Update Attribute` speichern. XML und korrekt präfigiertes beziehungsweise unpräfigiertes Scenegraph-Benutzerattribut enthalten denselben Wert.
- [x] Bei beiden Placeables `Delete Attribute` ausführen. Das Attribut fehlt danach vollständig in XML und Scenegraph; andere Metadaten bleiben erhalten.
- [x] Beim echten Preplaced-Placeable prüfen, dass keine `position` oder `rotation` erzeugt beziehungsweise verändert wird.
- [x] Für jede schreibende Aktion werden Backup, Statuszeile und Konsolenausgabe erzeugt; Fehlermeldungen erscheinen höchstens einmal.
- [x] Toolkit mehrmals schliessen und öffnen. Angeforderte und initialisierte Fenstergrösse bleiben identisch, und der zusätzliche Abschnitt verursacht keine fortlaufende Vergrösserung.
- [x] `Lua/Testing/Test.lua` ausführen; alle Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab Testbeginn prüfen; es treten keine neuen Lua-Laufzeitfehler auf.

Ergebnis:

- Am 2026-08-08 vollständig bestanden. Fehlendes Attribut, explizites `false` und `true` sowie vollständiges Entfernen wurden bei einem normalen und einem echten Preplaced-Placeable bestätigt. XML- und Scenegraph-Werte, Preplaced-Transformschutz, Backups, Status und Konsolenausgabe waren korrekt; Fenstergrösse und Toolbar blieben stabil. Der abschliessende Smoke-Test bestand mit `34 bestanden, 0 fehlgeschlagen, 0 übersprungen`, und im relevanten GE-Log traten keine neuen Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T57 – Parallele Preplaced-Pfadauflösung für Testkarte A und Testkarte C

Status: [x] bestanden  [ ] fehlgeschlagen

- [x] Testkarte A und Testkarte C in zwei getrennten GE-Instanzen öffnen und vor dem Toolkit-Lauf den gemeinsamen Log leeren beziehungsweise einen eindeutigen Zeitmarker setzen.
- [x] Toolkit auf Testkarte A starten. `greenHousesSaplings.xml`, `horseBarnSmall.xml` und `garageSmall.xml` werden unter dem Basegame-`data`-Verzeichnis gefunden; es erscheinen dafür keine `MISSING_XML`-Befunde.
- [x] Der Stallzaun von `horseBarnSmall` wird geladen; die Zusammenfassung enthält keinen dadurch verursachten fehlgeschlagenen Husbandry Fence.
- [x] Toolkit auf Testkarte C starten. Die sechs Definitionen aus einem Produktionspaket lösen ihre I3Ds direkt unter dem Mod-Root auf; kein Pfad enthält den verdoppelten Abschnitt `production/<name>/production/<name>`.
- [x] Für `bakeryUS`, `carpenterUS`, `dairyUS`, `oilPlant`, `raisinFactory` und `spinneryUS` erscheinen keine `UNRESOLVED_I3D`-Befunde.
- [x] Die vorhandenen `MISSING_UNIQUE_ID`-Befunde der unveränderten XML der Testkarte C getrennt beurteilen; sie gehören nicht zur Pfadauflösung und dürfen den Ladetest nicht verfälschen.
- [x] Danach Testkarte B laden und prüfen, dass ihre map-/modlokalen unpräfigierten `data/...`-Referenzen weiterhin aus dem jeweiligen Quell-Root geladen werden.
- [x] `Lua/Testing/Test.lua` ausführen; alle Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab Testbeginn prüfen; ausser den bekannten unabhängigen Map-Befunden treten keine neuen Lua-Laufzeit- oder Toolkit-Ladefehler auf.

Ergebnis:

- Am 2026-08-08 vollständig bestanden. Testkarte A und Testkarte C wurden in parallelen GE-Instanzen ohne die früheren Basegame- beziehungsweise verdoppelten Mod-Unterpfade geladen; der Stallzaun auf Testkarte A und alle sechs Produktionsdefinitionen auf Testkarte C lösten korrekt auf. Testkarte B behielt anschliessend ihre map- und modlokalen `data/...`-Pfade. Smoke-Test und Logprüfung waren ohne neue Toolkit-Lade- oder Lua-Laufzeitfehler erfolgreich.

________________________________________________________________________________

## T58 – Gates an getrennten normalen Zaunabschnitten

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

- [x] Testkarte B laden und für `placeablec171c323edc4bbd30a201730f8a9d47a` die normale Zaunvorschau neu aufbauen.
- [x] `gate_024` (`GATE_1_5m`) am Ende seines Zaunabschnitts und das räumlich isolierte `gate_025` (`GATE_2m`) jeweils als vollständige Einheit auswählen. `gate_013` und `gate_047` dienen als bereits beidseitig verbundene Vergleichsfälle.
- [x] Im Toolkit-Tree prüfen, dass jedes editierbare Gate genau einmal als `gate_###` erscheint und seine beiden räumlich überlappenden `gatePoint_*` dort nicht zusätzlich angeboten werden.
- [x] `gate_024` und `gate_025` abwechselnd im Toolkit-Tree und im Scenegraph auswählen; die Gegenstelle folgt jeweils demselben vollständigen Gate. Einen reinen Tree-Refresh ausführen und die Gate-Auswahl erneut kontrollieren.
- [x] Beide Gates nacheinander verschieben und um Y drehen; `Update Fence Preview` ausführen und prüfen, dass Geometrie und beide Endpunkte starr zusammenbleiben.
- [x] Skalierung, X-/Z-Neigung und die Änderung nur eines Gate-Endpunkts versuchen; die bestehenden Schutzpfade müssen weiterhin greifen.
- [x] Einen normalen offenen Endpunkt an einer inneren Lücke verschieben und prüfen, dass nur die zugehörige Segmentseite aktualisiert wird.
- [-] Bei einem Stallzaun mit getrennten Läufen prüfen, dass dessen Lückengrenzen weiterhin gesperrt bleiben.
- [x] `Save Selected Changes` für eines der Gates ausführen, XML-Diff und Backup kontrollieren und danach `Reload XML Data` ausführen.
- [x] `Lua/Testing/Test.lua` ausführen; alle Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab Testbeginn prüfen; es treten keine neuen Lua-Laufzeitfehler auf.

Ergebnis:

- Am 2026-08-08 vollständig bestanden. Getrennte normale Zaunabschnitte, offene Endpunkte, isolierte und angebundene Gates, Tree-/Scenegraph-Synchronisierung, starre Gate-Transformationen, Schutzpfade, atomarer Save, Backup und Reload wurden auf Testkarte B bestätigt. Der abschliessende Smoke-Test bestand nach vollständigem Toolkit-Neustart mit `34 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T59 – Bewegliche Gates in Stallzäunen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

- [x] Testkarte B laden und `placeable360210cb082e36b695fa7ec0f897835a` neu aufbauen. Dessen räumlich abgesetztes `GATE_4m`-Segment muss im Toolkit-Tree genau einmal als vollständiges `gate_001` erscheinen, nicht als zwei gesperrte oder überlappende `gatePoint_*`.
- [x] `placeableeff6e01b78f032571f46e517b065e8f6` neu aufbauen. Dessen `GATE4m` endet nur 1 mm vor dem Folgesegment und muss innerhalb der 1-cm-Topologietoleranz genau einmal als vollständiges `gate_002` erscheinen.
- [x] Auch die übrigen realen Stallzaun-Gates kontrollieren: `gate_006` und `gate_052` von `placeabledbdae37d5bdcf69b4ec6f5c80126bbb2` sowie `gate_017` von `placeable533d8cb13d064c5c3ffae0835ebec659` erscheinen jeweils genau einmal als vollständige Gate-Einheit.
- [x] Das Gate im Toolkit-Tree und im Scenegraph abwechselnd auswählen; beide Ansichten folgen derselben vollständigen Gate-Einheit.
- [x] Das Gate verschieben und um Y drehen; beide Gatepunkte bleiben starr zusammen, Breite und Höhe bleiben erhalten.
- [x] Skalierung sowie X-/Z-Neigung versuchen; die bestehenden Schutzpfade setzen beziehungsweise verwerfen diese Änderungen.
- [x] Einen reinen Stallzaun-Start- oder -Endpunkt verschieben; er wird auf seine gespeicherte Position zurückgesetzt.
- [x] Die übrigen räumlich getrennten Stallzaun-Laufgrenzen bleiben gesperrt; nur das vollständige Gate ist trotz seiner Lücke beweglich.
- [x] Den internen Stallzaun-Root verschieben; er wird zurückgesetzt. Anschliessend das Stallgebäude verschieben und bestätigen, dass der gesamte Stallzaun einschliesslich Gate mitfolgt.
- [x] `Update Fence Preview`, `Save Selected Changes` und `Reload XML Data` ausführen; Gatepositionen werden atomar gespeichert und nach dem Reload identisch wiederhergestellt.
- [x] An einem toleriert verbundenen Gate Änderungen offen lassen, danach einen anderen Stall speichern und anschliessend Reload beziehungsweise Clear ausführen. Ohne echte externe XML-Änderung darf nicht mehr `Fence point coordinates changed externally; reload before saving` erscheinen.
- [x] `Lua/Testing/Test.lua` ausführen; alle Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab Testbeginn prüfen; es treten keine neuen Lua-Laufzeitfehler auf.

Ergebnis:

- Am 2026-08-08 vollständig bestanden. Alle fünf realen Stallzaun-Gates, Auswahl, starre Verschiebung/Y-Rotation, Schutzpfade, gesperrte Laufgrenzen, Stall-Root und stallgebundene Gesamtbewegung wurden bestätigt. Die erste offene Änderung konnte vor dem Löschen erfolgreich gespeichert werden; der korrigierte Konfliktschutz erzeugte keine falsche Meldung über extern geänderte Koordinaten. Der abschliessende Smoke-Test bestand nach vollständigem Toolkit-Neustart mit `34 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.
- Die damals bestätigte Sperre eindeutiger Stallzaun-Laufgrenzen wird durch T60 gezielt abgelöst. Der Stallzaun-Root und die unabhängige Ganzzaunbewegung bleiben weiterhin gesperrt.

________________________________________________________________________________

## T60 – Zaunsegmente an einem Punkt einfügen und löschen

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

- [x] Einen normalen Zaun mit mindestens drei gleichartigen, zusammenhängenden Nicht-Gate-Segmenten laden und einen inneren `fencePoint_*_joint` auswählen.
- [x] `Insert Segment at Point` am Joint ausführen. Das angrenzende Segment wird am Mittelpunkt geteilt, der Zaun besitzt genau ein Segment und einen Joint mehr, und der neue Joint bleibt in Toolkit-Tree sowie Scenegraph ausgewählt.
- [x] XML-Diff und Backup prüfen: Beide Teilsegmente besitzen dieselbe Segment-ID und dieselben unbekannten Attribute beziehungsweise Unterelemente wie das ursprüngliche Segment; nur `start` und `end` teilen die bisherige Strecke.
- [x] Den neu erzeugten Joint verschieben, `Save Selected Changes` ausführen und nach `Reload XML Data` prüfen, dass beide angrenzenden Segmentseiten dieselbe gespeicherte Position verwenden.
- [x] Den neuen Joint erneut auswählen und `Delete Segment at Point` ausführen. Die beiden Teilsegmente werden zu einem Segment zusammengeführt, der nächstgelegene verbleibende Steuerpunkt wird ausgewählt und der ursprüngliche Streckenverlauf ist hergestellt.
- [x] Beim gezeigten Pferdestall `fencePoint_014_end` mit `Delete Segment at Point` entfernen. Das letzte Segment verschwindet vollständig; `fencePoint_013_joint` übernimmt Position und Höhe von `fencePoint_014_end` und wird nach dem Neuaufbau zu `fencePoint_013_end`. Das neue letzte Segment reicht dadurch bis zur bisherigen Aussenposition.
- [x] Den symmetrischen Startfall prüfen: Der folgende Joint übernimmt die Position des gelöschten Startpunkts und wird zum neuen Startpunkt. Ein einzelnes verbleibendes Segment sowie ein isolierter Zaunabschnitt aus nur einem Segment werden verständlich und ohne XML-Änderung abgelehnt.
- [x] Einen Joint zwischen unterschiedlichen Segment-IDs, einen Gate-Punkt, einen gesperrten Punkt und einen Joint mit ungespeicherten Änderungen prüfen. Jede unzulässige Aktion wird ohne XML-Änderung mit einer verständlichen Status-/Konsolenmeldung abgelehnt; editierbare offene Start- und Endpunkte bleiben für die Randsegmentbearbeitung zulässig.
- [x] Bei `placeable:157` prüfen, dass die Unterbruchpaare `003/005`, `006/007` und `008/010` als editierbare `end`-/`start`-Punkte statt als `[LOCKED]` erscheinen; die verbundenen Joints `004` und `009` bleiben editierbar.
- [x] Dieselbe Einfüge-/Löschsequenz an einem editierbaren inneren Stallzaun-Joint prüfen; Stall-Root und Gate-Schutz bleiben unverändert.
- [x] `Lua/Testing/Test.lua` ausführen; alle Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab Testbeginn prüfen; es treten keine neuen Lua-Laufzeitfehler auf.

Ergebnis:

- Am 2026-08-09 auf Testkarte B vollständig bestanden. Einfügen und Löschen wurden an normalen und eingebetteten Stallzäunen für innere Joints sowie offene Start- und Endpunkte bestätigt. Beim Pferdestall wurde `fencePoint_014_end` entfernt; `fencePoint_013_joint` übernahm dessen Position und wurde wie erwartet zu `fencePoint_013_end`. Der symmetrische Startfall, Schutzpfade, Backups, Preview-Neuaufbau und Auswahlwiederherstellung funktionierten ebenfalls wie vorgesehen.
- Der abschliessende Smoke-Test bestand mit `35 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten GE-Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T61 – Partieller Zaun-Neuaufbau und Toolbar-Gruppe

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

- [x] Auf der Testkarte B mehrere normale und eingebettete Stallzaun-Vorschauen laden. An einer unbeteiligten Vorschau eine erkennbare ungespeicherte Änderung offen lassen.
- [x] An einem normalen Zaun ein Segment einfügen und wieder löschen. Nur Geometrie und Kontrollpunkte dieses Zauns werden neu aufgebaut; die unbeteiligten Preview-Nodes und deren ungespeicherte Änderung bleiben unverändert bestehen.
- [x] Dieselbe Sequenz an einem eingebetteten Stallzaun durchführen. Stallgebäude, Stallzaun-Parentbeziehung und alle anderen Vorschauen bleiben unverändert.
- [x] Prüfen, dass der neue beziehungsweise nächstgelegene verbleibende Fencepoint nach jeder Strukturänderung weiterhin im Toolkit-Tree und Scenegraph ausgewählt ist.
- [x] `Insert Segment at Point` an einem offenen Startpunkt ausführen. Das erste Segment wird am Mittelpunkt geteilt und der neue Joint wird ausgewählt. Den symmetrischen Endfall am letzten Segment ebenfalls prüfen.
- [x] Bei einem Zaun mit `gate_002` vor `fencePoint_004_joint` den Punkt `fencePoint_004_joint` auswählen und `Insert Segment at Point` ausführen. Das Segment zwischen Gate und Punkt 004 wird geteilt und der neue Joint wird ausgewählt.
- [x] Im GE-Log erscheint pro Aktion `Partially rebuilt fence preview '<runtimeKey>'; other previews were retained`. Es erscheint dabei weder `Reload removed ... previews` noch ein vollständiger Ladeblock aller Placeable- und Stallzaun-Vorschauen.
- [x] Einen Fencepoint verschieben und `Update Fence Preview` ausführen. Punktanzahl, aufgeklappter Tree-Zustand und Auswahl bleiben erhalten; der Toolkit-Tree wird nicht neu aufgebaut. Vorhandene `gate_###`-Einträge wählen nach dem Geometrieaufbau weiterhin den aktuellen Gate-Node statt eines gelöschten Vorgängers aus.
- [x] `Jump to` bei bereits ausgewähltem Placeable aktivieren. Die Kamera springt sofort zu diesem Objekt. Danach `Jump Fence Points` deaktivieren: Placeables und Parent-Gruppen springen weiterhin, Fencepoints und Gates nicht. `Jump Fence Points` bei ausgewähltem Gate wieder aktivieren und den sofortigen Kamerasprung prüfen. Beide Einstellungen nach einem Toolkit-Neustart kontrollieren.
- [x] Die Toolbar enthält die eigene Gruppe `Fence Editing` mit hellbraunen Buttons für `Update Fence Preview`, `Insert Segment at Point` und `Delete Segment at Point`. Diese Aktionen erscheinen nicht mehr unter `Selected Placeable`. Geladene normale Fence-Roots, Stallzaun-Untergruppe, Fencepoints und Gates besitzen im Toolkit-Tree exakt dieselbe hellbraune Farbe; der Stall-Root bleibt wie andere geladene Objekt-Roots grün.
- [x] `Clear All Previews` einmal mit Speichern und einmal mit Verwerfen beantworten. Die bestehenden Placeable-Root-Items bleiben erhalten, Zaun-Unterknoten verschwinden gezielt, und normale nicht geladene Zäune wechseln von Braun auf dieselbe gelbe Warnfarbe wie andere nicht geladene Objekte.
- [x] `Load Selected Preview`, `Save Selected Changes` sowie beide optionalen Boolean-Aktionen prüfen. Nur Text, Farbe und bei einem Zaun dessen Unterbaum werden aktualisiert; der gesamte Toolkit-Tree bleibt bestehen. Konvertieren und Löschen dürfen wegen ihrer strukturellen Parent-, Root- und Indexänderungen weiterhin vollständig aktualisieren.
- [x] Nach `Insert Segment at Point` und `Delete Segment at Point` prüfen, dass nur der betroffene Fence-Unterbaum neue Tree-Items erhält. Alle Placeable-Roots und unbeteiligten Fence-Unterbäume behalten ihre Identität und ihren Zustand.
- [x] Toolkit mehrmals öffnen und schliessen. Im GE-Log stimmen `requested window size` und `initialized to` überein; alle Toolbar-Gruppen und unteren Buttons bleiben vollständig sichtbar.
- [x] `Lua/Testing/Test.lua` nach einem vollständigen Toolkit-Script-Neustart ausführen; alle Smoke-Tests bestehen ohne ungeklärte Übersprünge.
- [x] Das GE-Log ab Testbeginn prüfen; es treten keine neuen Lua-Laufzeitfehler auf.

Ergebnis:

- Die erste Zwischenprüfung auf Testkarte B bestätigte eine deutlich bessere Performance des partiellen Zaun-Neuaufbaus.
- Am 2026-08-09 auf Testkarte B vollständig bestanden. Partieller Preview- und Tree-Neuaufbau, Auswahlwiederherstellung, Gate-Jump, Toolbar-Farben, grüne Stall-Roots, gelbe ungeladene Fence-Roots sowie die gezielten Clear-, Load-, Save-, Boolean- und Segmentaktionen verhielten sich wie vorgesehen. Der korrigierte Nachtest bestand mit `35 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten GE-Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.

________________________________________________________________________________

## T68-T71 – Gebündelter Zaunworkflow

Status: [ ] bestanden  [x] fehlgeschlagen  [ ] nicht anwendbar

T68 bis T71 bilden einen einzigen manuellen Testlauf. Die bisherigen Themen bleiben
als Teilbereiche erhalten, benötigen aber nur einen GE-Neustart, einen Smoke-Lauf,
einen gemeinsamen XML-Diff und eine abschliessende Logprüfung.

### Gate-Einfügen und Gate-Katalog

- [x] Einen normalen Basegame-Zaun mit Gate-Definition laden, einen editierbaren Startpunkt auswählen und `Insert Gate at Point` öffnen. Die Liste enthält Tore des aktuellen Designs und kennzeichnet sie mit `Current fence`.
- [x] Prüfen, dass zusätzlich Tore anderer Basegame- und Map-Zäune sowie aus dem konfigurierten `Extracted Mod Folder` erscheinen. Jede Zeile zeigt Herkunft, Gate-ID, Breite und Zaunname; doppelte Einträge erscheinen nur einmal.
- [x] Den Dialog mit `Cancel` und über `X` schliessen. XML, Vorschauen und Auswahl bleiben unverändert.
- [x] Ein Tor des aktuellen Designs am Startpunkt einfügen. Das Tor beginnt am selektierten Punkt, besitzt exakt seine definierte Breite, verkürzt das folgende Segment und wird danach in Toolkit-Tree sowie Scenegraph ausgewählt.
- [x] Dasselbe an einem inneren Joint und an einem Endpunkt prüfen. Das Tor endet jeweils am selektierten Punkt und ersetzt das Ende des vorherigen Segments.
- [x] Ein fremdes Basegame- oder Map-Tor auswählen. Der ursprüngliche Zaun wird korrekt verkürzt; das Tor erscheint deckungsgleich als eigenes Einsegment-Fence-Placeable mit neuer eindeutiger `uniqueId` und bleibt auswählbar.
- [x] Ein Tor aus einem extrahierten Mod einfügen. Die fremde Fence-Datei wird über `$moddir$<Modname>/...` referenziert und die fehlende Mod-Abhängigkeit genau einmal ergänzt.
- [x] An einem Stallzaun `Insert Gate at Point` öffnen. Es erscheinen ausschliesslich Tore der eigenen Stallzaun-Fence-Definition; fremde Basegame-, Map- und Mod-Tore werden nicht angeboten.
- [x] Ein zu breites Tor, einen Gate-Punkt, einen gesperrten Punkt und einen Punkt mit ungespeicherten Änderungen prüfen. Jede Aktion wird ohne XML-Teiländerung verständlich abgelehnt.
- [x] Den Gate-Dialog öffnen, danach die Scenegraph-Auswahl ändern und erst dann `Insert` ausführen. Die Aktion wird ohne XML-Änderung abgebrochen.
- [x] An einer unbeteiligten Vorschau eine ungespeicherte Änderung offen lassen und danach ein Gate einfügen. Die fremde Vorschauänderung und ihr Preview-Node bleiben erhalten.
- [x] Backup, XML-Diff, neue Gate-ID, Koordinaten, unbekannte Daten der gekürzten Segmente, Auswahlwiederherstellung und gegebenenfalls Dependency-Diff prüfen. Anschliessend `Reload XML Data` und Map-Save ausführen.

Ergebnis:

- Abschlusslauf vom 2026-08-25 bestanden. Gate-Katalog, Dialogabbruch, aktuelle und fremde Gate-Quellen, Stallzaun-Einschränkung, Schutzpfade, Backups, XML-Diff, Auswahlwiederherstellung, Reload und Map-Save wurden real bestätigt.
- Der aktuelle Log belegt unter anderem erfolgreiche Gate-Einfügungen mit atomarem Backup, partielle Preview-Neuaufbauten und keine neue Lua-Laufzeitmeldung. Der abschliessende Smoke-Test endete mit `41 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- Früherer Ausgangsstand: Statische Referenz- und Diff-Prüfungen ersetzten die reale Gate-, Dialog-, Quellen- und Reload-Abnahme noch nicht.
- Die ersten drei Tests auf Testkarte A vom 2026-08-10 brachen vor dem Auswahldialog in `Utils.getFilename` ab. Der Smoke-Test reproduzierte den Fehler mit `36 bestanden, 1 fehlgeschlagen, 0 übersprungen`. Da GIANTS `$dataS` in diesem späteren GE-Callback auch mit explizitem `baseDir` nicht zuverlässig auflöste, verwendet der Gate-Katalog `Utils.getFilename` nicht mehr. `$dataS`, `$data`, `$mapdir$`, absolute und relative StoreItem-Pfade werden nun deterministisch mit dem beim Toolkit-Start gesicherten Basisverzeichnis zusammengesetzt; der Nachtest benötigt erneut einen vollständigen Toolkit-Neustart.
- Beim anschliessenden Skriptneustart wurden `XMLFile`, `XMLManager` und `Files` in derselben GE-Lua-Sitzung erneut ausgeführt. Diese GIANTS-Module brachen beim zweiten `source`-Aufruf ab und hinterliessen unter anderem `XMLFile.loadIfExists` undefiniert, weshalb das Toolkit nicht mehr startete. Toolkit und Smoke-Test überspringen diese drei Includes nun, sobald die Module bereits geladen sind. Die beschädigte laufende Lua-Sitzung benötigt einmalig einen vollständigen GE-Prozessneustart.
- Nach dem vollständigen GE-Neustart öffnete das Toolkit wieder und lud die Karte samt Vorschauen fehlerfrei. Die Gate-Suche brach danach beim rekursiven Öffnen einer fremden Placeable-XML mit `parentFile` in `XMLFile.initInheritance` ab, weil GIANTS intern erneut `Utils.getFilename` ohne Basisverzeichnis aufrief. Fence-Kandidaten werden deshalb nun über native XML-Handles auf direkte Gate-Segmente geprüft; Placeable-Vererbung einer unbeteiligten XML wird bei der Katalogsuche nicht mehr initialisiert.
- Der folgende Nachtest auf Testkarte A erreichte erstmals das erfolgreiche native Lesen des aktuellen Fence, brach danach jedoch bei der Freigabe des Handles ab: `deleteXMLFile` existiert in dieser GE-Lua-Umgebung nicht. Der Katalog verwendet nun wie die übrigen nativen XML-Pfade den zentralen und bereits bewährten `MPTXmlTransaction.closeXml`-Helfer.
- Der nächste Nachtest lief danach mehrere Sekunden bis zur rekursiven Map-Suche weiter. Dort zeigte sich, dass `Files.getFilesRecursive` in GE strukturierte Einträge mit `path`, `filename` und `isDirectory` statt Stringpfaden liefert. Beide rekursiven Katalogpfade normalisieren nun diese Einträge, überspringen Verzeichnisse und verarbeiten ausschliesslich den vollständigen `path` einer XML-Datei.
- Der folgende Lauf auf Testkarte A fügte erstmals erfolgreich `GATE_4m` des aktuellen `fence11`-Designs mit exakt 4,00 m XML-Breite ein. Der neue Gate-Node wurde danach jedoch nicht stabil selektiert, weil der zuvor ausgewählte und beim Neuaufbau gelöschte Fencepoint noch eine verzögerte Auswahländerung auslöste. Der Gate-Pfad leert und sperrt die Auswahl nun während des Neuaufbaus analog zur bereits abgenommenen Segmentbearbeitung.
- Ein zweiter erfolgreicher Lauf fügte `GATE_postGate` aus dem aktuellen Basegame-`fence05` ein. Die sichtbare Breite von nur 0,30 m entspricht sowohl der originalen GIANTS-Definition `length="0.3"` als auch den geschriebenen Start-/Endkoordinaten und ist kein Skalierungs- oder Berechnungsfehler. Das technisch als `FenceGate` klassifizierte Pfostenelement bleibt mit seiner im Dialog sichtbaren Breite in der Auswahl.
- Der abschliessende Smoke-Test vom 2026-08-10 endete mit `36 bestanden, 1 fehlgeschlagen, 0 übersprungen`. Offen ist das Fixture `Fence gates are discovered and inserted atomically at selected points`: Beim Erstellen des XML-Backups meldet es `Could not copy source XML: nil`. Dieser Testfehler sowie der reale Nachtest der korrigierten Gate-Auswahl werden im nächsten Lauf fortgesetzt.

________________________________________________________________________________

### Gerichtete Zaunabschnitte und unabhängige Topologie

- [x] Testkarte B `placeable:52` laden. Gate 38 und den normalen Trägerzaun als getrennte Gruppen `Zaunabs. ###` im Toolkit-Tree kontrollieren.
- [x] Prüfen, dass die Gruppen `Zaunabs. ###` nach dem Tree-Aufbau standardmässig eingeklappt sind. Nach dem Verschieben des Einklappens ans Ende des Gruppenaufbaus wurde dies am 2026-08-13 real bestätigt.
- [x] Gate 34 und Segment 36 an ihrer `start/start`-Berührung prüfen. Beide deckungsgleichen Startpunkte müssen im Tree getrennt auswählbar sein.
- [x] Einen synthetischen oder realen Dreiweg-Kontakt prüfen. Jede Segmentseite bleibt als eigener beweglicher Grenzpunkt erhalten; kein gemeinsamer gesperrter Punkt entsteht.
- [x] Prüfen, dass jeder `fenceSeries_###`-Root und sein Transform-Gizmo am Startpunkt des zugehörigen Zaunabschnitts liegen.
- [x] Prüfen, dass Root und Transform-Gizmo entlang des ersten Abschnittssegments um Y gedreht sind. Die korrekte Y-Ausrichtung wurde am 2026-08-13 real bestätigt.
- [x] Die vollständigen Fence-Roots der beiden gemeldeten Zaunvorschauen mit nachträglich gespeichertem logischem Vorgänger auswählen. Das Gizmo liegt jeweils am Start der gerichteten Serie statt am Start von XML-`segment(0)`; beim Doppelgate darf es insbesondere nicht zwischen den beiden Gates liegen.
- [x] Den Abschnitts-Root verschieben und um Y drehen. Nur seine Segmente und Kontrollpunkte bewegen sich; andere Zaunabschnitte desselben Placeables bleiben unverändert.
- [x] Am Serien-Root X-/Z-Neigung und Skalierung setzen. `Update Fence Preview` setzt die unzulässigen Werte zurück und erhält Translation sowie Y-Rotation.
- [x] Das enthaltene Gate 38 verschieben und speichern. Der Trägerzaun und dessen normaler Joint bleiben in Scenegraph und XML unverändert.
- [x] Überlagerte Teilstrecken zeigen pro Zaunabschnitt eine rechteckige Farbumrandung mit stabiler Zusatzfarbe. Unterschiedliche Breiten sowie ein kleiner Höhen- und Seitenversatz halten beide Umrandungen sichtbar; keine Farbe ist gelb. Die früheren einzelnen Farbstriche waren im realen Test vom 2026-08-13 zu schlecht sichtbar.
- [x] Danach den übergeordneten Fence-Root bewegen. Weiterhin müssen alle Zaunabschnitte gemeinsam bewegt und gespeichert werden.
- [x] Auswahl in beiden Richtungen zwischen Toolkit-Tree und Scenegraph für Serien-Root, deckungsgleiche Punkte und Gates prüfen.
- [x] Einen ausgewählten `Zaunabs. ###` mit `Save All Changes` speichern. Nach Preview-Rebuild, Cache-Reload und Tree-Aktualisierung bleiben derselbe Zaunabschnitt im Toolkit-Tree und sein neuer `fenceSeries_###`-Node im Scenegraph ausgewählt. Am 2026-08-13 real bestätigt.
- [x] Den gleichen Auswahltest mit `Save Selected Changes` durchführen. Der separate Zaun-Speicherpfad stellt die Abschnittsauswahl nach seiner partiellen Tree-Aktualisierung wieder her. Am 2026-08-13 real bestätigt.
- [x] `Save Selected Changes`, `Save All Changes`, `Reload XML Data` und Map-Save prüfen. Kein unbeteiligter Zaunabschnitt darf geschrieben werden.
- [x] Zwei getrennte normale Zaunabschnitte verwenden, deren gerichtete Seiten `end → start` bilden. Den End- oder Startpunkt auf höchstens 0,5 m Abstand verschieben und mit `Save Selected Changes` speichern. Der bewegte Randpunkt rastet exakt auf den Gegenpunkt ein; nach dem vollständigen Fencepoint-/Serien-Neuaufbau verschwindet der bisherige zweite Abschnitt unmittelbar aus Scenegraph und Toolkit-Tree. War der verschwindende Randpunkt ausgewählt, ist danach der neue gemeinsame Joint in beiden Ansichten ausgewählt. Bei Auswahl eines Serien-Roots bleibt die gemeinsame Serie ausgewählt. Am 2026-08-16 real bestätigt.
- [x] Denselben Ablauf mit etwas mehr als 0,5 m Abstand wiederholen. Die Serien bleiben getrennt und der verschobene Randpunkt wird ohne Einrasten an seiner gewählten Position gespeichert.
- [x] An einem anderen, nicht bearbeiteten Serienpaar bereits vor dem Test eine kleine Lücke unter 0,5 m belassen. Das Speichern des aktuell verschobenen Randpunkts darf diese bestehende Lücke weder schliessen noch deren XML-Seiten schreiben.
- [x] Je einen `end/end`- und `start/start`-Kontakt innerhalb von 0,5 m sowie einen bewegten Randpunkt mit zwei möglichen Gegenpunkten prüfen. Die ungültigen beziehungsweise mehrdeutigen Fälle bleiben getrennt; beim mehrdeutigen Treffer erscheint eine verständliche `[MPT]`-Warnung.

Ergebnis:

- Zwischenstand vom 2026-08-13: Eingeklappte Abschnittsgruppen sowie Position und Y-Ausrichtung des Gizmos wurden real bestätigt. Nach Wiederherstellung der originalen `placeables.xml` aus dem ZIP trat beim unveränderten Schliessen keine Speichermeldung mehr auf; der vollständige GE-Lauf endete mit `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Die Auswahlwiederherstellung wurde für `Save All Changes` und `Save Selected Changes` real bestätigt.
- Der erste reale Verbindungstest vom 2026-08-16 schrieb den gemeinsamen Punkt, liess nach `Save Selected Changes` aber die beiden bisherigen Serien in Scenegraph und Toolkit-Tree stehen. Erst `Delete Segment at Point` löste den korrekten vollständigen Neuaufbau aus. Der Speicherpfad verwendet nun denselben Topologie-Neuaufbau, sobald tatsächlich Serien verbunden wurden; der GE-Nachtest ist offen.
- Der folgende Nachtest bestätigte den vollständigen Tree-Neuaufbau. Die Auswahl ging jedoch verloren, wenn statt des Serien-Roots ein Randpunkt der danach verschwindenden Serie ausgewählt war. Die Wiederherstellung ordnet diesen Start- oder Endpunkt nun über seine erhaltene Segmentseite dem neuen gemeinsamen Joint zu; der erneute GE-Nachtest ist offen.
- Der nächste reale Nachtest bestätigte die Auswahl des neuen gemeinsamen Joints. Der Smoke-Test endete mit `37 bestanden, 1 fehlgeschlagen, 0 übersprungen`, weil das neue Fixture nach einer Verbindung fälschlich insgesamt eine statt drei Serien erwartete. Das Fixture enthält absichtlich ein weiteres unangetastetes Lückenpaar; die Assertion prüft nun die eine gezielte Verbindung und den Fortbestand dieser anderen Lücke getrennt. Die korrigierte Assertion wurde im folgenden Lauf erneut geprüft.
- Der abschliessende Nachtest vom 2026-08-16 bestätigte die Selektion nach dem Neuaufbau. Der korrigierte vollständige Smoke-Test bestand mit `38 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- Abschlusslauf vom 2026-08-25 vollständig bestanden. Auch Abstände über 0,5 m, unangetastete kleine Lücken, ungültige Richtungen und mehrdeutige Kandidaten blieben wie vorgesehen getrennt. Der Log bestätigt das horizontale Vorschau-Einschnappen sowie den anschliessenden gerichteten Serien-Join mit 0,500 m Toleranz.

________________________________________________________________________________

### Zaunelemente löschen und Zaunabschnitte erstellen

- [x] An einem normalen inneren Fencepoint `Delete Segment at Point` ausführen. Nur der ausgewählte Punkt verschwindet, die beiden kompatiblen Seiten werden wie bisher sicher verschmolzen und unbekannte Segmentdaten bleiben erhalten.
- [x] Einen normalen Startpunkt und einen Endpunkt löschen. Das ausgewählte Randsegment verschwindet; der vorhandene Nachbar-Joint springt an die bisherige äussere Start- beziehungsweise Endposition, wird dort zum neuen Randpunkt und bleibt über seine Segmentseite in Toolkit-Tree sowie Scenegraph ausgewählt. Nach der Startpunktlöschung liegt auch das Transform-Gizmo des vollständigen Fence-Placeables weiterhin am erhaltenen äusseren Start. Status und Konsole melden ausdrücklich die Segmentlöschung und Joint-Verschiebung.
- [x] Einen Fencepoint, ein Gate und einen Zaunabschnitt jeweils zuerst verschieben und danach ohne manuellen Zwischenspeicher direkt mit `Delete Segment at Point` löschen. Vorhandene Änderungen desselben Zauns werden automatisch über den atomaren Backup-Pfad gespeichert; die Strukturaktion darf nicht mehr mit `Save or discard the other selected-placeable changes` abbrechen.
- [x] Bei einem Zaun mit vielen Punkten genau einen normalen Fencepoint verschieben und `Update Fence Preview` ausführen. Status und anschliessender Save melden genau einen Punkt; sonstige beobachtete Abweichungen desselben Zauns werden nicht als grosse Punktmenge übernommen. Bei einem Gate werden genau die beiden starren Gatepunkte verarbeitet.
- [x] Ein vollständiges normales Gate und ein vollständiges Stallzaun-Gate auswählen und jeweils `Delete Segment at Point` ausführen. Genau das ausgewählte Gate-Segment verschwindet; andere Zaunabschnitte bleiben unverändert.
- [x] Einen `Zaunabs. ###`-Root mit mehreren Segmenten auswählen und `Delete Segment at Point` ausführen. Sämtliche Segmente dieses Abschnitts verschwinden, räumlich berührende oder überlagerte andere Abschnitte bleiben unverändert.
- [x] Nach dem Löschen eines Fencepoints, Gates und Zaunabschnitts jeweils die Auswahl prüfen. Statt des Fence-Roots ist der tatsächlich benachbarte verbleibende Fencepoint, das Gate oder `Zaunabs. ###` in Toolkit-Tree und Scenegraph ausgewählt und sein Tree-Pfad sichtbar aufgeklappt.
- [x] Ein Gate löschen und die angrenzenden normalen Zaunsegmente prüfen. Die ergänzte Fixture-Abdeckung und der reale GE-Lauf müssen bestätigen, dass die beim Einfügen verkürzte Segmentseite bis zur gegenüberliegenden Gate-Position verlängert wird und weder eine Lücke noch ein neuer unabhängiger Zaunabschnitt entsteht.
- [x] Bei einem normalen temporären Fence-Placeable mit genau einem Segment und bei einem fremden Einsegment-Gate jeweils `Delete Segment at Point` ausführen. Ohne zweite Bestätigung verschwindet das vollständige Fence-Placeable atomar samt Vorschau, ein Backup entsteht und unbeteiligte Placeables bleiben unverändert. Danach müssen Fencepoints, Serien-Roots, Gates und Gizmo der verbleibenden Zaunvorschauen weiterhin korrekt auswählbar und bearbeitbar sein. Derselbe Versuch an einem Stall- oder echten Preplaced-Placeable darf dessen Besitzer nicht automatisch löschen.
- [x] Den letzten `fencePoint_###_end` eines abgewinkelten Zaunabschnitts auswählen. Sein Transform-Gizmo folgt der Richtung des eingehenden Segments; der sichtbare Pole erhält keine zusätzliche lokale Doppelrotation und Start-/Joint-Gizmos bleiben unverändert korrekt.
- [x] In einem normalen Zaun ein Fence-Element auswählen, auf eine freie Terrainstelle im Kamerasichtbereich blicken und `Insert New Fence Section` ausführen. Ein unabhängiger neuer `Zaunabs. ###` mit genau einem 2 m langen Standardsegment entsteht am selben Kamera-/Terrain-Spawnpunkt wie bei `Add Placeable` und wird in Toolkit-Tree sowie Scenegraph selektiert.
- [x] Toolkit mehrfach öffnen und schliessen. Der zusätzliche Toolbar-Button bleibt vollständig sichtbar; im GE-Log stimmen `requested window size` und `initialized to` überein.
- [x] Den neuen Abschnitt verschieben und um Y drehen, danach `Save Selected Changes`, `Reload XML Data` und Map-Save ausführen. Länge, Position, Rotation und Abschnittstrennung bleiben erhalten.
- [x] Je eine Basegame-/Map-Fence-Definition über `Add Placeable (Reference)` und `Add Placeable (Import)` sowie eine Mod-Fence-Definition über `Add Mod Placeable` hinzufügen. Jeder neue Fence-Eintrag enthält sofort genau einen 2-m-Zaunabschnitt am Terrain-Spawnpunkt; normale Nicht-Fence-Placeables behalten ihren bisherigen Ablauf.
- [x] Bei allen Strukturaktionen Backup und XML-Diff prüfen. Unbeteiligte Placeables, Vorschauen und ungespeicherte Änderungen bleiben erhalten.

Ergebnis:

- GE-Smoke vor der Nacharbeit an der Gate-/Abschnittsauswahl: `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- Abschlusslauf vom 2026-08-25 weitgehend bestanden. Gate-, Fencepoint- und Abschnittslöschung, Auswahlwiederherstellung, partielle Preview-Neuaufbauten, neue Zaunabschnitte sowie Basegame-, Map- und Mod-Zaunquellen wurden bestätigt.
- Fehlgeschlagener Ausgangsstand: Beim Löschen eines normalen Start- beziehungsweise Endpunkts wurde das Randsegment entfernt, der benachbarte Joint blieb jedoch an seiner inneren Position. Der reale Nachtest vom 2026-08-26 bestätigte, dass er nun bis zur bisherigen äusseren Randposition verlängert und über seine erhaltene Segmentseite ausgewählt wird; die konkrete Konsolenmeldung beschreibt beide Schritte.
- Korrigierte Einordnung: Die zweimalige Meldung `The last fence section cannot be deleted; delete the fence placeable instead` entstand beim geschützten Versuch, einen mehrsegmentigen letzten Abschnitt zu löschen. Die automatische Placeable-Löschung bleibt bewusst auf ein einziges Segment oder Gate begrenzt und funktionierte im realen Test. Der Nachtest vom 2026-08-26 bestätigte auch die korrekte Auswahl und Bearbeitung der verbleibenden Zaunvorschauen. Der Smoke-Test endete zunächst mit `39 bestanden, 2 fehlgeschlagen, 0 übersprungen`: Eine Assertion erwartete noch die alte innere Randposition; ein zweites Fixture deckte den fehlenden Kindknoten-Fallback bei einem absichtlich entfernten Root-Runtime-Key auf. Nach beiden Korrekturen bestand der Wiederholungslauf mit `41 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- Die vollständigen Fence-Roots der beiden gemeldeten ungeordneten Zaunserien wurden real geprüft. Ihre Gizmos liegen nun am logischen Serienstart statt an XML-`segment(0)` beziehungsweise zwischen den beiden Gates.

________________________________________________________________________________

### Gemeinsamer Abschlusslauf

- [x] GE vollständig neu starten, Toolkit öffnen und `Lua/Testing/Test.lua` genau einmal ausführen. Ergebnis und den relevanten Logabschnitt festhalten; neue Toolkit-Meldungen beginnen mit `[MPT]`, und es treten keine neuen Lua-Laufzeitfehler auf.
- [x] An einem normalen Zaun in einem zusammenhängenden Arbeitslauf einen Fencepoint, ein Gate, einen `Zaunabs. ###` mit genau drei Punkten und den Fence-Root zulässig verschieben beziehungsweise um Y drehen. Jeweils kurz warten: Die Geometrie aktualisiert sich ohne `Update Fence Preview` und ohne XML-Schreibzugriff; beim Drei-Punkt-Abschnitt meldet das Toolkit höchstens `3 moved point(s)` und übernimmt keine anderen Abschnitte. Ein Klick auf erzeugte Zaungeometrie wählt den gesperrten `mptPreview_*`-Root; Fencepoints und Abschnitts-Roots bleiben direkt auswählbar. Danach einen Abschnitt mit enthaltenem Gate über `Reverse Fence Section` umkehren. Die Vorschau wird ohne Reload sofort neu aufgebaut, das Gate zeigt in die umgekehrte Richtung und derselbe Abschnitt ist in Toolkit-Tree sowie Scenegraph ausgewählt. Abschliessend speichern und neu laden; Lage, Gate-Richtung und Nutzdaten bleiben erhalten, Start und Ende sind vertauscht.
- [x] Mit einer ungespeicherten zulässigen Änderung nacheinander `Insert New Fence Section` und `Insert Gate at Point` ausführen. Die offene Änderung wird automatisch über den Backup-Pfad gespeichert; nur der betroffene Fence-Unterbaum wird aktualisiert, unbeteiligte Tree-Zweige und Vorschauen bleiben unverändert. Der neue Abschnitt beziehungsweise das neue Gate wird in beiden Ansichten ausgewählt. Während eines verzögerten Auswahl-Nachlaufs bewusst ein anderes Objekt wählen und prüfen, dass diese Benutzerauswahl nicht überschrieben wird.
- [x] Den Gate-Dialog einmal für einen normalen Zaun und einmal für einen Stallzaun öffnen. Höhe, vollständige Herkunftszeilen, aufgelöste Anzeigenamen und Store-Icons prüfen. Beim Wechsel zwischen aktuellem Zaun, Basegame-, Map- und Mod-Einträgen muss jedes vorhandene PNG- oder DDS-Store-Icon über denselben Viewport-Renderer in der nativen FS25-Breite von 512 Pixeln aktualisiert werden. Das Icon besitzt einen weissen Hintergrund mit dunklem Rahmen oben rechts im Viewport und verschwindet beim Wechseln oder Schliessen; die Mod-Dateien bleiben unverändert. Der nicht-modale Dialog darf den Viewport nicht anhalten. Eine zwischenzeitlich geänderte Scenegraph-Auswahl muss das Einfügen beim Bestätigen sicher abbrechen. Es dürfen weder `This is not a PNG file` noch ein modaler Editor-Fehler auftreten. Beim normalen Zaun ein aktuelles und ein fremdes Gate einfügen; der neue `gate_###`-Node muss danach direkt in Toolkit-Tree und Scenegraph ausgewählt sein und seine Eltern müssen geöffnet sein. Beim Stallzaun sicherstellen, dass nur das eigene Design angeboten wird. Danach je einen Fencepoint, ein Gate und einen `Zaunabs. ###` löschen: Statt des Fence-Roots wird jeweils der tatsächlich benachbarte verbleibende Fencepoint, das Gate oder der Zaunabschnitt in Toolkit-Tree und Scenegraph ausgewählt. Abschliessend `Retry Selected Preview` an einer bereits geladenen sowie wenn verfügbar an einer fehlgeschlagenen Quelle, danach `Save Selected Changes`, `Reload XML Data`, Toolkit-Schliessen/-Öffnen und Map-Save gemeinsam prüfen; alle Toolbar-Elemente bleiben sichtbar.
- [x] Nach vollständigem Toolkit-Neustart einen unveränderten Zaun auswählen, kurz warten und danach `Clear All Previews` aufrufen. Der GE bleibt flüssig, es werden `0 changed fence point(s)` erkannt und kein `fencePointCoordinates`-Root ist vorhanden. Die weiterhin gewünschte direkt kopierbare Modellkoordinate wird erst mit einem getrennten, leistungsneutralen Entwurf erneut umgesetzt.

Ergebnis:

- Smoke-Test vom 2026-08-15: `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- Das neu eingefügte Gate wurde danach erstmals korrekt in Toolkit-Tree und Scenegraph selektiert.
- Nachtest vom 2026-08-15 fehlgeschlagen: Beim Löschen von `gate_084` wurde die Transaktion mit `88 segment(s)` korrekt gespeichert und der verbleibende getrennte Lauf als zusätzlicher Zaunabschnitt erkannt. Fachlich ist das falsch, weil die beim Gate-Einfügen verkürzte normale Segmentseite nicht wieder bis zur gegenüberliegenden Gate-Position verlängert wurde und deshalb eine Lücke blieb.
- Der Gate-Dialog zeigte weiterhin nur das Icon des aktuellen Zauns. Hintergrund und Rahmen fehlten. Der Log belegt wiederholt `Missing png file 'dataS/menu/base/graph_pixel.png'` und `Can't load resource 'dataS/menu/base/graph_pixel.png'`; der für die gemeinsame Hintergrundfläche verwendete Spielpfad ist im GE nicht auflösbar.
- Beim erneuten Öffnen des Gate-Dialogs trat zusätzlich `Function 'isVisible' called with invalid number of arguments. 1 instead of 2` in `MPTDialog.lua:488` auf.
- Ein `fencePoint_###_start` liegt als Kind am bereits auf den Abschnittsstart positionierten `fenceSeries_###`-Root und zeigt deshalb lokal `0/0/0`. Die Modellposition ist nur intern beziehungsweise über Benutzerattribute vorhanden und kann im Transformfeld nicht direkt auf einen Punkt eines anderen Abschnitts kopiert werden. Für die exakte Ausrichtung fehlt damit ein brauchbarer sichtbarer und editierbarer Positionswert.
- Für diesen Nachtest wurde kein neuer Smoke-Lauf gemeldet. Das Resultat `37/0/0` gehört weiterhin zum vorherigen Stand vor diesen fehlgeschlagenen Laufzeitprüfungen.
- Fehlgeschlagener Nachtest vom 2026-08-16: Der GE wurde bei aktiver Zaunauswahl sehr träge und ruckelte. Ohne bewusste Bearbeitung meldete `Clear All Previews` 29 geänderte Fencepoints; dadurch blockierte auch `Delete Segment at Point` mit `Save or discard the other selected-placeable changes`. Basegame-Namen blieben technische Fallbacks wie `fence13`, Store-Icons fehlten, und `Test.lua` kompilierte wegen `Out of local registers ... exceeded limit 200` nicht.
- Nacharbeit und Nachtest vom 2026-08-16: Der verursachende `fencePointCoordinates`-Root samt zusätzlicher Testlokalen wurde vollständig zurückgenommen. Löschen speichert offene Änderungen desselben Zauns nun wie andere Strukturaktionen automatisch. Der vollständige GE-Smoke-Test bestand wieder mit `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`; der Benutzer bestätigte ausserdem, dass alle Zaunbearbeitungs-Buttons einwandfrei funktionierten. Diese Bestätigung ersetzt noch nicht die offenen Detailprüfungen von XML-Diff und Auswahlzuständen.
- Verbleibender Dialogbefund vom 2026-08-16: Basegame-Zeilen zeigten weiterhin technische Namen wie `fence13` und kein Store-Icon. Nur das transparente Bild des aktuellen Zauns war gegen den Himmel erkennbar; der weisse Hintergrund fehlte. Die Basegame-XMLs verweisen auf PNG-Dateien, installiert sind jedoch DDS-Dateien desselben Namens, und die Editor-I18N enthält die Basegame-Storetexte nicht. Der Katalog lädt deshalb nun eine eigene Basegame-I18N und verwendet bei fehlender PNG die vorhandene DDS. Hintergrund und Rahmen werden mit nativen Editor-Overlays statt mit dem im Draw-Listener wirkungslosen `drawFilledRect` erzeugt. Der reale Sichtnachtest dieser drei Korrekturen ist offen.
- Nächster Sichtnachtest vom 2026-08-16: Die Bilder erscheinen nun auch für die Katalogeinträge; die DDS-Auflösung ist damit real bestätigt. Der Hintergrund blieb jedoch rot, weil die erste Overlay-Korrektur eine rote Ein-Kanal-Textur verwendete. Er nutzt nun einen neutralen, deckenden Texel der gebündelten RGBA-Textur; ausserdem entspricht die normalisierte Höhe auf ausdrücklichen Wunsch direkt der Breite. Diese Darstellung benötigt einen erneuten Sichttest. Die Basegame-Namensauflösung funktioniert weiterhin nicht und wird nach dem gewünschten Zwischencommit erneut untersucht.
- Der danach erneut ausgeführte vollständige Smoke-Test bestand mit `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- Diagnose nach Zwischencommit `6b93d00`: Der Log zeigt trotz funktionierendem DDS-Pfad weiterhin durchgehend technische Basegame-Namen, jedoch keinen I18N-Ladefehler. Die separate `I18N`-Instanz wurde deshalb durch ein einmaliges, gecachtes natives Lesen von `l10n.elements.e#k/#v` ersetzt. Das Smoke-Fixture prüft nun zusätzlich den realen Basegame-Schlüssel `$l10n_shopItem_fenceEU_10`; Smoke- und Sichtnachtest dieser noch uncommitteten Korrektur sind offen.
- Erster Lauf des nativen Lesers fehlgeschlagen: `MPTFenceGateCatalog.lua:82` faltete die zusätzliche `gsub`-Rückgabe von `M79Utils.joinPath` als dritten Parameter in `table.insert` auf (`number expected, got string`). Dadurch blieb der Cache leer und das neue Basegame-Lokalisierungs-Fixture schlug in `Test.lua:2301` fehl. Der reale Lauf endete mit `35 bestanden, 1 fehlgeschlagen, 1 übersprungen`; der Lifecycle-Skip entstand erwartungsgemäss durch vorhandene Benutzervorschauen. Die Dateinamen werden nun vor dem Array-Eintrag einzeln gebunden und ein abgebrochener Versuch nicht mehr gecacht; erneuter GE-Nachtest offen.
- Abschliessender Nachtest der Namenskorrektur erfolgreich: Die Basegame-Zaunnamen erscheinen im Gate-Dialog als lokalisierte Anzeigenamen und der vollständige Smoke-Test endete mit `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Der weiterhin cyanfarbene Vorschauhintergrund und die weiteren Layoutwünsche werden erst nach dem angeforderten Zwischencommit bearbeitet.
- Nacharbeit nach Commit `3980ba8`: Die Vorschau verwendet die für GE vertikal korrigierte Koordinate des neutralen RGBA-Texels und wird etwas höher gezeichnet. Der Icon-Hinweis steht als schmale Zeile oberhalb der Listbox, die dadurch wieder die volle Breite erhält. Jede Gate-Zeile zeigt nach dem Anzeigenamen zusätzlich den bisherigen kurzen XML-Dateinamen. Der reale Sichtnachtest dieser UI-Änderungen ist offen.
- Erster Sichtnachtest der UI-Nacharbeit: Vorschau, Position, Listbox und Dateinamen funktionieren. Beim Öffnen meldete GE für den Hinweis im `UIRowLayoutSizer` noch `The vertical alignment parameter must be TOP`; die Ausrichtung wurde von `CENTER` auf `TOP` korrigiert. Der warnungsfreie GE-Nachtest ist offen.
- Abschliessender GE-Nachtest erfolgreich: Nach der oberen Textausrichtung öffnet der Gate-Katalog ohne die neue Alignment-Warnung. Der neutrale Vorschauhintergrund, die höhere quadratische Vorschau, der Hinweis oberhalb der vollbreiten Listbox und der zusätzliche kurze XML-Dateiname funktionieren wie angefordert.
- Detailnacharbeit nach diesem Nachtest: Die Storebild-Vorschau verwendet statt höchstens 256 Pixeln nun die native FS25-Breite von 512 Pixeln. Der Transform des letzten `fencePoint_###_end` übernimmt die lokale Richtung des eingehenden Segments, damit sein Gizmo wie bei Start und Joint ausgerichtet ist. `Delete Segment at Point` leitet das einzige Segment oder Gate eines normalen temporären Fence-Placeables ohne zweite Bestätigung an den atomaren vollständigen Placeable-Löschpfad weiter; Stall- und echte Preplaced-Placeables sind ausgeschlossen. GE-Sicht- und Löschtest dieser drei Änderungen offen.
- Abschliessender Detailnachtest erfolgreich: Die 512-Pixel-Vorschau ist deutlich besser lesbar, die Endpunkt-Gizmoausrichtung und die automatische vollständige Löschung des Einsegment-Gate-Placeables funktionieren. Der Log bestätigt Backup, Entfernung genau einer Vorschau und Auswahl des Nachbareintrags. Beim sehr schnellen Wechsel der Gate-Auswahl trat einmal ein kurzer, selbstauflösender Hänger auf; der aktuelle Log enthält dazu keine neue MPT-, Lua- oder Bildlade-Warnung. Der vollständige GE-Smoke-Test endete mit `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- Neuer gemeinsamer Abschlusslauf vom 2026-08-25: Die markierten Vorschau-, Auswahl-, Katalog-, Struktur-, Speicher-, Reload- und Map-Save-Prüfungen wurden bestätigt. Der Smoke-Test endete mit `41 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten Logabschnitt trat keine neue Lua-Laufzeitmeldung auf. Die am 2026-08-26 korrigierte Randpunktverlängerung, Runtime-Key-Neuzuordnung und Root-Verankerung wurden anschliessend manuell erfolgreich nachgetestet. Der erste automatisierte Nachlauf endete wegen zweier danach korrigierter Fixture-Abweichungen mit `39 bestanden, 2 fehlgeschlagen, 0 übersprungen`; der Wiederholungslauf bestand danach mit `41 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

________________________________________________________________________________

## T72 – Gesperrte Zaunabschnitte und Fence-Katalog

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

- [x] Einen normalen Zaun mit mehreren `Zaunabs. ###` vollständig neu laden. Ein Klick auf die erzeugte Geometrie bleibt an der vorgesehenen gesperrten `fenceSeries_###`- beziehungsweise Preview-Grenze; interne `fenceGeometry`-Gruppen werden nicht als frei transformierbare Ziele ausgewählt.
- [x] Jeden Start-, Joint- und End-Fencepoint direkt im Scenegraph und im Toolkit-Tree auswählen und zulässig verschieben. Die gesperrte Abschnittsgruppe darf Auswahl, Gizmo und automatische Vorschauaktualisierung der Fencepoints nicht blockieren.
- [x] `Insert New Fence` ohne ausgewähltes Placeable öffnen. Der Katalog enthält deduplizierte Basegame-, Map- und extrahierte Mod-Zäune mit Herkunft, lokalisiertem Anzeigenamen, kurzem XML-Dateinamen und Storebildvorschau.
- [x] Mehrere Katalogeinträge wechseln. Vorhandene PNG- und DDS-Storebilder aktualisieren sich über denselben neutral hinterlegten Viewport-Renderer wie beim Gate-Katalog; fehlende Bilder verhindern die Auswahl nicht.
- [x] Den Dialog einmal mit `Cancel` und einmal über `X` schliessen. `placeables.xml`, Dependencies, Vorschauen und Auswahl bleiben unverändert.
- [x] Je einen Basegame-, Map- und extrahierten Mod-Zaun einfügen. Jeder neue XML-Eintrag besitzt eine neue eindeutige `uniqueId`, die korrekte `filename`-/`modName`-Herkunft und genau ein 2 m langes normales Standardsegment am Kamera-/Terrain-Spawnpunkt.
- [x] Für jeden eingefügten Zaun Backup, unveränderte bestehende XML-Teilbäume, gegebenenfalls genau eine neue Mod-Dependency, geladene Vorschau sowie Auswahl in Toolkit-Tree und Scenegraph prüfen.
- [x] Danach `Save Selected Changes`, `Reload XML Data`, Map-Save und einen vollständigen GE-Smoke-Test ausführen. Bestehende Nicht-Zaun-Abläufe unter `Add Placeable` bleiben unverändert; im relevanten Logabschnitt treten keine neuen Lua-, XML-, Overlay- oder Layoutwarnungen auf.
- [x] Toolkit mehrfach öffnen und schliessen. Der zusätzliche Toolbar-Button bleibt vollständig sichtbar; `requested window size` und `initialized to` bleiben stabil.

Ergebnis:

- Bestanden. Der Benutzer bestätigte die vollständige T72-Abnahme einschliesslich Katalog, Renderer, Auswahl, XML und Dependencies. Der vollständige GE-Smoke-Test endete mit `38 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

________________________________________________________________________________

## T73 – Toolkit-Tree- und Preview-Index-Optimierung

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

- [x] Toolkit nach einem vollständigen GE-Neustart ohne wiederverwendbare Preview-Sitzung öffnen. Die Placeable-Root-Einträge erscheinen einmal; nach Abschluss des Fortschrittsdialogs werden Status und Zaun-Unterbäume aktualisiert, ohne dass der vollständige Tree sichtbar geleert und erneut aufgebaut wird. Fence-/Stall-Placeable-Nodes sowie `Zaunabs. ###` sind danach zugeklappt.
- [x] Während oder unmittelbar nach dem Startladen eine Fencepoint-, Gate- oder `Zaunabs. ###`-Unterzeile auswählen. Nur deren Parent-Pfad wird geöffnet; alle anderen Fence-/Stall-Placeable-Nodes bleiben zugeklappt.
- [x] Je ein normales `Add Mod Placeable`, ein `Insert New Fence` und ein referenziertes oder importiertes Preplaced-Placeable einfügen. Der vollständige Toolkit-Tree wird pro Aktion höchstens einmal aufgebaut und der neue Eintrag bleibt in Toolkit-Tree und Scenegraph ausgewählt.
- [x] Beim Einfügen eines Placeables aus einem bisher nicht verwendeten extrahierten Mod prüfen, dass der neue Quellenfilter nach dem einmaligen Tree-Aufbau vorhanden ist.
- [x] Einen absichtlich nicht ladbaren Testeintrag verwenden. Der neue Eintrag erscheint einmal mit `NOT LOADED`, der Creator meldet den Preview-Fehler und es erfolgt keine falsche Scenegraph-Auswahl.
- [x] `Reload XML Data` auf einer Map mit mehreren normalen Zäunen, Stallzäunen und Preplaced-Gruppen ausführen. Reihenfolge, Quellenfilter, eingeklappte Zaunabschnitte, Auswahlwiederherstellung und Preview-Status bleiben korrekt.
- [x] Einen gültigen `isPreplaced`-Eintrag ohne `#filename` verwenden, dessen Scenegraph-Node eine passende `uniqueId` und `xmlFilename` wie `$data/placeables/brandless/farmerKioskSmall/farmerKioskSmall.xml` besitzt. Nach `Reload XML Data` bleibt der Node geladen und es erscheint keine falsche `[MISSING_XML] Filename is empty`-Meldung.
- [x] Die Dauer und sichtbaren Tree-Aufbauten vor und nach der Optimierung auf derselben Map vergleichen und den relevanten GE-Logabschnitt sichern.
- [x] Den vollständigen GE-Smoke-Test ausführen. Erwartet werden `39 bestanden, 0 fehlgeschlagen, 0 übersprungen`, sofern kein dokumentierter umgebungsabhängiger Skip vorliegt.

Ergebnis:

- Bestanden. Tree-Aufbau, Preview-Index-Aktualisierung, zugeklappte Fence-/Stall-Nodes und der dateilose Preplaced-Reload wurden im GIANTS Editor bestätigt. Der GE-Smoke-Test endete mit `39 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- T73-Abschlussprüfung vom 2026-08-16 auf Funktionsstand `16f2045`: Der letzte reale Reload meldete `387 geladen, 1 vorhanden, 0 fehlgeschlagen`; der folgende Smoke-Abschnitt enthielt keine neue Lua-, XML-, Overlay- oder Layoutproblemzeile. Der Referenzcheck bestand mit `308` öffentlichen Funktionen, `7` expliziten dynamischen Callbacks und `10` expliziten Testexporten. Alle `8` PowerShell-Dateien sowie die Repository-XML wurden erfolgreich geparst; `git diff --check` blieb sauber. Es war keine weitere Lua-Codekorrektur erforderlich. Die anschliessende repositoryweite Sourcecode-Prüfung ist separat in `SourceCodeReview.md` dokumentiert.

________________________________________________________________________________

## T74 – uniqueId-Präfix und Savegame-Zuordnung

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

- [x] GE vollständig neu starten und `Lua/Testing/Test.lua` genau einmal ausführen. Erwartet werden `39 bestanden, 0 fehlgeschlagen, 0 übersprungen`; insbesondere müssen Präfixnormalisierung, Konvertierungskollision und Savegame-Import-Zuordnung bestehen.
- [x] Ein normales Basegame- oder Map-Placeable mit einer generierten `placeable<Hash>`-ID auswählen, `Convert Placeable` bestätigen und die Map speichern. Der XML-Eintrag besitzt danach `isPreplaced="true"` und eine ID im Schema `preplaced_<Scenegraph-Name>_0<Hash>`; die letzten 32 Zeichen entsprechen exakt dem alten Hash. Scenegraph- und XML-ID stimmen vollständig überein.
- [x] Mit einem vor der Konvertierung erstellten Spielstand `Import Savegame` ausführen. Der Savegame-Eintrag `placeable<Hash>` wird als bereits vorhanden erkannt, nicht erneut importiert und verändert die neue Preplaced-ID nicht.
- [x] Einen synthetischen oder gesicherten Testbestand mit `placeable_<Name>_0<Hash>` und `placeable<Hash>` beziehungsweise einer `preplaced_...`-Variante desselben 32-stelligen Hashes anlegen und `Reload XML Data` ausführen. Beide Tree-Einträge zeigen `ERROR`; `Convert Placeable` bricht bereits vor dem Bestätigungsdialog mit einem eindeutigen Identitätskonflikt ab. Auch der Import bleibt vor dem Schreiben gesperrt; es entsteht kein Backup und keine XML-Änderung.
- [x] Einen Eintrag mit benutzerdefinierter ID wie `sellingStationTrain01` prüfen. Konvertierung und Import behandeln diese ID weiterhin vollständig und verändern sie nicht aufgrund eines vermeintlichen Hashsuffixes.
- [x] Abschliessend `Reload XML Data`, `Validate Data`, Toolkit-Neustart und Map-Neustart ausführen. Der konvertierte Node bleibt geladen und eindeutig zugeordnet; im relevanten Logabschnitt treten keine neuen Lua- oder XML-Fehler auf.

Ergebnis:

- Erster Realtest vom 2026-08-17 fehlgeschlagen: Nach der manuellen Kombination `placeable_horseBarnSmall_0920d12c8abdb856ce058bc68d2348044` und `placeable920d12c8abdb856ce058bc68d2348044` sowie `Reload XML Data` öffnete `Convert Placeable` weiterhin den Bestätigungsdialog. Ursache war die zu enge Erkennung, die nur `placeable<Hash>` und `preplaced_...<Hash>`, aber keine benannte `placeable_...<Hash>`-Variante normalisierte.
- Die Erkennung umfasst nun alle `placeable...`- und `preplaced_...`-IDs mit 32-stelligem Hex-Suffix. Der Cache markiert beide kollidierenden Einträge mit `DUPLICATE_UNIQUE_ID_IDENTITY`; der erneute Realtest nach einem vollständigen GE-Neustart wurde vom Benutzer vollständig bestätigt.
- Der aktuelle GE-Log enthält den vollständigen Smoke-Abschnitt mit allen einzelnen PASS-Zeilen und dem Abschluss `39 passed, 0 failed, 0 skipped`. T74 ist damit bestanden.

________________________________________________________________________________

## T75 – Horizontale Toolbar-Reiter

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

- [x] Toolkit nach einem vollständigen GE-Neustart öffnen. Unter den dauerhaft sichtbaren Aktionen erscheinen in einer Zeile die Reiter `Placeables`, `Fence` und `Advanced`; nur der aktive Aktionsbereich ist sichtbar. Quellenliste, Placeable-Tree und Statuszeile bleiben bei jedem Reiter sichtbar.
- [x] Zwischen allen drei Reitern wechseln. Der aktive Reiter besitzt seine Gruppenfarbe, die beiden inaktiven Reiter bleiben neutral. Tree- und Scenegraph-Auswahl, Kameraposition, offene Vorschauänderungen und Reiterinhalt dürfen durch den Wechsel nicht fachlich verändert werden.
- [x] Im Reiter `Fence` die Reihenfolge prüfen: `Insert New Fence`, `Insert New Fence Section`, `Insert Segment at Point`, `Insert Gate at Point`, `Update Fence Preview`, `Reverse Fence Section`, danach mit Abstand und Warnfarbe `Delete Segment at Point`. Jede bestehende Aktion einmal im passenden Auswahlzustand ausführen.
- [x] Im Reiter `Advanced` abwechselnd `boughtWithFarmlandOverwrite` und `canBeDeletedOverwrite` wählen. Die gemeinsame Checkbox übernimmt jeweils den aktuellen Wert des ausgewählten Placeables; `Add / Update Attribute` und `Delete Attribute` verändern ausschliesslich das in der Auswahl angezeigte Attribut.
- [x] Den Reiter `Fence` aktiv lassen, Toolkit schliessen und für dieselbe Map erneut öffnen. `Fence` wird wiederhergestellt. Danach eine zweite Map mit `Placeables` öffnen und zurückwechseln; beide Maps behalten ihren eigenen letzten Reiter.
- [x] Toolkit bei Standardgrösse und unterstützter Mindesthöhe mehrfach öffnen und schliessen. Kein Button ist abgeschnitten, die Toolbar erzwingt keine zusätzliche Fensterhöhe und im GE-Log stimmen `requested window size` und `initialized to` bei jedem Lauf überein.
- [x] Den vollständigen GE-Smoke-Test ausführen. Im relevanten Logabschnitt dürfen keine neuen Lua-, Sizer-, Alignment- oder Sichtbarkeitsfehler auftreten.

Ergebnis:

- Erster GE-Sichttest fehlgeschlagen: `Fence` und `Advanced` schalteten aktiv, ihre Inhalte blieben jedoch leer und wurden nahezu unsichtbar beim Mapnamen am linken oberen Fensterrand gezeichnet. Ursache waren nicht neu eingepasste Panels, die beim initialen Fensteraufbau versteckt waren.
- Der GE-Nachtest nach der Layoutkorrektur bestätigte T75 vollständig. Der anschliessende Smoke-Test endete mit `[MPT TEST] Finished: 39 passed, 0 failed, 0 skipped`.
- Ergonomische Folgeoptimierung: `Clear All Previews`, `Save Selected Changes` und `Save All Changes` wurden dauerhaft zwischen Datenaktionen und Reiter verschoben. Die neue Reihenfolge wurde im abschliessenden GE-Sichttest bestätigt.

________________________________________________________________________________

## T76 – Geschlossene Zaunabschnitte öffnen und Gate-Ränder verbinden

Status: [x] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

- [x] GE vollständig neu starten und `Lua/Testing/Test.lua` genau einmal ausführen. Geschlossene/geöffnete Serien sowie Gate-Start, Gate-Ende und isoliertes Gate müssen als eigene PASS-Fixtures erscheinen; im relevanten Logabschnitt treten keine neuen Lua-Fehler auf.
- [x] Einen eindeutig geschlossenen normalen Zaunabschnitt laden. Im Toolkit-Tree steht `Zaunabs. ### (geschlossen)` und der Abschnitt enthält nur Joints, keinen erfundenen Start- oder Endpunkt.
- [x] Einen normalen Joint wählen und `Open/Close Fence at Point` zum Öffnen ausführen. Ohne Backup oder XML-Änderung erscheinen am selben Ort ein getrennt auswählbares `end` und `start`; beide sind im Toolkit-Tree erreichbar und der Endpunkt bleibt in Tree sowie Scenegraph ausgewählt.
- [x] Ohne einen der beiden Punkte zu bewegen `Reload XML Data` ausführen sowie den Vorgang wiederholen und das Toolkit schliessen/öffnen. Der unveränderte Abschnitt ist danach wieder geschlossen und besitzt keine dauerhaft erfundene Öffnungsmetadaten.
- [x] Erneut öffnen, genau eine Seite weiter als die Topologietoleranz verschieben und `Save Selected Changes` ausführen. Es entsteht ein Backup, nur diese Segmentseite wird geschrieben und der Neuaufbau zeigt genau einen offenen Start und ein offenes Ende; unbeteiligte Segmente und Nutzdaten bleiben unverändert.
- [x] Eine unveränderte temporäre Öffnung über einen ihrer Randpunkte mit `Open/Close Fence at Point` wieder schliessen. Der ursprüngliche Joint und die Auswahl erscheinen ohne Backup oder XML-Änderung erneut.
- [x] Einen dauerhaft offenen Abschnitt mit seinem eigenen Start und Ende schliessen: Einen Randpunkt horizontal innerhalb von 0,5 m bewegen und warten. Die automatische Vorschau rastet sichtbar ein; `Save Selected Changes` erzeugt danach einen geschlossenen Abschnitt und wählt den neuen Joint aus.
- [x] `Open/Close Fence at Point` zum Öffnen an einem Gate-Joint und einem Stallzaun versuchen. Beide Fälle werden ohne Vorschau- oder XML-Änderung verständlich abgelehnt.
- [x] Bei einer normalen mehrsegmentigen Serie je ein Gate am Serienstart und am Serienende als vollständige starre Einheit horizontal in die Nähe eines reziprok eindeutigen Gegenpunkts verschieben. Das Gate rastet bereits in der automatischen Vorschau innerhalb von 0,5 m ein, behält exakt seine Breite und führt seinen inneren Partnerpunkt samt angeschlossener Segmentseite translationsgleich mit; nach dem Speichern entsteht eine gemeinsame Serie.
- [x] Zwei Gate-Serien desselben Fence-Placeables direkt `end -> start` verbinden und speichern. Nach dem Neuaufbau besteht genau eine `Zaunabs. ###`-Serie mit zwei separat auswählbaren vollständigen `gate_###`-Einheiten; am gemeinsamen Anschluss erscheinen keine `gatePoint_###_locked`-Einträge. Beide Gates behalten Breite, Segment-ID und eigenen Partnerpunkt.
- [x] Nach vollständigem GE-Neustart `Lua/Testing/Test.lua` ausführen. Das neue Fixture `Adjacent gates keep separate rigid controls in one fence series` besteht; gegenüber dem vorherigen Lauf kommt genau ein PASS hinzu, es gibt `0 fehlgeschlagen` und keine neue Lua-Laufzeitmeldung. Der bestehende Preview-Lifecycle-Skip darf weiterhin vom Ausgangszustand abhängen.
- [x] Einen normalen Serienstart horizontal höchstens 0,5 m neben ein stationäres Gate-Ende setzen, dessen Y-Höhe um mehr als 0,5 m abweicht. Die Vorschau rastet trotzdem sichtbar auf alle XYZ-Koordinaten des Gate-Endes ein; erst der anschliessende Save schreibt XML.
- [x] Ein isoliertes beziehungsweise überlagertes Gate und ein fremdes Einsegment-Gate-Placeable in dieselbe Nähe bringen und speichern. Keines davon wird automatisch einer anderen Zaunserie zugeordnet.
- [x] Abschliessend `Save All Changes`, `Reload XML Data`, Toolkit-Neustart und Map-Save prüfen. Tree-/Scenegraph-Auswahl, Backups, Segment-IDs, XML-Indizes und unbekannte XML-Daten bleiben korrekt.

Ergebnis:

- Bestanden am 2026-08-25. Öffnen, unverändertes Wiederschliessen, dauerhaftes Trennen und erneutes Schliessen einer Serie, horizontales automatisches Vorschau-Einschnappen ohne Y-Abstandsrestriktion sowie Gate-Randverbindungen wurden real bestätigt.
- Zwei direkt verbundene Gates blieben in genau einer Zaunserie als zwei getrennt auswählbare starre `gate_###`-Einheiten erhalten; am gemeinsamen Anschluss erschienen keine gesperrten Gatepunkte. Das Fixture `Adjacent gates keep separate rigid controls in one fence series` bestand.
- Der aktuelle GE-Log enthält dreimal den Abschluss `[MPT TEST] Finished: 41 passed, 0 failed, 0 skipped`, bestätigt das horizontale Einschnappen vor dem XML-Schreiben und enthält keine neue Lua-Laufzeitmeldung. Die übrigen Warnungen betreffen bekannte externe I3D-, Foliage- und Scriptordner-Befunde.

________________________________________________________________________________

## Abschluss

- Gesamtergebnis: [ ] freigegeben  [x] Nacharbeit erforderlich
- Offene Fehler/Tickets: Für die aktuelle Zaunlöschungs- und Root-Ankernacharbeit bestehen keine offenen Punkte. Der Map-Stall-Fall aus T48 und die zwei Stichproben aus T55 sind mangels vollständiger Abnahme weiterhin offen.
- Nächster Schritt: Die verbleibenden älteren T48-/T55-Stichproben bei Gelegenheit separat abnehmen.
- Unterschrift/Datum: __________________________________________________________
