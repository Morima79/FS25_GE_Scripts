# Verbesserungsvorschläge für das ModPlaceableToolkit

## GUI

- **Fixed** Labels für die Pfad-Textfelder hinzufügen.
- **Fixed** Oberhalb der Liste und des Trees Labels mit der Anzahl der Einträge hinzufügen.
- **Fixed** Die Statusfarben sind zu grell und sollten heller eingestellt werden.
- **Fixed** Die Buttons besser gruppieren und benennen, zum Beispiel alle Buttons, die nur auf markierte Einträge angewendet werden, in einer Gruppe zusammenfassen.
- **Fixed** Das Aktualisieren beziehungsweise Neuladen der XML und der Vorschau zusammenfassen.
- **Fixed** Zwei getrennte Buttons zum Hinzufügen referenzierter oder importierter Preplaceables ergänzen, wie es das originale GIANTS Toolkit macht. Zuvor soll eine Meldung bestätigen lassen, ob das Placeable wirklich unter dem aktuell ausgewählten Scenegraph-Node erstellt werden soll.
- **Fixed** In der Toolbar einen Button `Import Savegame` ergänzen. Dabei werden alle Placeables übernommen, deren `uniqueId` in der Map-`placeables.xml` noch fehlt. `Browse XML` bleibt als separate Aktion erhalten. Savegame-Attribute werden rekursiv gefiltert, fehlende Dependencies ergänzt und der Bestätigungsdialog unterscheidet Map-, Map-only-, Savegame- und Import-Einträge.
- **Fixed** Einen Button zum sicheren Löschen des ausgewählten Placeables ergänzen. Vor dem Entfernen aus XML und Vorschau erfolgen eine Bestätigung, ein Backup, eine Konfliktprüfung und eine vollständige Nachverifikation. Bei Preplaced-Placeables wird zusätzlich der reale Scenegraph-Node gelöscht.
- **Fixed** Einen Button zum Hinzufügen von Mod-Placeables durch Auswahl einer XML-Datei aus den extrahierten Mods ergänzen.
- **Fixed** Die Toolbar mit den Buttons vertikal am linken Rand statt oben anordnen.
- **Fixed** Die Buttons eventuell durch Farben besser erkennbar machen oder farblich gruppieren.
- **Fixed** Fence-Einträge im Tree kompakt mit `[FENCE]` und einer eigenen blauen Zeilenfarbe kennzeichnen.
- **Fixed** Im Tree bei jedem Eintrag die Nummer aus der `placeable:N`-Kennung des Logs dreistellig mit führenden Nullen anzeigen, zum Beispiel `[003]`.
- **Fixed** Fence-Segmente im 3D-Ansichtsfenster mit eigenen cyan-blauen Boxen hervorheben. Der zugehörige Fence-Node soll im Scenegraph weiterhin normal ausgewählt werden.
- **Fixed** Einen Sources-Eintrag `Fences` ergänzen, der normale Zäune und Stallzäune gemeinsam filtert.
- **Fixed** Die platzraubende `uniqueId` aus den Tree-Zeilen entfernen. Fehlende Namen über den ModDesc-Titel und zuletzt über den Dateistamm der Placeable-XML ergänzen; fehlende XML-Pfade von zugeordneten Preplaced-Scenegraph-Nodes übernehmen.

### Placeable Tree

- **Fixed** Stall-Zäune als Subnode vom Stall-Placeable einordnen.
- **Fixed** Die Steuerpunkte als Subnodes des Zauns einordnen.
- **Fixed** Dasselbe für die anderen Zäune umsetzen, nur dass diese keinem Placeable untergeordnet sind.

Beispiel:

```text
Stall
  |- Zaun
    |- startpunkt
    |- Steuerpunkt001
    |- steuerbunkt002
    |- ...
    |-Endpunkt
```

Normaler Zaun

```text
Zaun
  |- startpunkt
  |- Steuerpunkt001
  |- steuerbunkt002
  |- ...
  |-Endpunkt
```

### Temporären Scenegraph

- **Fixed** Zäune im temporären Scenegraph unter einer eigenen Gruppe `Fences` neben `Basegame`, `Map` und `Mods` gruppieren.

## Workflow

