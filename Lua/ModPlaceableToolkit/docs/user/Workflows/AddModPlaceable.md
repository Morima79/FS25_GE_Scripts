# Mod-Placeable hinzufügen

[English](../en/Workflows/AddModPlaceable.md)

Dieser Workflow fügt ein Placeable aus einer ZIP oder einem entpackten Mod in die Map-`placeables.xml` ein und erstellt eine temporäre Vorschau zur Positionierung im GIANTS Editor.

[Zur Workflow-Übersicht](../Workflows.md)

## Voraussetzungen

- Das Toolkit hat den automatischen Ladevorgang abgeschlossen.
- Der gemeinsame **Mods Folder** ist korrekt eingestellt.
- Für den ZIP-Import muss der Mod-Ordner vorhanden und beschreibbar sein. Der ZIP-Dateiname ohne Endung entspricht dem Modnamen.
- Einzelne XML-Dateien kannst Du weiterhin direkt unter `<Mods Folder>/<Modname>/` und in dessen Unterordnern auswählen.

## Placeable hinzufügen

1. Öffne den Reiter **Placeables**.
2. Wähle **Add Mod Placeable**.
3. Wähle eine Mod-ZIP aus einem beliebigen Ordner oder die XML eines entpackten Mods. Enthält die ZIP mehrere Placeables, wähle das gewünschte Objekt aus der Liste. Sie zeigt die lesbaren Placeables aus den Store-Einträgen der `modDesc.xml`. Bei einem einzigen Objekt entfällt die Liste.
4. Besitzt das Placeable eine auflösbare `husbandry.fence`-Konfiguration, wähle **Standard fence**, **Start/end pieces** oder **Without fence**. **Abbrechen** oder Schliessen verwirft die Stallplatzierung. Eine bereits installierte ZIP bleibt im Mod-Ordner.
5. Warte, bis der neue Eintrag und seine Vorschau erstellt wurden.
6. Kontrolliere, ob das neue Placeable im Toolkit-Baum ausgewählt ist und im Scenegraph unter `ModPlaceableToolkit_Temporary` mit dem XML-Dateinamen als Mindestbezeichnung erscheint.

## ZIP-Import

Nach der Objektauswahl kopiert das Toolkit die externe ZIP in den eingestellten Mod-Ordner. Die Quelldatei bleibt erhalten. Erst danach lädt es die Definition und die Vorschau aus dem Zielordner. Ein Abbruch in der Objektliste kopiert nichts.

- Eine bereits vorhandene identische ZIP wird wiederverwendet.
- Scheitert die erste Kopie und liegt am Ziel eine Datei mit unbekanntem Inhalt, bleibt sie erhalten. Prüfe vor dem nächsten Import, ob sie vollständig ist oder von einem anderen Programm stammt.
- Ändert sich die externe ZIP während der Auswahl, bricht der Kopiervorgang vor dem Ersetzen der installierten Mod ab. Wähle die Datei erneut aus.
- Bei abweichendem Inhalt fragt das Toolkit vor dem Ersetzen nach. Die Änderung betrifft alle Karten, die diesen Mod-Ordner nutzen. Bei **Nein** endet der Import.
- Ein gleichnamiger entpackter Ordner kann die ZIP im GE verdecken. Wähle die XML im Mod-Ordner oder löse den Namenskonflikt.
- Der GE kann bereits geöffnete ZIP-Inhalte zwischenspeichern. Kann er die neue Definition nach dem Ersetzen nicht lesen, versucht das Toolkit die bisherige ZIP wiederherzustellen. Beachte die Meldung, starte den GE neu und wiederhole den Import vor dem Öffnen der Mod.

## Änderungen an der Karte


- Es erstellt vor dem Schreiben ein Backup der Map-`placeables.xml`.
- Es ergänzt einen neuen XML-Eintrag mit eindeutiger `uniqueId`.
- Es ergänzt bei Bedarf die Mod-Abhängigkeit in der `modDesc.xml`.
- Es erstellt eine temporäre Vorschau und wählt den neuen Eintrag aus.
- Bei einem Mod-Stall schreibt es die gewählte Stallzaunvariante in derselben atomaren XML-Transaktion und lädt die eingebettete Stallzaunvorschau direkt mit.

Wird eine Fence-Definition ausgewählt, entsteht statt eines normalen Gebäude-Placeables ein neuer Zaun am Kamera-/Terrain-Spawnpunkt. Die Länge des ersten Segments entspricht der ersten normalen `panel#length` der gewählten Fence-XML; sie ist nicht fest auf `2 m` gesetzt.

## Positionieren und speichern

1. Verschiebe und rotiere die ausgewählte Vorschau mit den Werkzeugen des GIANTS Editors.
2. Wähle **Save Selected Changes**.
3. Kontrolliere die Erfolgsmeldung in Statuszeile und GE-Konsole.
4. Prüfe die geänderte `placeables.xml` nach Möglichkeit mit einem Git-Diff.

Für mehrere gleichzeitig bearbeitete Placeables kannst Du stattdessen **Save All Changes** verwenden.

## Wichtige Einschränkung

Beim Hinzufügen über **Add Mod Placeable** gibt es ausser der dokumentierten Stallzaunwahl keine Konfigurationsauswahl wie beim Platzieren im Spiel. Das Toolkit verwendet die Grundkonfiguration der gewählten Placeable-XML.

Soll eine im Spiel gewählte Konfiguration übernommen werden, platziere das Placeable im Spiel und verwende danach den Workflow [Placeables aus einem Savegame importieren](ImportSavegamePlaceables.md).

## Ergebnis kontrollieren

- Der neue Eintrag besitzt eine eindeutige `uniqueId`.
- `filename` und `modName` verweisen auf den gewählten Mod.
- Position und Rotation entsprechen der Vorschau.
- Die benötigte Mod-Abhängigkeit ist in der `modDesc.xml` vorhanden.
- Das XML-Backup wurde im konfigurierten Backup-Ordner erstellt.

![Neu hinzugefügtes Mod-Placeable mit ausgewählter temporärer Vorschau.](../images/12AddedModPlaceable.jpg)

*Neu hinzugefügtes Mod-Placeable mit ausgewählter temporärer Vorschau.*
