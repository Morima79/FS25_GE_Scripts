# Verbesserungsvorschläge für das ModPlacableToolkit

## GUI

- Labels für die Pfad Textboxen
- Bei der Liste und dem Tree oben labels hinzufügen mit der Anzahl der Einträgen
- Statusfarben sind zu grell, sollten heller eingestellt werden.
- Buttons besser Gruppieren und benennen, z.B. Alle Buttons in einer gruppe, die nur auf markierte einträge angewendet werden. Aktualisieren/Neuladen der xml und der Vorschau zusammen.
- Zusätzlicher Button zum hinzufügen von Preplaceables, wie es das original Giants-toolkit macht, hinzufügen, nur mit einer vorabmeldung ob das Placcable wirklich unter der gerade ausgewählten transformgroup erstellt werden soll.  
Diese Buttons am unteren Rand einfügen
- Button Open Xml durch import Savegame Placeable XML ersetzen. übernimmt alle placeables die in der map placeable noch fehlen.
- Button zum hinzufügen von mod Placeables durch auswählen einer xml aus den extrahierten mods.
- Eventuell die Toolbar mit den Buttons anstatt oben, am linken rand vertikal anordnen.
- Button eventuell durch farben besser erkennbar machen, oder mit farben gruppieren.

## Workflow

- Zusätzliches benutzerattribut Hinzufügen für das `<customImage filename="..." />`
- Fehlende `uniqueId` ist eigentlich kein Fehler. Wenn die Karte im Spiel das erste mal gespeichert wird, werden die fehlenden `uniqueId` automatisch ergänzt. Bei der validierung sollte gfragt werden ob fehlende `uniqueId` ergänzt werden sollen. optional eventuell schon beim laden. Oder ein neuer Button um fehlende `uniqueId` zu ergänzen.
- Laden und anzeigen der Zäune ist für mich wichtig, wird in die erste Version aufgenommen
- Zusätzlich herausfinden ob die Zäune der Preplaced Basegame Ställen auch geladen werden können.
- Herausfinden ob das RiceField korrekt positioniert werden kann.
- kann man ermitteln ob sich die position eines placebles geändert hat, damit beim schlissen des fensters ein meldung angezeigt wird ob man jetzt die postionen ins xml übernehmen möchte. das gleiche gilt für hinzugefügte placables, falls diese nicht sofort im xml hinzugefügt werden.

## Fehler

- **Fixed** Wenn das Toolfenster geöffnet wird und wieder geschlossen, wird es jedesmal etwas grösser. Nach meinem test genau um 59 pixel.  
Getestet: Einstellung der höhe im `C:\Users\MoriMa\AppData\Local\GIANTS Editor 64bit 10.0.13\modPlaceableToolkit.xml` auf 1100 gesetzt, danach fenster geöffnet und wieder geschlossen, wert ist jetzt 1159.

## Dateien

- Alle Lua Module in einen Ordner Verschieben für eine bessere übersicht.

## Später

- Wenn im Tree ein placable ausgewählt wird links die details zu den benutzerattributen anzeigen. Damit z.B. das customimage über einen öffnen dialog hinzugefügt werden kann.