- **Fixed** Ein zusätzliches Benutzerattribut für `<customImage filename="..." />` hinzufügen.
- **Fixed** Eine fehlende `uniqueId` ist eigentlich kein Fehler. Wenn die Karte im Spiel zum ersten Mal gespeichert wird, werden fehlende `uniqueId`s automatisch ergänzt. Bei der Validierung sollte gefragt werden, ob fehlende `uniqueId`s ergänzt werden sollen. Optional könnte dies bereits beim Laden geschehen oder über einen neuen Button zum Ergänzen fehlender `uniqueId`s.
- **Fixed** `newFence`-Zäune laden und als temporäre Vorschau anzeigen.
- **Fixed** Die Zäune der preplaced Basegame-Ställe laden und als getrennte temporäre Vorschau anzeigen.
- **Fixed** Das Verschieben eines kompletten Zauns ermöglichen und die entsprechend verschobenen `start`-/`end`-Koordinaten aller Segmente sicher in die `placeables.xml` zurückschreiben.
- **Fixed** `RiceField`-Vorschauen anhand ihrer Weltkoordinaten korrekt positionieren, jede Feldkontur auf ihrem `worldHeight` darstellen und pro `field`-Block eine Pumpen-I3D am Mittelpunkt der jeweiligen ersten Feldkante laden.
- **Fixed** Nachträglich geänderte Placeable-Transforms und Fencepoints werden beim Schliessen erkannt und gemeinsam zum direkten Speichern in die `placeables.xml` angeboten.
- **Fixed** Da ständig Backups der XML erstellt werden, werden pro gewähltem Backup-Ordner automatisch genau die zehn neuesten eindeutigen Toolkit-Backups behalten. Nur die darüber hinausgehenden ältesten Dateien werden gelöscht; das neue Backup bleibt geschützt.
- **Fixed** Schreibende Smoke-Tests verwenden eigene temporäre Backup-Ordner und verändern die zehn Benutzer-Backups nicht.
- **Fixed** `Update Dependencies` entfernt ungenutzte und doppelte Dependencies und ergänzt weiterhin fehlende Einträge.
- **Fixed** Erfolgreiches Hinzufügen, Importieren und Löschen schreibt neben der Statuszeile nur eine detaillierte Konsolenmeldung.
- **Fixed** Nach dem Löschen eines Mod-Placeables werden die Dependencies abgeglichen und nicht mehr benötigte Mod-Einträge entfernt.
- **Fixed** Echte Aktionsfehler verwenden eine zentrale Ausgabe für Statuszeile und `printError`; erwartete Benutzerzustände bleiben normale Statusmeldungen und bereits geloggte Unterfunktionen erzeugen keine zusätzliche normale Konsolenzeile.
- **Fixed** Beim ersten bewussten Transform-Speichern werden alle gültigen XML-Einträge wie im Spiel formatiert: Positionen mit drei und Rotationen mit zwei Dezimalstellen. Die Änderungszählung enthält nur fachlich geänderte Transforms und identische Folgesynchronisationen schreiben nichts erneut.
- **Fixed** Zaun segment Validierung einführen, prüfen ob innere Segmente gleiche end und startpunkte haben.
- **Fixed** Nach dem Laden eines Objekts `aiSpline`, `pipeEffect` und `pipeEffectSmoke`, falls vorhanden, rekursiv auf unsichtbar setzen, auch bei Preplaced-Placeables.

### **Fixed** i3d aus dynamicallyLoadedParts laden

- im dem Objekt xml (fileName) prüfen ob `dynamicallyLoadedParts` vorhanden ist
- wenn ja die enthaltenen `dynamicallyLoadedPart` lesen und die i3d pfade korrekt auflösen
- i3d in den temporären Transformgroup laden, dazu eine neue hauptgruppe `dynamicallyLoadedPart` anlegen/verwenden.
- Diese werden nur zum visualisieren verwendet und werden auch nicht benötigt um etwas zu bearbeiten.
- Beispiel: `E:\Steam\steamapps\common\Farming Simulator 25\data\placeables\mapEU\brandless\buildings\farmBuildings\farmBuilding01\farmBuilding01Preplaced.xml`
- Bei Fehler wird die i3d nicht geladen und nur eine Warnung in die Konsole geschrieben und mit dem nächsten Eintrag weitergefahren.

## Zaunpunkte verschieben

