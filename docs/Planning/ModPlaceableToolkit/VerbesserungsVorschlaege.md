# Verbesserungsvorschläge für das ModPlaceableToolkit

## GUI

- **Fixed** Labels für die Pfad-Textfelder hinzufügen.
- **Fixed** Oberhalb der Liste und des Trees Labels mit der Anzahl der Einträge hinzufügen.
- **Fixed** Die Statusfarben sind zu grell und sollten heller eingestellt werden.
- **Fixed** Die Buttons besser gruppieren und benennen, zum Beispiel alle Buttons, die nur auf markierte Einträge angewendet werden, in einer Gruppe zusammenfassen.
- Das Aktualisieren beziehungsweise Neuladen der XML und der Vorschau zusammenfassen.
- Einen zusätzlichen Button zum Hinzufügen von Preplaceables ergänzen, wie es das originale GIANTS Toolkit macht. Zuvor soll eine Meldung bestätigen lassen, ob das Placeable wirklich unter der aktuell ausgewählten Transform Group erstellt werden soll.
  Diesen Button am unteren Rand einfügen.
- Den Button «Open XML» durch «Import Savegame Placeables XML» ersetzen. Dabei sollen alle Placeables übernommen werden, die in der Map-`placeables.xml` noch fehlen.
- Einen Button zum Hinzufügen von Mod-Placeables durch Auswahl einer XML-Datei aus den extrahierten Mods ergänzen.
- Die Toolbar mit den Buttons eventuell vertikal am linken Rand statt oben anordnen.
- **Fixed** Die Buttons eventuell durch Farben besser erkennbar machen oder farblich gruppieren.
- **Fixed** Fence-Einträge im Tree kompakt mit `[FENCE]` und einer eigenen blauen Zeilenfarbe kennzeichnen.
- **Fixed** Im Tree bei jedem Eintrag die Nummer aus der `placeable:N`-Kennung des Logs dreistellig mit führenden Nullen anzeigen, zum Beispiel `[003]`.
- **Fixed** Fence-Segmente im 3D-Ansichtsfenster mit eigenen cyan-blauen Boxen hervorheben. Der zugehörige Fence-Node soll im Scenegraph weiterhin normal ausgewählt werden.

## Workflow

- Ein zusätzliches Benutzerattribut für `<customImage filename="..." />` hinzufügen.
- **Fixed** Eine fehlende `uniqueId` ist eigentlich kein Fehler. Wenn die Karte im Spiel zum ersten Mal gespeichert wird, werden fehlende `uniqueId`s automatisch ergänzt. Bei der Validierung sollte gefragt werden, ob fehlende `uniqueId`s ergänzt werden sollen. Optional könnte dies bereits beim Laden geschehen oder über einen neuen Button zum Ergänzen fehlender `uniqueId`s.
- **Fixed** `newFence`-Zäune laden und als temporäre Vorschau anzeigen.
- **Fixed** Die Zäune der preplaced Basegame-Ställe laden und als getrennte temporäre Vorschau anzeigen.
- Das Verschieben eines kompletten Zauns ermöglichen und die entsprechend verschobenen `start`-/`end`-Koordinaten aller Segmente sicher in die `placeables.xml` zurückschreiben.
- Herausfinden, ob das `RiceField` korrekt positioniert werden kann.
- Ermitteln, ob sich die Position eines Placeables geändert hat, damit beim Schliessen des Fensters eine Meldung angezeigt wird, die fragt, ob die Positionen jetzt in die XML übernommen werden sollen. Das Gleiche gilt für hinzugefügte Placeables, falls diese nicht sofort zur XML hinzugefügt werden.

## Fehler

- **Fixed** Wenn das Toolfenster geöffnet und wieder geschlossen wird, wird es jedes Mal etwas grösser. Nach meinem Test genau um 59 Pixel.
  Getestet: Die Höhe in `C:\Users\MoriMa\AppData\Local\GIANTS Editor 64bit 10.0.13\modPlaceableToolkit.xml` wurde auf 1100 gesetzt. Danach wurde das Fenster geöffnet und wieder geschlossen; der Wert lag anschliessend bei 1159.

## Dateien

- **Fixed** Alle Lua-Hilfsmodule für eine bessere Übersicht in einen Unterordner neben dem Hauptskript `ModPlaceableToolkit.lua` verschieben.

## Später

- Wenn im Tree ein Placeable ausgewählt wird, links die Details zu den Benutzerattributen anzeigen. Damit könnte zum Beispiel das `customImage` über einen Öffnen-Dialog hinzugefügt werden.
