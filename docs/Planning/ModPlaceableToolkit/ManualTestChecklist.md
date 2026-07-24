# ModPlaceableToolkit – manuelle Testcheckliste

Stand: 2026-07-24

Diese Checkliste enthält die Tests, die im GIANTS Editor manuell durchgeführt oder abschließend manuell bestätigt werden sollen. Automatisierte Smoke-Tests T01–T10 bleiben in `Lua/Testing/Test.lua` und `Lua/ModPlaceableToolkit/Scenarios.md` dokumentiert.

## Testlauf

- Map/Projekt: ______________________________________________
- Branch/Commit: ____________________________________________
- GIANTS-Editor-Version: **10.0.13**
- Tester: Morima
- Datum: ____________________________________________________
- Sicherheitskopie von `placeables.xml` erstellt: [x] (in Git Versioniert)
- Arbeitsbaum beziehungsweise Ausgangs-Diff gesichert: [ ]

Ergebniskennzeichnung: `[x]` bestanden, `[ ]` offen, `[!]` fehlgeschlagen, `[-]` nicht anwendbar.

## T11 – Temporäre Preview-Nodes sicher entfernen

Status: [ ] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [ ] Mindestens zwei temporäre Vorschauen unter `ModPlaceableToolkit_Temporary` laden.
- [ ] Mindestens einen echten `preplaced_*`-Node als Sentinel im Scenegraph festhalten.
- [ ] Hash oder Diff der `placeables.xml` sichern.

Durchführung:

- [ ] `Clear Preview Nodes` anklicken.
- [ ] Sicherheitsabfrage bestätigen.
- [ ] Scenegraph kontrollieren.
- [ ] `placeables.xml` mit dem Ausgangsstand vergleichen.

Erwartetes Ergebnis:

- [ ] `ModPlaceableToolkit_Temporary` wurde vollständig entfernt.
- [ ] Alle darin enthaltenen temporären Vorschauen wurden entfernt.
- [ ] Echte `preplaced_*`-Nodes sind unverändert vorhanden.
- [ ] `placeables.xml` wurde nicht verändert.
- [ ] Die Release-Validierung meldet keine temporären Vorschauen mehr.

Bemerkungen:

________________________________________________________________________________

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

Status: [ ] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [ ] Test-Mod-Placeable in `placeables.xml` vorhanden.
- [ ] Zugehöriger entpackter Mod ist im konfigurierten Extract-Ordner vorhanden.
- [ ] Zugehörige Dependency fehlt kontrolliert in `modDesc.xml`.
- [ ] Sicherung beziehungsweise Diff von `modDesc.xml` erstellt.

Durchführung:

- [ ] Toolkit neu laden.
- [ ] `Validate` ausführen und die fehlende Dependency im Report bestätigen.
- [ ] `Dependencies` ausführen.
- [ ] `modDesc.xml` kontrollieren.

Erwartetes Ergebnis:

- [ ] Die fehlende Dependency wurde genau einmal ergänzt.
- [ ] Die eigene Map-Mod-ID wurde nicht als Dependency ergänzt.
- [ ] Bereits vorhandene Dependencies blieben unverändert.
- [ ] Die XML bleibt gültig und lässt sich nach einem GE-Neustart laden.
- [ ] Eine erneute Validierung meldet die Dependency nicht mehr als fehlend.

Bemerkungen:

________________________________________________________________________________

________________________________________________________________________________

## T14 – Ungenutzte Dependency beibehalten

Status: [ ] bestanden  [ ] fehlgeschlagen  [ ] nicht anwendbar

Vorbereitung:

- [ ] Eine kontrolliert ungenutzte Test-Dependency ist in `modDesc.xml` vorhanden.
- [ ] Sicherung beziehungsweise Diff von `modDesc.xml` erstellt.

Durchführung:

- [ ] `Validate` ausführen.
- [ ] Warnung `UNUSED_DEPENDENCY` kontrollieren.
- [ ] `Dependencies` ausführen.
- [ ] `modDesc.xml` vergleichen.

Erwartetes Ergebnis:

- [ ] Die ungenutzte Dependency wird als Warnung gemeldet.
- [ ] Die ungenutzte Dependency wird nicht automatisch entfernt.
- [ ] Andere Dependencies bleiben unverändert.
- [ ] `modDesc.xml` bleibt gültig.

Bemerkungen:

________________________________________________________________________________

________________________________________________________________________________

## T15 – Debug-Listener bei Clear und Close entfernen

Status: [-] nicht ausführbar – Phase 6 noch nicht implementiert

Der Debug-Listener-Test bleibt T15. Der frühere ZIP-Extraktionstest entfällt, weil ZIP-Unterstützung nicht mehr zum Funktionsumfang gehört; T16 deckt neu die terrainadaptive Zaunvorschau ab.

Nach Implementierung von Phase 6 prüfen:

- [ ] Debug Draw aktivieren.
- [ ] `Clear Preview Nodes` ausführen.
- [ ] Prüfen, dass keine Boxen, Labels oder Linien weiter gezeichnet werden.
- [ ] Neue Vorschau laden und Debug Draw erneut aktivieren.
- [ ] Toolkit-Fenster schließen.
- [ ] Prüfen, dass der Draw-Listener entfernt wurde und keine GE-Fehler auftreten.
- [ ] Toolkit erneut öffnen und prüfen, dass genau ein Listener aktiv ist.

Bemerkungen:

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

## Abschliessender Real-Map-Regressionstest

Status: [ ] bestanden  [ ] fehlgeschlagen

- [ ] Ein Basegame-Placeable wird korrekt geladen.
- [ ] Ein Map-Placeable wird korrekt geladen.
- [ ] Ein Mod-Placeable wird korrekt geladen.
- [ ] Ein Parent-Placeable mit `deletedNodes` wird optisch korrekt geladen.
- [ ] Ein echtes Preplaced-Placeable wird erkannt und nicht dupliziert.
- [ ] Normale Zäune und Stallzäune folgen auf unebenem Gelände sichtbar dem Terrain.
- [ ] `Sync selected` ändert nur Position und Rotation des gewählten Eintrags.
- [ ] `Sync all` erstellt vor mehreren Änderungen ein Backup.
- [ ] Ein absichtlich fehlerhafter Eintrag verhindert die Verarbeitung gültiger Einträge nicht.
- [ ] `Clear Preview Nodes` entfernt keine echten Map-Inhalte.
- [ ] Map-Save und GE-Neustart funktionieren ohne temporären Preview-Root.
- [ ] Abschließende Validierung enthält keine ungeklärten Fehler.
- [ ] XML-Diff enthält keine unerwarteten Attribut- oder Sub-Tag-Änderungen.

Gesamtbemerkungen:

________________________________________________________________________________

________________________________________________________________________________

## Abschluss

- Gesamtergebnis: [ ] freigegeben  [ ] Nacharbeit erforderlich
- Offene Fehler/Tickets: _______________________________________________________
- Nächster Schritt: ____________________________________________________________
- Unterschrift/Datum: __________________________________________________________