- **Fixed** Aus zusammenhängenden Segmenten logische Steuerpunkte erzeugen. Ein innerer Punkt entspricht gleichzeitig `end` des vorherigen und `start` des nächsten Segments.
- **Fixed** Steuerpunkte mit sichtbarer Pole-Geometrie direkt unter dem Zaun ablegen und eindeutig als `fencePoint_###_joint` beziehungsweise bei Toranschlüssen als `gatePoint_###_*` benennen.
- **Fixed** Bei Stallzäunen bleiben reine Start-, End- und unterbrochene Punkte sowie der interne Preview-Root gesperrt. Die Stallzaun-Vorschau liegt direkt unter dem Stallobjekt, sodass dessen Gesamttransform Stall und Zaun gemeinsam verschiebt oder dreht. Gates verwenden bei normalen Zäunen und Stallzäunen denselben auswählbaren starren `gate_###`-Transform für Geometrie und beide Endpunkte; Verschieben und Y-Drehen erhalten die feste Torbreite.
- **Fixed** Mehrere verschobene Steuerpunkte gemeinsam übernehmen, beide betroffenen Segmentkoordinaten aktualisieren und nur die Zaungeometrie neu aufbauen. Auswahl und Steuerpunkte bleiben dabei erhalten.
- **Fixed** Die Vorschau optional über `Update Fence Preview` aktualisieren. Beim Speichern werden noch nicht übernommene Bewegungen automatisch verarbeitet.
- **Fixed** Verschobene Punkte aus mehreren Zäunen auswahlunabhängig und sicher in die `placeables.xml` zurückschreiben: Placeable und Segment-IDs sowie Originalwerte vor und nach dem Backup prüfen, alle betroffenen Koordinaten gemeinsam speichern und das Ergebnis erneut aus der Datei verifizieren.
- **Fixed** Pfosten und Panelenden beim Aufbau der Vorschau einzeln an der Terrainhöhe ausrichten. Gates bleiben breitenstabile starre Einheiten und werden am Terrain ihres Startpunkts verankert. XML- und Steuerpunktkoordinaten werden dadurch nicht verändert.

## Fehler

- **Fixed** Wenn das Toolfenster geöffnet und wieder geschlossen wird, wird es jedes Mal etwas grösser. Nach meinem Test genau um 59 Pixel.
  Getestet: Die Höhe in `C:\Users\MoriMa\AppData\Local\GIANTS Editor 64bit 10.0.13\modPlaceableToolkit.xml` wurde auf 1100 gesetzt. Danach wurde das Fenster geöffnet und wieder geschlossen; der Wert lag anschliessend bei 1159.

- **Fixed** Es dürfen keine Position und Rotation gespeichert werden, wenn ein Preplaced-Objekt ausgewählt ist (`Save Selected Changes`). `boughtWithFarmlandOverwrite` wird dabei weiterhin aktualisiert.
- **Fixed** Beim Hinzufügen eines Preplaced-Placeables wird `boughtWithFarmlandOverwrite` in die Map-`placeables.xml` geschrieben.
- **Fixed** `Clear All Previews` erkennt ungespeicherte Transform- und Fencepoint-Änderungen, übernimmt rohe Fencepoint-Bewegungen beim Speichern automatisch und verlangt vor dem Verwerfen eine zweite Bestätigung.
- **Fixed** `Reload XML Data` baut Previews nach externen XML-Änderungen mit pausierter Auswahl neu auf und stellt eine weiterhin gültige Auswahl erst nach dem vollständigen Laden wieder her.
- **Fixed** `Save All Changes` speichert Placeable-Transforms und verschobene Punkte aus mehreren Zäunen gemeinsam, auch wenn kein Zaunpunkt ausgewählt ist.
- **Fixed** `boughtWithFarmlandOverwrite` ist wie `canBeDeletedOverwrite` optional. Ohne vorhandenen XML-Wert wird kein Benutzerattribut und kein Standardwert erzeugt; ein ausdrücklich vorhandenes `false` oder `true` bleibt erhalten.
- **Fixed** Nicht optionale Boolean-Attribute werden beim Speichern aus der Map-`placeables.xml` entfernt, wenn sie `false` sind. Die optionalen Attribute `boughtWithFarmlandOverwrite` und `canBeDeletedOverwrite` bewahren dagegen ein ausdrücklich gesetztes `false`.
- **Fixed** Beim Hinzufügen eines Preplaced-Objekts wird geprüft, dass der ausgewählte Node weder innerhalb des temporären Toolkit-Trees noch innerhalb eines bestehenden Preplaced-Nodes liegt.
- **Fixed** Die nicht optionalen XML-relevanten Benutzerattribute von temporären Mod-Placeables werden konsequent mit typisierten Standardwerten erstellt; optionale Boolean-Attribute werden nur bei vorhandenen XML-Werten ergänzt.

