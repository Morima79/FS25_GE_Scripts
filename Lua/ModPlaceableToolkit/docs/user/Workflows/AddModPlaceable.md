# Mod-Placeable hinzufügen

Dieser Workflow fügt ein Placeable aus einem entpackten Mod in die Map-`placeables.xml` ein und erstellt eine temporäre Vorschau zur Positionierung im GIANTS Editor.

[Zur Workflow-Übersicht](../Workflows.md)

## Voraussetzungen

- Das Toolkit hat den automatischen Ladevorgang abgeschlossen.
- Der gemeinsame **Extracted Mod Folder** ist korrekt eingestellt.
- Der gewünschte Mod liegt entpackt direkt unterhalb dieses Ordners.
- Die Placeable-XML des Mods ist bekannt oder über den Dateidialog auffindbar.

Beispiel:

```text
ExtractedMods/
└─ FS25_MachineBarn/
   └─ placeables/
      └─ machineBarn.xml
```

## Placeable hinzufügen

1. Öffne den Reiter **Placeables**.
2. Wähle **Add Mod Placeable**.
3. Wähle die Placeable-XML innerhalb des entpackten Mods.
4. Besitzt das Placeable eine auflösbare `husbandry.fence`-Konfiguration, wähle **Standard fence**, **Start/end pieces** oder **Without fence**.
5. Warte, bis der neue Eintrag und seine Vorschau erstellt wurden.
6. Kontrolliere, ob das neue Placeable im Toolkit-Baum ausgewählt ist und im Scenegraph unter `ModPlaceableToolkit_Temporary` mit dem XML-Dateinamen als Mindestbezeichnung erscheint.

Das Toolkit führt dabei folgende Änderungen aus:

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

<!-- SCREENSHOT
Datei: ../images/WorkflowAddModPlaceable.png
Motiv: Neu hinzugefügtes Mod-Placeable im Toolkit-Baum und die ausgewählte mptPreview-Vorschau im Scenegraph.
Bildunterschrift: Neu hinzugefügtes Mod-Placeable mit temporärer Vorschau.
-->
