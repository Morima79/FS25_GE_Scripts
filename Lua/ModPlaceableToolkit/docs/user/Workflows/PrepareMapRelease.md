# Map für die Veröffentlichung vorbereiten

Dieser Workflow entfernt temporäre Toolkit-Vorschauen und prüft, ob XML und Scenegraph vor einem Test oder einer Veröffentlichung konsistent sind.

[Zur Workflow-Übersicht](../Workflows.md)

## Vorbereitungen

- Alle beabsichtigten Placeable-, Metadaten- und Zaunänderungen sind abgeschlossen.
- Die Map befindet sich unter Versionsverwaltung oder wurde anderweitig gesichert.
- Die aktuelle `placeables.xml` und der Backup-Ordner sind korrekt eingestellt.

## Änderungen sichern

1. Wähle **Save All Changes**.
2. Prüfe Statuszeile und GE-Konsole.
3. Speichere die Map im GIANTS Editor, insbesondere nach Änderungen an echten Preplaced-Objekten.
4. Kontrolliere den Git-Diff.

## Temporäre Vorschauen entfernen

1. Wähle **Clear All Previews**.
2. Wenn ungespeicherte Änderungen erkannt werden, entscheide bewusst:
   - **Yes** speichert die Änderungen und entfernt danach die Vorschauen.
   - **No** verwirft die Änderungen und entfernt die Vorschauen.
3. Kontrolliere im Scenegraph, dass `ModPlaceableToolkit_Temporary` beziehungsweise dessen Vorschauen entfernt wurden.

Echte `preplaced_*`-Objekte werden durch **Clear All Previews** nicht gelöscht.

## Abschlussvalidierung

1. Wähle **Validate Data**.
2. Prüfe, dass keine temporären Vorschauen mehr gemeldet werden.
3. Behebe verbleibende XML-, ID-, Dependency- oder Preplaced-Inkonsistenzen.
4. Speichere die Map erneut, falls eine Reparatur den Scenegraph verändert hat.
5. Prüfe den finalen Git-Diff.

## Empfohlener Abschlusstest

- Map im GIANTS Editor schliessen und erneut öffnen.
- Toolkit starten und den automatischen Ladevorgang auf Fehler prüfen.
- Erneut **Validate Data** ausführen.
- Temporäre Vorschauen vor dem endgültigen Speichern wieder entfernen.
- Map im Spiel laden und relevante Placeables, Zäune, Gates und Stallfunktionen testen.

## Checkliste

- [ ] Alle beabsichtigten Änderungen gespeichert
- [ ] Map-I3D gespeichert
- [ ] Temporäre Vorschauen entfernt
- [ ] Keine unerwarteten Validierungsfehler
- [ ] `placeables.xml` und `modDesc.xml` geprüft
- [ ] Git-Diff geprüft
- [ ] Map im Spiel getestet

<!-- SCREENSHOT
Datei: ../images/WorkflowPrepareMapRelease.png
Motiv: Toolkit nach Clear All Previews mit leerem temporärem Preview-Bereich und erfolgreicher abschliessender Statusmeldung oder Validierung.
Bildunterschrift: Bereinigter Toolkit-Stand vor dem Speichern und Veröffentlichen der Map.
-->