- **Fixed** Die Validierung gleicht ab, ob jedes Preplaced-Objekt aus dem Scenegraph in der Map-`placeables.xml` vorhanden ist. Fehlt der XML-Eintrag, bietet eine Abfrage an, ihn aus den Benutzerattributen zu rekonstruieren; wird dies abgelehnt, wird das Objekt aus dem Scenegraph gelöscht. Bei einem Preplaced-XML-Eintrag ohne Scenegraph-Objekt kann das Objekt wegen fehlender Geometrie-, Positions- und Rotationsdaten nicht rekonstruiert werden. Die Validierung bietet deshalb nur das gesicherte Löschen des XML-Eintrags an.
- **Fixed** Vor dem Import wird geprüft, ob `uniqueId`s fehlen. In diesem Fall wird der Import mit dem Hinweis abgebrochen, dass zuerst die fehlenden IDs ergänzt und danach ein neuer Spielstand angelegt werden muss.
- **Fixed** Vor dem Import wird zusätzlich validiert, ob die `isPreplaced`-XML-Einträge und die Preplaced-Objekte im Scenegraph über ihre vollständige `uniqueId` synchron sind. Fehlende Gegenstücke, fehlende Scenegraph-IDs und doppelte Scenegraph-IDs sperren den Import.
- Neuer Zaunpunkt einfügen indem ein Segment eingefügt wird. Beim markierten Joint Punkt wird ein neues segment zwischen dem segment mit dem übereinstimmenden end- und start-Punkt eingefügt. Prüfen ob die Mitte des segments ausgerechnet werden kann, damit der neue Punkt in der Mitte des nachfolgenden segments erscheint.

## uniqueId-Handling

- **Fixed** Beim Konvertieren wird bei generierten `placeable<Hash>`-IDs nur das Präfix an das von `Add Placeable` verwendete `preplaced_<Name>_0<Hash>`-Schema angepasst. Der abschliessende 32-stellige Hash bleibt erhalten; benutzerdefinierte IDs ohne dieses Schema bleiben unverändert.
- **Fixed** `Import Savegame` vergleicht generierte IDs mit `placeable...`- beziehungsweise `preplaced_...`-Präfix über ihren abschliessenden 32-stelligen Hash. Dies schliesst auch benannte Varianten wie `placeable_<Name>_0<Hash>` ein. Benutzerdefinierte IDs ohne diese Präfixe werden weiterhin vollständig verglichen. Mehrdeutige Hashes innerhalb einer Datei markieren beide Cache-Einträge als Fehler und sperren Konvertierung beziehungsweise Import bereits nach `Reload XML Data`. Die Prüfung der drei FS25-Basegame-Maps und von Testkarte A ergab bei `314` generierten IDs keine Kollision innerhalb einer Map.

## Dateien

- **Fixed** Alle Lua-Hilfsmodule für eine bessere Übersicht in einen Unterordner neben dem Hauptskript `ModPlaceableToolkit.lua` verschieben.

## Usability

- **Fixed** Normale Zaun-Einträge und vollständige `[STALL]`-Nodes mit Stallzaun im Toolkit-Tree initial zugeklappt laden, damit grosse Maps nicht durch alle sichtbaren Fencepoints aufgebläht werden.
- **Fixed** Sämtliche Einstellungen einschliesslich Fensterposition/-grösse, Dialogposition sowie `Jump to` pro Map speichern. Die Zuordnung erfolgt über den vollständigen Map-I3D-Pfad und zusätzlich über `modDesc.maps.map#id`, damit ein verschobenes Map-Verzeichnis sein Profil behält. Parallele GE-Instanzen führen den aktuellen Profilbestand vor dem Schreiben zusammen.
- **Fixed** Neu aufgebaute temporäre Vorschauen gruppieren ihre Benutzerattribute für die alphabetische GE-Anzeige mit `mpt01_*` für editierbare Metadaten, `mpt02_*` für Identität und Zuordnung sowie `mpt99_*` für Herkunft. Bei echten Preplaced-Nodes bleiben GIANTS-Attribute ohne Präfix.
- **Fixed** Die Auswahl wird für Placeables, Fencepoints und Preplaced-Parent-Gruppen bidirektional zwischen Toolkit-Tree und Scenegraph synchronisiert und nach jedem Tree-Refresh wiederhergestellt.
- **Fixed** Reine Erfolgs- und Ergebnisfenster wurden entfernt; Statuszeile und Konsole übernehmen die Ausgabe. Sicherheitsbestätigungen einschliesslich der Parent-Bestätigung für Preplaced-Placeables sowie echte Fehlerdialoge bleiben erhalten.
- **Fixed** Informations-, Fehler- und Ja/Nein-Dialoge verwenden eine gemeinsame Toolkit-Darstellung mit einheitlicher Innenbreite und kontrolliertem Umbruch für lange Texte, Pfade und `uniqueId`s. Sie werden über dem aktuellen Toolkit-Fenster zentriert; ein manuell veränderter relativer Versatz wird gemeinsam gespeichert, während die Grösse weiterhin zum Inhalt passt. Ein separates GE-Testskript zeigt unterschiedliche Dialoggrössen nacheinander zur visuellen Kontrolle.
- **Fixed** Temporäre Scenegraph-Nodes verwenden den kompakten Placeable-Namen aus dem Toolkit, ohne Statusangabe und Dateipfad.
- **Fixed** Der Toolkit-Baum behält die gleiche Reihenfolge wie die XML-Einträge bei.
- **Fixed** Preplaced-Objekte werden im Toolkit-Tree unter ihrer übergeordneten Scenegraph-Transformgroup gruppiert.
- Separates Speichern der zuletzt verwendeten Pfade:
  - **Fixed** Für `Add Mod Placeable`
  - **Fixed** Für `Add Placeable (Reference)` und `Add Placeable (Import)`
  - **Fixed** Für `Browse XML`
  - **Fixed** Für Import Savegame Placeables aus der Savegame-`placeables.xml`
- **Fixed** Zusätzliche Pfadangabe oben im Fenster hinzufügen, um bestimmen zu können, wo die Backups gespeichert werden sollen.
- **Fixed** Ist beim Hinzufügen eines Preplaced-Placeables ein bestehendes Preplaced-Objekt oder ein untergeordneter Node ausgewählt, automatisch dessen Parent selektieren und im Bestätigungsdialog melden.

## Später

- Wenn im Tree ein Placeable ausgewählt wird, rechts die Details zu den Benutzerattributen anzeigen. Damit könnte zum Beispiel das `customImage` über einen Öffnen-Dialog hinzugefügt werden.
- Gruppierung im Toolkit-Tree über spezielle XML-Kommentare wie `<!-- g:Farm North -->` prüfen. GIANTS unterstützt das Schreiben mit `addXMLComment`; direktes Lesen, die genaue Einfügeposition und der Erhalt bei einem XML-Roundtrip müssen vor einer Umsetzung im GE validiert werden.

## Optimierungen aus der Codekontrolle vom 2026-07-30

### Priorität A

- **Fixed** `Save All Changes` als eine XML-Transaktion ausführen: XML einmal laden, alle Placeable-Änderungen anwenden, einmal speichern und danach vollständig verifizieren. Der frühere Pfad öffnete, durchsuchte, normalisierte und speicherte dieselbe Datei pro geändertem Placeable erneut.
- **Fixed** Für fehlgeschlagene Mehrfachänderungen einen automatischen Rollback aus dem bereits erzeugten Backup vorsehen. Dadurch bleibt die XML auch dann atomar, wenn eine spätere Einzeländerung fehlschlägt.

### Priorität B

- **Fixed** Die Placeables-Schreiblogik aus `ModPlaceableToolkit.lua` in das eigene Modul `MPTXmlTransaction.lua` ausgelagert. Das Hauptskript koordiniert UI, Preview-Lifecycle und die fachlichen Speicheraktionen.
- **Fixed** Gemeinsame Snapshot-, Backup-, Restore- und Nachverifikationslogik der Creator-, Savegame-Import- und Delete-Module zentralisiert. Die fachlichen Prüfregeln der einzelnen Aktionen bleiben getrennt.
- **Fixed** Die wiederholten lokalen `isBlank`-Helfer und identischen Zustandsinitialisierungen von `new()` und `newHeadless()` zentral zusammengefasst.

### Priorität C

- **Fixed** `FeatureTransferAnalysis.md` und `ImplementationPlan.md` ausdrücklich als historische Entscheidungs- beziehungsweise Planungsgrundlage kennzeichnen. Aktueller Funktions- und Teststatus bleibt ausschliesslich im Statusbericht und in der manuellen Checkliste.
- **Fixed** Einen automatisierten statischen Referenzcheck für öffentliche Toolkit-Funktionen ergänzen. Dynamische UI-Callbacks und GE-Hooks müssen dabei über eine explizite Allowlist geschützt bleiben.
