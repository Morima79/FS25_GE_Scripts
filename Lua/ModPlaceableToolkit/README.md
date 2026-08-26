# Erweiterung des Standard Placeable Toolkit

Dieses Skript erweitert das **GIANTS Placeable Toolkit** im **GIANTS Editor (FS25)**. Es lädt Mod-Placeables, Zäune, RiceFields und echte Preplaced-Placeables in eine zentrale Arbeitsansicht und synchronisiert freigegebene Änderungen sicher mit der **Map-`placeables.xml`**.

Der Fokus liegt auf einem stabilen, "mapperfreundlichen" Workflow:

- Referenz-Objekte landen unter `ModPlaceableToolkit_Temporary/Mods/<ModName>`
- Einträge in `placeables.xml` werden über `uniqueId` wiedergefunden
- Bei bestehenden Einträgen werden nur zugeordnete Transforms und editierbare Metadaten geändert; unbekannte Attribute und Sub-Tags bleiben unangetastet

---

## Ziele

- Mod-Placeable-XML auswählen und automatisch:
  - Wrapper-Node erstellen und die korrekte I3D **als Referenz** laden
  - Benutzerattribute setzen (für spätere Updates)
  - Eintrag in der Map-`placeables.xml` anlegen
- Position, Rotation, editierbare Metadaten und Zaunpunkte kontrolliert in `placeables.xml` aktualisieren
- Einstellung für das Verzeichnis mit entpackten Mods (`modExtractFolder`)
- Erforderliche Dependencies in der `modDesc.xml` prüfen und abgleichen

---

## Voraussetzungen

- Farming Simulator 25 + GIANTS Editor (passende Version)
- Empfehlung: Versionsverwaltung (Git) oder mindestens Backups der `placeables.xml`

---

## Installation

1. Den vollständigen Ordner `ModPlaceableToolkit` in den Editor-Scripts-Ordner übernehmen. `ModPlaceableToolkit.lua` und der Unterordner `MPTModules` müssen ihre relative Struktur behalten.
2. Im GIANTS Editor das Toolkit öffnen und die Pfade in der Oberfläche für die aktuelle Map einmalig setzen.

Die Einstellungen werden automatisch als `modPlaceableToolkit.xml` im AppData-Verzeichnis der verwendeten GIANTS-Editor-Version gespeichert.
Sämtliche Einstellungen werden darin pro Map getrennt geführt, einschliesslich Fensterposition und -grösse, Dialogposition, aktivem Toolbar-Reiter sowie `Jump to` und dessen Fencepoint-Schalter. Das Toolkit ordnet ein Profil zuerst über den normalisierten vollständigen Map-I3D-Pfad und bei einem verschobenen Map-Verzeichnis zusätzlich über `modDesc.maps.map#id` zu. Bisherige globale Werte werden nicht übernommen. Jede Map beginnt deshalb einmalig mit ihren Standardwerten und stellt danach beim Wechsel ihre eigenen Werte wieder her. Vor jedem Speichern wird der aktuelle Profilbestand erneut eingelesen, damit parallel laufende GE-Instanzen die Profile anderer Maps erhalten.

---

## Einstellungen (Settings XML)

Typische relevante Keys:

- `placeablesConfigFilename`  
  Pfad zur **Map/Config `placeables.xml`** (nicht Savegame).
- `modExtractFolder`  
  **Wichtig:** Root-Ordner, in dem Mods **entpackt** liegen sollen, Struktur:

  ```txt
  <modExtractFolder>/<ModName>/.../placeable.xml
  ```

  Beispiel:

  ```txt
  D:/FS25/ModDevelopment/ExtractedMods/FS25_MachineBarn/machineBarn.xml
  ```

  In der UI wird dieser Ordner als **Extracted Mod Folder** bezeichnet. `Select Mod Folder` erwartet den gemeinsamen Ordner, der die einzelnen entpackten Mod-Ordner enthält, nicht den Ordner eines einzelnen Mods. Nach der Auswahl zeigen Status und Konsole einen tatsächlichen Mod-Unterordner als Beispiel.

- `backupFolder`
  Zielordner für die automatisch erstellten `placeables_bak_*.xml`. Bleibt der
  Wert leer, wird das Verzeichnis der aktiven Map-`placeables.xml` verwendet.

Die Map-Werte werden unter `maps.map` zusammen mit `map#id` und dem normalisierten vollständigen Pfad der jeweiligen Map-I3D gespeichert. Dazu gehören `modExtractFolder`, `placeablesConfigFilename`, `backupFolder`, die zuletzt verwendeten Verzeichnisse aller XML-Auswahldialoge, `modDescFilename`, `autoJump`, `autoJumpFencePoints`, `toolbarTab`, Dialogposition und Fenstergeometrie. Dialogposition und Fenstergeometrie werden kompakt als Attribute ihrer jeweiligen Elemente geschrieben. Das Testskript arbeitet während seines gesamten Laufs mit einer kopierten temporären Settings-Datei und verändert diese echten Mapprofile nicht.
- `autoJump`
  Ist die Checkbox `Jump to` aktiv, rahmt die Kamera den im Toolkit gewählten
  Scenegraph-Node automatisch ein. Beim Aktivieren springt sie sofort zur
  aktuellen Auswahl. Die Scenegraph-Auswahl selbst ist davon unabhängig.
- `autoJumpFencePoints`
  Die Checkbox `Jump Fence Points` kann Kamerasprünge für Fencepoints, Gates und Zaunzüge
  gemeinsam deaktivieren, ohne `Jump to` für Placeables und Parent-Gruppen
  auszuschalten.
- `toolbarTab`
  Speichert pro Map den zuletzt gewählten horizontalen Toolbar-Reiter `placeables`,
  `fence` oder `advanced`.
- `lastPlaceableConfig`
  Eigenes zuletzt verwendetes Verzeichnis für `Browse XML`.
- `lastSavegamePlaceablesConfig`
  Eigenes zuletzt verwendetes Verzeichnis für den Savegame-Import.

---

## Workflow: Entpackten Mod verwenden und XML auswählen

1. Den bereits entpackten Mod unter folgender Struktur bereitstellen:

   ```txt
   <modExtractFolder>/<ModName>/
   ```

2. Im Toolkit: **Add Mod Placeable**
   → Du wählst die gewünschte Placeable-XML aus dem entpackten Mod.
3. Das Tool erzeugt:
   - einen neuen Eintrag in der aktiven Map-`placeables.xml` mit vorherigem Backup,
   - temporären Root `ModPlaceableToolkit_Temporary`, falls noch nicht vorhanden
   - Wrapper-Node `mptPreview_<name>` mit I3D-Referenz
   - Benutzerattribute am Wrapper:
     - `mpt01_*`: editierbare XML-Metadaten
     - `mpt02_*`: Identität und XML-Zuordnung
     - `mpt99_*`: Herkunft und Quelldateien
     - zusätzliche interne Zustandsattribute wie `mptTemporary` und `mptPreviewOnly`
4. Im GIANTS Editor ausrichten (verschieben/rotieren).
5. **Save Selected Changes** für den gewählten Eintrag oder **Save All Changes** für alle erkannten Änderungen ausführen.
   → schreibt freigegebene Transform-, Metadaten- und Fencepoint-Änderungen nach einem Backup in die Map-`placeables.xml`.

---

## Workflow: Preplaced-Placeable erstellen

1. Im Scenegraph genau den Parent-Node auswählen, unter dem das neue Placeable erstellt werden soll.
2. **Add Placeable (Reference)** oder **Add Placeable (Import)** anklicken.
3. Den ausgewählten Scenegraph-Parent in der Sicherheitsabfrage bestätigen.
4. Eine Placeable-XML aus der aktuellen Map oder dem Basegame auswählen.

`Reference` lädt die I3D mit `createI3DReference`; `Import` übernimmt die Geometrie mit `loadSharedI3DFile` vollständig in die Map. Beide Aktionen erstellen ein echtes `preplaced_*`-Objekt mit `Placeable.onCreate`, einer eindeutigen ID und `boughtWithFarmlandOverwrite="true"`. Der zugehörige `isPreplaced`-Eintrag wird nach einem Backup sofort mit `boughtWithFarmlandOverwrite="true"` in `placeables.xml` ergänzt. Anschliessend werden Cache und Toolkit-Tree aktualisiert und das neue Placeable ausgewählt. Ist bereits ein Preplaced-Objekt oder eines seiner Kinder ausgewählt, verwendet das Toolkit automatisch dessen direkten Parent, selektiert ihn im Scenegraph und weist dies im Parent-Bestätigungsdialog aus. Erfolgreiche Aktionen werden in Statuszeile und Konsole gemeldet. Die Mod-XML-Auswahl startet den Vorgang ohne zweite Bestätigung; die Parent-Bestätigung für Referenz/Import und Fehlerdialoge bleiben sichtbar. Schlägt der XML-Schreibvorgang fehl, wird der neue Scenegraph-Node wieder entfernt.

## Workflow: Vorhandenes Placeable konvertieren

1. Ein einfaches Basegame- oder Map-Placeable im Toolkit auswählen.
2. Optional dessen geladene Vorschau positionieren und um die gewünschte Achse drehen.
3. **Convert Placeable** anklicken und die Sicherheitsabfrage bestätigen.
4. Die Map speichern, damit das neue echte Preplaced-Objekt in der I3D erhalten bleibt.

Die Konvertierung erstellt bei Bedarf die Transform Group `preplacedPlaceables`, legt darin ein referenziertes `preplaced_*`-Objekt an und übernimmt den aktuellen Preview-Transform. Ohne geladene Vorschau wird der Transform aus `placeables.xml` verwendet. Am bestehenden XML-Eintrag werden nach einem Backup atomar `modName`, `filename`, `position` und `rotation` entfernt sowie `isPreplaced="true"` und bei Bedarf eine `uniqueId` ergänzt. Eine generierte `placeable<Hash>`-ID erhält dabei das gleiche sprechende Präfix wie ein über `Add Placeable` erstelltes Objekt, während der abschliessende 32-stellige Hash als stabile Identität erhalten bleibt. Benutzerdefinierte IDs ausserhalb dieses Schemas bleiben unverändert. Unterstützte Metadaten, vorhandene Sub-Elemente und sonstige unbekannte Attribute bleiben erhalten. Basegame- und Map-Ställe mit `husbandryFence` sind zulässig; ihr Stallzaun bleibt als Konfiguration im XML-Eintrag erhalten und wird nach der Konvertierung gezielt unter dem neuen Preplaced-Stall nachgeladen. Normale Zäune, Reisfelder und sämtliche Mod-Placeables werden weiterhin nicht konvertiert.

---

## Verhalten beim Schreiben der `placeables.xml`

`Insert New Fence` in der Gruppe `Fence Editing` öffnet einen Fence-Katalog für Basegame-, Map- und extrahierte Mod-Zäune. Jede Zeile zeigt Herkunft, lokalisierten Anzeigenamen und den kurzen XML-Dateinamen; beim Wechsel verwendet der Dialog dieselbe native PNG-/DDS-Storebildvorschau wie der Gate-Katalog. Erst nach der Auswahl erstellt der bestehende atomare Creator-Pfad ein eigenständiges Fence-Placeable mit genau einem 2 m langen Standardsegment am Kamera-/Terrain-Spawnpunkt. Backup, Konfliktschutz, `uniqueId`, Dependency-Abgleich, Vorschau-Neuaufbau sowie Auswahl in Toolkit-Tree und Scenegraph entsprechen den bestehenden Creator-Aktionen. `Cancel` und das Schliessen des Dialogs lassen XML und Vorschauen unverändert. `Insert New Fence Section` bleibt davon getrennt und ergänzt weiterhin nur den bereits ausgewählten normalen Zaun.

- Das Tool verwendet `XMLFile.load(...):save()` (GIANTS-Standardmechanismus).
- Kommentare bleiben in der Praxis erhalten; **Leerzeilen/Formatierung** können sich ändern.
- **Attribut-Reihenfolge:** Damit die Ausgabe stabil bleibt, werden Attribute beim Erstellen **explizit in fester Reihenfolge gesetzt** (kein `pairs(attrs)`).
- Bei bereits existierendem Eintrag (gleiche `uniqueId`) werden Transform und editierbare Metadaten abgeglichen. Nicht zugeordnete Attribute und Sub-Tags bleiben erhalten.
- Gespeicherte Positionen verwenden wie das Spiel drei Dezimalstellen, Rotationen zwei Dezimalstellen.
- XML-relevante Scenegraph-Benutzerattribute werden zentral zugeordnet:

  | Scenegraph-Benutzerattribut | `placeables.xml` |
  | --------------------------- | ---------------- |
  | `mpt01_boughtWithFarmlandOverwrite` | `#boughtWithFarmlandOverwrite` |
  | `mpt01_canBeDeletedOverwrite` | `#canBeDeletedOverwrite` |
  | `mpt01_farmId` | `#farmId` |
  | `mpt01_displayName` | `#name` |
  | `mpt01_nameL10nKey` | `#nameL10nKey` |
  | `mpt01_customImageFilename` | `.customImage#filename` |

- `boughtWithFarmlandOverwrite` und `canBeDeletedOverwrite` unterscheiden XML-Abwesenheit, explizites `false` und explizites `true`. Ohne XML-Attribut werden sie beim Laden nicht automatisch am Scenegraph-Node ergänzt. Beim Start und bei `Reload XML Data` ist die XML für diese optionalen Werte massgebend; ein extern entferntes Preplaced-Attribut wird deshalb auch aus dem Scenegraph entfernt. Vorhandene Werte werden von `Save Selected Changes` und `Save All Changes` mitgeschrieben. Der kompakte Attribut-Editor im Reiter `Advanced` wählt eines der beiden Attribute aus, setzt den gewünschten Wert aus der gemeinsamen Checkbox mit `Add / Update Attribute` an Node und XML oder entfernt es mit `Delete Attribute` an beiden Stellen.
- Leere optionale Strings und `farmId=-1` werden nicht in die XML geschrieben; bei leerem `customImageFilename` wird der vollständige `customImage`-Knoten entfernt.
- `mpt02_uniqueId`, `mpt02_runtimeKey` und `mpt02_placeablesXmlIndex` dienen Identität und Zuordnung. `mpt99_modName`, `mpt99_xmlFilename`, `mpt99_modPlaceableXml` und `mpt99_sourceType` beschreiben die Herkunft. Diese Attribute werden nicht als frei editierbare Metadaten zurückgeschrieben.
- Echte `preplaced_*`-Nodes behalten die von GIANTS verwendeten Namen `onCreate`, `xmlFilename`, `uniqueId`, `customImageFilename` und `aiSplines` ohne Toolkit-Präfix. Das ebenfalls unpräfigierte `boughtWithFarmlandOverwrite` wird nur ergänzt, wenn es im zugeordneten XML-Eintrag vorhanden ist.
- Für echte Preplaced-Einträge lässt `Save Selected Changes` Position und Rotation vollständig unverändert. `boughtWithFarmlandOverwrite` und `customImageFilename` werden aus den offiziellen Scenegraph-Benutzerattributen übernommen und mit denselben zentralen XML-Regeln wie bei den übrigen Placeables geschrieben, entfernt und verifiziert. Deren Scenegraph-Transform wird über die Map-I3D verwaltet.
- `Save Selected Changes` verwendet keine Erfolgsfenster. Statuszeile und Konsole nennen die gespeicherten Werte oder melden, dass keine XML-Änderung erforderlich war.
- Jeder schreibende Placeables-Workflow erstellt vor dem ersten XML-Schreibzugriff ein Backup `placeables_bak_<timestamp>.xml`.
- Das Backup-Verzeichnis ist in der dritten Pfadzeile der Oberfläche wählbar. Pro gewähltem Ordner bleiben genau die zehn neuesten Toolkit-Backups erhalten, sobald mindestens zehn vorhanden sind. Nur die darüber hinausgehenden ältesten eindeutigen Dateien werden gelöscht; das neu erstellte Backup bleibt immer geschützt. Fehler beim Aufräumen werden als Warnung protokolliert.
- `Save All Changes` erkennt geänderte Placeable-Transforms, editierbare Metadaten einschliesslich der offiziellen Preplaced-Attribute und verschobene Fencepoints. Preplaced-Metadaten werden ohne Erzeugung oder Änderung von `position` und `rotation` in derselben atomaren XML-Transaktion gespeichert. Fencepoints werden unabhängig von der aktuellen Auswahl automatisch übernommen und gemeinsam mit einem XML-Backup gespeichert.
- Nach dem Verschieben oder der Y-Rotation eines Fencepoints, Gates, Zaunabschnitts oder normalen Fence-Roots erkennt das Toolkit einen stabilen Transformzustand und aktualisiert die sichtbare Geometrie automatisch, ohne XML zu speichern. `Update Fence Preview` bleibt als ausdrücklicher Wiederherstellungs- und Kontrollpfad verfügbar. Nach erfolgreichem Fencepoint-Speichern wird die sichtbare Geometrie ebenfalls aus dem gespeicherten Modell aktualisiert. `Save Selected Changes`, `Save All Changes`, Close und `Clear All Previews` können rohe Fencepoint-Bewegungen direkt übernehmen.
- Ein normaler `newFence` kann über seinen `mptPreview_*`-Root als Ganzes verschoben und um die Y-Achse gedreht werden. Der Transform-Anker dieses vollständigen Fence-Roots liegt am logischen Start der gerichteten Serie, die das erste XML-Segment enthält; ein erst später gespeicherter Vorgänger verschiebt das Gizmo deshalb nicht mehr auf ein inneres Segment oder Gate. Zusätzlich besitzt jeder reziprok eindeutig verbundene `end → start`-Zaunabschnitt einen eigenen `fenceSeries_###`-Root und eine standardmässig eingeklappte Gruppe `Zaunabs. ###` im Toolkit-Tree; geschlossene Serien werden als `Zaunabs. ### (geschlossen)` gekennzeichnet. Der Root liegt am Startpunkt des Abschnitts und ist entlang dessen erstem Segment um Y gedreht, damit das Transform-Gizmo dort mit der passenden Orientierung erscheint. Seine Translation und Y-Rotation wirken nur auf die zugeordneten Segmente; Skalierung sowie X-/Z-Neigung werden zurückgesetzt. Fencepoints bleiben direkt im serienlokalen Transformpfad, damit unveränderte Punkte weder als bewegt gelten noch einen permanenten Transform-Abgleich auslösen. Einzelne Punkte, Zaunabschnitte und ganze Zäune verwenden beim Speichern denselben direkten Pfad: Das Toolkit liest die aktuellen Weltpositionen der erlaubten Start-, Joint-, Gate- und Endpunkt-Nodes und schreibt sie ausschliesslich den zugeordneten Segmentseiten zu. Räumliche `start/start`- und `end/end`-Berührungen, mehrdeutige Verzweigungen und enthaltene Gates bleiben getrennte, unabhängig bewegliche Zaunabschnitte und Kontrollpunkte. Die XML-Reihenfolge und räumliche Nähe allein verschmelzen keine Seiten. Ein im aktuellen Vorgang verschobener Serien-Randpunkt rastet bereits bei der automatischen Vorschauaktualisierung innerhalb von 0,5 m horizontal in X/Z auf genau einen reziprok eindeutigen Gegenpunkt ein; der Höhenunterschied Y wird nicht begrenzt und beim Snap werden alle XYZ-Koordinaten des Zielpunkts übernommen. Nur `end → start` ist zulässig, wobei Start und Ende derselben offenen mehrsegmentigen Serie einen Ring schliessen dürfen. Das gilt auch für ein Gate am Start oder Ende einer echten mehrsegmentigen Serie desselben Fence-Placeables: Beim Einrasten wird die vollständige starre Gate-Einheit translationsgleich verschoben und ihre innere Anschlussseite mitgeführt. Isolierte, überlagerte oder als eigenes Fence-Placeable geladene Gates bleiben ausgeschlossen. XML wird erst durch `Save Selected Changes` oder `Save All Changes` geschrieben; der anschliessende Neuaufbau vereinigt die Serie in Scenegraph und Toolkit-Tree. War einer der verschwindenden Randpunkte ausgewählt, wird seine erhaltene Segmentseite dem neuen gemeinsamen Joint zugeordnet und dieser in beiden Ansichten ausgewählt. Bereits vorhandene kleine Lücken ohne bewegten Randpunkt werden nicht geprüft oder verändert. Vollständige `gate_###`-Einheiten behalten ihren Breiten-, Neigungs- und Skalierungsschutz. Überlagerte Teilstrecken erhalten pro Zaunabschnitt eine rechteckige Farbumrandung ohne Gelb; unterschiedliche Breiten sowie ein kleiner Höhen- und Seitenversatz halten deckungsgleiche Umrandungen sichtbar. Der übergeordnete Fence-Root bewegt weiterhin alle Zaunabschnitte gemeinsam; der Stallzaun folgt zusätzlich seinem Stallgebäude.
- Zwei unmittelbar aufeinanderfolgende Gates desselben Fence-Placeables bleiben Teil derselben gerichteten Zaunserie. Am gemeinsamen XML-Joint besitzt jedes Gate ein eigenes deckungsgleiches, gate-lokales Endpunkt-Handle; dadurch bleiben beide vollständigen `gate_###`-Einheiten separat auswählbar und behalten ihren jeweiligen Partner- und Breitenschutz.
- Der interne Stallzaun-Preview-Root und seine Nicht-Gate-Kontrollpunkte werden für die Scenegraph-Darstellung auf die lokale Terrainhöhe gesetzt. Die unveränderte visuelle Terrainanpassung erzeugt keine XML-Änderung; eine tatsächliche Punkt- oder Stallbewegung wird als Delta zur ursprünglichen XML-Koordinate übernommen. Normale Zäune sowie starre Gate-Einheiten behalten ihren bisherigen Transformpfad.
- Abgelehnte Zaun-Transforms werden unmittelbar auf den letzten gültigen Vorschauzustand zurückgesetzt. Das umfasst gesperrte Stallzaun-Roots und Kontrollpunkte, Gate-Breitenänderungen, verzogene Gate-Endpunkte, Gate- und Zaun-Skalierungen, X-/Z-Neigungen sowie eine unzulässige Ganzzaunbewegung bei ungültiger Segmentkette. Zulässige Translationen und Y-Rotationen bleiben erhalten, wenn nur ein anderer Transformanteil korrigiert werden muss.
- `Insert New Fence Section` hängt an den ausgewählten normalen Zaun einen unabhängigen Zaunabschnitt mit genau einem 2 m langen Standardsegment an. Der Abschnitt entsteht am selben Kamera-/Terrain-Spawnpunkt wie ein neues Placeable und damit an der anvisierten Stelle im sichtbaren Bereich; anschliessend wird der neue `fenceSeries_###`-Root selektiert und kann frei positioniert werden. `Reverse Fence Section` tauscht bei einem eindeutig gerichteten normalen Zaunabschnitt atomar Start und Ende aller zugeordneten Segmente, erhält deren XML-Indizes und Nutzdaten und selektiert den neu aufgebauten Abschnitt erneut. Enthaltene Gates werden dabei mit ihrer Segmentrichtung gedreht; nur unvollständige oder mehrdeutige Abschnitte bleiben geschützt. `Open/Close Fence at Point` teilt einen ausgewählten normalen Joint einer geschlossenen Serie zunächst nur in der Vorschau in ein deckungsgleiches `end` und `start` oder schliesst eine unveränderte temporäre Öffnung wieder ohne XML-Schreibzugriff. Bei einem dauerhaft offenen Abschnitt rastet ein kompatibler Randpunkt bereits in der automatischen Vorschau auf seinen Gegenpunkt ein; der anschliessende Save übernimmt die geschlossene Serie dauerhaft. Gate-Joints und Stallzäune bleiben für das Öffnen geschützt. `Insert Segment at Point` teilt an einem selektierten editierbaren Nicht-Gate-Startpunkt das erste, an einem inneren Joint das davorliegende und an einem Endpunkt das letzte Segment am Mittelpunkt. `Delete Segment at Point` verarbeitet das ausgewählte Zaunelement: Ein innerer Fencepoint wird über kompatible angrenzende Segmentseiten sicher verschmolzen. Bei einem ausgewählten Start- oder Endpunkt verschwindet das Randsegment; der benachbarte Joint wird bis zur bisherigen äusseren Start- beziehungsweise Endposition verlängert, dort zum neuen Randpunkt und über seine erhaltene Segmentseite wieder ausgewählt. Status und Konsole melden beide Schritte ausdrücklich. Ein vollständiges `gate_###` entfernt sein Gate-Segment und verlängert die eindeutig angrenzende, zuvor verkürzte normale Segmentseite bis zur gegenüberliegenden Gate-Position; ein unabhängiges Gate ohne solchen Nachbarn wird nur entfernt. Ein `fenceSeries_###` löscht sämtliche Segmente dieses Zaunabschnitts. Ist ein Segment oder Gate das einzige Zaunelement eines normalen temporären Fence-Placeables, löscht dieselbe Aktion automatisch das vollständige Placeable über dessen atomaren Backup- und Verifikationspfad. Stall- und echte Preplaced-Placeables werden nicht automatisch mit ihrem letzten Zaunelement entfernt. Nach einer vollständigen Placeable-Löschung werden verschobene Runtime-Keys im gesamten verbleibenden Fence-Preview-Unterbaum aktualisiert. Vorhandene Änderungen desselben Zauns werden vor Einfügen, Umkehren oder partiellem Löschen automatisch über den atomaren Backup-Pfad gespeichert; eine manuelle Save-or-discard-Sperre unterbricht die Strukturaktion nicht.
- `Insert Gate at Point` liest Gate-Definitionen aus dem aktuell selektierten Zaun, den Basegame-StoreItems, den Map-StoreItems und Map-Dateien, bereits verwendeten Fence-Placeables sowie dem konfigurierten `Extracted Mod Folder`. Der mindestens 560 Pixel hohe Auswahldialog folgt bei Store-Name und Store-Icon auch `parentFile`-Ketten samt `attributes.set`, löst verfügbare `$l10n_...`-Namen auf und lädt für Basegame-Texte die kompakten Spiel-Lokalisierungseinträge, weil die Editor-Lokalisierung diese Schlüssel nicht kennt. Jede Zeile enthält Herkunft, Gate-ID, Breite, lokalisierten Anzeigenamen und danach in eckigen Klammern den kurzen ursprünglichen XML-Dateinamen. Das Store-Icon des ausgewählten Katalogeintrags erscheint nach Möglichkeit etwas höher und mit der nativen FS25-Storebildbreite von 512 Pixeln im Viewport. Der schmale Icon-Hinweis steht oberhalb der vollbreiten Listbox. Relative Icon-Pfade werden vom Ordner der XML aus aufgelöst, in der sie definiert sind. Fehlt die von einer Basegame-XML genannte PNG, verwendet der Katalog die installierte kompilierte DDS-Datei desselben Namens. PNG und DDS verwenden denselben nativen GE-Renderer; zwei mit dem Editor gelieferte, einfarbig eingefärbte Overlays aus einem neutralen deckenden RGBA-Texel bilden den weissen Hintergrund und dunklen Rahmen. Die normalisierte Höhe entspricht der Breite. Die Vorschau wird beim Listenwechsel oder Schliessen zuverlässig ersetzt beziehungsweise entfernt. Dafür bleibt der Auswahldialog nicht-modal, während eine geänderte Scenegraph-Auswahl beim Bestätigen weiterhin sicher zum Abbruch führt. Mod- und Map-Dateien bleiben unverändert und benötigen keine zusätzliche PNG. Ist die native Vorschau nicht verfügbar oder ein Icon ungültig, bleibt die vollständige Textzeile ohne fehlerhaften Bildladeversuch sichtbar. Am Startpunkt ersetzt das Gate den Anfang des folgenden Segments; an einem Joint oder Endpunkt ersetzt es das Ende des vorherigen Segments. Das Segment muss mindestens die feste Gate-Breite besitzen. Ein Gate des aktuellen Designs wird direkt in den Zaunabschnitt eingefügt. Ein fremdes Gate wird wegen der an eine Fence-XML gebundenen Segment-IDs als eigenes Einsegment-Fence-Placeable erstellt; externe Mod-Abhängigkeiten werden danach abgeglichen. Stallzäune bieten ausschliesslich Gates ihrer eigenen Fence-Definition an. Die Transaktion erstellt ein Backup, prüft den unveränderten XML-Ausgangszustand und baut nur den betroffenen Zaun sowie gegebenenfalls die neue fremde Gate-Vorschau auf; andere Vorschauen und deren ungespeicherte Änderungen bleiben erhalten. Nach dem Neuaufbau wird der neue sichtbare `gate_###`-Eintrag direkt in Toolkit-Tree und Scenegraph selektiert; seine Tree-Eltern werden dabei geöffnet.
- Nach dem Löschen eines Fencepoints wird der verbleibende Nachbarpunkt ausgewählt. Beim Löschen eines Gates oder vollständigen Zaunabschnitts bestimmt das Toolkit zuerst den eindeutig gerichteten Nachbarn und verwendet bei unabhängigen Abschnitten den nächsten verbleibenden XML-Nachbarn; der zugehörige Fencepoint, `gate_###`-Node oder `fenceSeries_###`-Root wird danach in Toolkit-Tree und Scenegraph ausgewählt.
- `Reload XML Data` prüft vor dem Entfernen der Vorschauen auf ungespeicherte Placeable-, Metadaten- und Zaunänderungen. Diese können gespeichert oder erst nach einer separaten Bestätigung endgültig verworfen werden.
- Versehentliche physische X-/Z-Rotationen von Fencepoint-Nodes werden automatisch auf ihre erwartete Rotation zurückgesetzt, ohne die Punktposition zu verändern. `Save Selected Changes` speichert Fencepoints und Ganzzaun-Transforms direkt mit Backup; eine zusätzliche Speicherbestätigung erscheint dafür nicht.
- Beim Schliessen des Toolkit-Fensters werden erkannte Placeable-Transform-, Metadaten- und Fencepoint-Änderungen gemeinsam zum Speichern angeboten.
- Der Validate-Button führt ausschliesslich einen read-only Scan aus. Reparaturen benötigen eine separate Einzelbestätigung.

## Pfad- und Parent-Auflösung

- Placeable-Pfade werden zentral für absolute Pfade, `$moddir$`, `$mapdir$`, `$dataS`/`$data` und relative Quellen aufgelöst. Bei echten Preplaced-Nodes bestimmt deren Scenegraph-`xmlFilename` die Quellenart: `data/...` bezeichnet dort das Basegame und `$moddir$...` übernimmt den enthaltenen Modnamen. Relative `data/...`-Referenzen innerhalb einer Map- oder Mod-XML bleiben dagegen vorrangig auf deren eigenen Quell-Root bezogen.
- Bei Fehlern protokolliert das Toolkit alle geprüften Kandidaten, statt nur den letzten Pfad zu melden.
- `placeable.parentFile#xmlFilename` wird rekursiv mit Zyklenschutz aufgelöst.
- Child-Placeables übernehmen die Parent-I3D; über `parentFile.attributes.set` konfigurierte `deletedNodes` werden aus der Vorschau entfernt.

## Zentrale Übersicht

Wird über `Add Mod Placeable`, `Add Placeable (Reference)` oder `Add Placeable (Import)` eine Fence-Definition gewählt, erstellt das Toolkit automatisch einen normalen Fence-Eintrag mit einem ersten 2-m-Zaunabschnitt am Terrain-Spawnpunkt. Normale Nicht-Fence-Placeables behalten ihren bisherigen Erstellungsablauf.

Der aktuelle Mapname steht ohne Präfix und fett oben links direkt über `Data`, damit mehrere parallel geöffnete Toolkit-Fenster eindeutig unterscheidbar bleiben.

Die Phase-4-Oberfläche zeigt Quellenfilter und Placeables nebeneinander. Die Toolbar bleibt als linke Seitenleiste angeordnet. Oben bleiben in der Reihenfolge `Reload XML Data`, `Validate Data`, `Clear All Previews`, `Save Selected Changes` und `Save All Changes` dauerhaft erreichbar; erst danach wechseln die horizontalen Reiter `Placeables`, `Fence` und `Advanced` jeweils nur den Aktionsbereich. Der vollständige Placeable-Tree und seine Auswahl bleiben unverändert sichtbar. Der aktive Reiter wird map-spezifisch gespeichert und nicht automatisch durch einen Auswahlwechsel umgeschaltet. `Placeables` enthält die getrennten Aktionen für Mod-Placeables, referenzierte und importierte Preplaced-Placeables, Savegame-Import, Preview-Retry, Konvertierung und `Delete Selected Object`. Im hellbraunen Reiter `Fence` stehen zuerst direkt nacheinander `Insert New Fence`, `Insert New Fence Section`, `Insert Segment at Point` und `Insert Gate at Point`; danach folgen `Update Fence Preview`, `Reverse Fence Section`, `Open/Close Fence at Point` und die abgesetzte Warnaktion `Delete Segment at Point`. `Advanced` bündelt den gemeinsamen Editor für `boughtWithFarmlandOverwrite` und `canBeDeletedOverwrite` sowie Dependency-Aktualisierung, fehlende Unique IDs, Debug Draw und das Zurücksetzen der Fenstergrösse. Normale geladene Zaun-Roots, Stallzaun-Untergruppen, Zaunzüge, Fencepoints und Gates verwenden im Toolkit-Tree weiterhin dasselbe helle Braun wie die Fence-Aktionen. Der Stall-Root behält wie andere geladene Objekt-Roots die grüne Statusfarbe; nicht geladene normale Zäune wechseln auf die gelbe Warnfarbe. `Save Selected Changes`, der optionale Attribut-Editor und `Clear All Previews` aktualisieren bestehende Root-Items gezielt. Gate- und Abschnittseinfügungen ersetzen nur den betroffenen Zaun-Unterbaum und hängen ein fremdes neues Gate-Placeable gezielt an. Nur echte globale Strukturänderungen wie Konvertieren oder Löschen eines Placeables erfordern weiterhin einen vollständigen Tree-Neuaufbau. Jeder Dateidialog führt seinen eigenen letzten Pfad. `Add Mod Placeable` verwendet danach den sichtbaren Extract-Ordner und zuletzt das Map-Verzeichnis. Referenz/Import verwenden danach das Map-Verzeichnis und zuletzt den `data`-Ordner des Spiels. `Browse XML` speichert sein letztes Verzeichnis und leitet andernfalls aus dem sichtbaren Wert von `Map placeables XML` dessen Verzeichnis ab; zuletzt folgt das Map-Verzeichnis. `Import Savegame` verwendet ein eigenes zuletzt gewähltes Verzeichnis und danach das Verzeichnis der Map-`placeables.xml`. Eine dritte Pfadzeile wählt den Backup-Ordner. Der Toolkit-Tree behält auch innerhalb eines Filters die Reihenfolge aus `placeables.xml` bei. Normale Zaun-Einträge und vollständige `[STALL]`-Nodes mit Stallzaun werden beim Aufbau des Trees initial zugeklappt. Echte Preplaced-Placeables werden unter dem Namen ihrer direkten Scenegraph-Transformgroup gruppiert. Die Auswahl wird für Placeables, untergeordnete Geometrie, Zaunzüge, Fencepoints, Gates und Parent-Gruppen bidirektional zwischen Toolkit-Tree und Scenegraph synchronisiert. Nach einer gezielten Tree-Aktualisierung bleibt die Auswahl über Runtime-Schlüssel und bei Zaunzügen beziehungsweise Fencepoints zusätzlich über Serien- beziehungsweise Punktindex erhalten. Neu hinzugefügte Placeables werden automatisch ausgewählt. Ein verspäteter automatischer Auswahlauftrag wird abgebrochen, sobald der Benutzer inzwischen ein anderes Objekt gewählt hat. Nicht geladene Einträge bleiben mit Warn- oder Fehlerstatus sichtbar. Reine Erfolgs- und Ergebnisfenster werden nicht angezeigt; Statuszeile und Konsole übernehmen diese Meldungen. Sicherheitsbestätigungen und echte Fehlerdialoge bleiben sichtbar. Diese Toolkit-Dialoge verwenden eine gemeinsame feste Innenbreite und einen kontrollierten Textumbruch, der auch lange Pfade und `uniqueId`s vollständig innerhalb des Fensters hält. Standardmässig werden sie über dem aktuellen Toolkit-Fenster zentriert. Wird ein Dialog verschoben, speichern die Toolkit-Einstellungen seinen relativen Versatz; dadurch folgt die nächste Meldung auch einem zwischenzeitlich verschobenen Hauptfenster. Die Grösse passt weiterhin automatisch zum jeweiligen Inhalt. Creator-Fehler werden genau einmal rot in der GE-Konsole protokolliert und zusätzlich im Status sowie als Fehlerdialog angezeigt. Toolkit-eigene Konsolenausgaben verwenden einheitlich das Präfix `[MPT]`.

Beim erfolgreichen Einfügen eines neuen Mod-Placeables, Fence-Katalog-Zauns oder Preplaced-Placeables wird der XML-Cache ohne vorzeitigen UI-Neuaufbau geladen. Nach dem Erstellen beziehungsweise Indexieren der neuen Vorschau wird der vollständige Toolkit-Tree genau einmal aktualisiert und der neue Eintrag ausgewählt. Beim schrittweisen Startladen bleiben die bereits erzeugten Root-Einträge bestehen; nach Abschluss werden nur Status und Zaun-Unterbäume aktualisiert. Da `UITree` einen Parent beim Ergänzen von Kindern automatisch öffnet, stellt dieser Abschluss den initial zugeklappten Zustand der Fence-/Stall-Placeable-Nodes wieder her. Ist eine Unterzeile ausgewählt, wird deren Parent-Pfad danach gezielt geöffnet. `Reload XML Data` baut den Tree weiterhin einmal vollständig aus dem neu gelesenen XML auf, vermeidet dabei jedoch redundante globale Preview-Index-Scans. Echte Preplaced-Einträge werden bei diesem einen Indexlauf vor dynamischen Teilen und Stallzäunen ihrem Scenegraph-Node zugeordnet. Ihr `placeables.xml`-Eintrag darf weiterhin ohne `#filename` bleiben, weil der Quellpfad im offiziellen Scenegraph-Benutzerattribut `xmlFilename` steht.

`Import Savegame` vergleicht generierte Savegame- und Map-IDs mit `placeable...`- oder `preplaced_...`-Präfix über ihren abschliessenden 32-stelligen Hash. Dadurch gelten beispielsweise `placeable<Hash>`, `placeable_<Name>_0<Hash>` und die nach einer Konvertierung gespeicherte ID `preplaced_<Name>_0<Hash>` als dieselbe Identität. Benutzerdefinierte IDs ohne diese Präfixe werden vollständig und exakt verglichen. Mehrere generierte IDs mit demselben Hash innerhalb einer Datei sind mehrdeutig, werden bereits beim Cache-Aufbau als Fehler markiert und sperren `Convert Placeable` nach `Reload XML Data`. Sie brechen ausserdem die Importanalyse ebenso wie fehlende oder vollständig doppelte IDs vor dem Schreiben ab. Nur tatsächlich fehlende Placeables werden angehängt. Fehlende Map-IDs müssen zuerst mit `Add Missing Unique IDs` ergänzt werden; danach sind die Map zu speichern und ein neuer Spielstand zu erstellen. Zusätzlich müssen alle echten `Placeable.onCreate`-Objekte und `isPreplaced`-XML-Einträge über ihre vollständige `uniqueId` synchron sein. Fehlende Gegenstücke, fehlende Scenegraph-IDs oder doppelte Scenegraph-IDs sperren den Import. Dieser Abgleich läuft vor der Bestätigung und unmittelbar vor dem Schreiben erneut. Vor dem Import werden Anzahl und Überschneidung bestätigt und ein zentrales XML-Backup erstellt. Sub-Tags und alle nicht savegamespezifischen Attribute werden rekursiv kopiert. `age`, `price` und `farmId` werden im gesamten importierten Teilbaum nicht übernommen; stattdessen wird am Placeable-Wurzelknoten `boughtWithFarmlandOverwrite="true"` gesetzt. Verweist ein Savegame-Eintrag über `$moddir$<ModName>/...` auf eine Datei, die mit demselben relativen Pfad innerhalb des aktuellen Map-Mod-Roots existiert, wird er als Map-Placeable importiert: `modName` entfällt und `filename` wird map-relativ gespeichert. Echte externe Mod-Dateien bleiben unverändert Mod-Placeables. Bestehende sowie normalisierte importierte Teilbäume werden danach vollständig verifiziert und fehlende Mod-Abhängigkeiten in der `modDesc.xml` werden ergänzt. Ein identischer zweiter Import bleibt ohne XML-Änderung, Dependency-Aktualisierung und neues Backup.

`Delete Selected Object` verlangt eine eindeutige `uniqueId` und zeigt Name sowie XML-Index vor der Bestätigung. Erst nach einem zentralen Backup wird genau dieser XML-Teilbaum entfernt; alle übrigen Einträge werden anschliessend strukturell gegen ihren vorherigen Zustand geprüft. Nach dem Löschen eines Mod-Placeables werden die Dependencies abgeglichen und der Mod-Eintrag nur entfernt, wenn ihn kein verbleibendes Placeable benötigt. Nur die betroffene temporäre Vorschau und ihre Hilfsvorschauen werden entfernt; andere Preview-Nodes behalten auch ungespeicherte Transforms und werden nach verschobenen XML-Indizes über ihre `uniqueId` neu zugeordnet. Anschliessend wählt der Toolkit-Tree bevorzugt den nächsten sichtbaren Nachbareintrag, beim letzten Eintrag den vorherigen. Bei einem echten Preplaced-Placeable wird zusätzlich der reale Scenegraph-Node mit seinen Kindern gelöscht; die Map muss danach gespeichert werden, damit diese Scenegraph-Änderung bestehen bleibt.

Beim Start zeigt das Toolkit zuerst sein Hauptfenster und lädt danach alle auflösbaren Einträge aus der konfigurierten `placeables.xml` schrittweise im GE-Update-Loop. Ein Fortschrittsdialog zeigt getrennt das Laden der Placeable-Vorschauen, dynamischen Teile und Stallzäune. Die Arbeit bleibt im GE-Hauptthread, wird aber in kleine Pakete aufgeteilt, damit Fenster und Editor zwischen den Objekten aktualisiert werden können. Der zugrunde liegende Fortschritts-Task ist auch für weitere längere Toolkit-Aktionen wiederverwendbar. Nicht-Preplaced-Einträge landen unter `ModPlaceableToolkit_Temporary`; ihre `mptPreview_*`-Nodes verwenden denselben kompakten Placeable-Namen wie der Toolkit-Tree, jedoch ohne Status und XML-Pfad. RiceFields erhalten pro `field`-Block eine eigene Pumpe am Mittelpunkt und auf `worldHeight` der jeweiligen ersten Feldkante. Echte Preplaced-Einträge werden im bestehenden Scenegraph gesucht und nicht dupliziert. Jeder Scenegraph-Root mit `onCreate = Placeable.onCreate` erhält auch ohne Eintrag in `placeables.xml` die erforderlichen offiziellen GIANTS-Attribute `onCreate`, `xmlFilename`, `uniqueId`, `customImageFilename` und `aiSplines`; fehlende Stringwerte werden leer angelegt. `boughtWithFarmlandOverwrite` und `canBeDeletedOverwrite` werden dagegen nur bei vorhandenen XML-Attributen synchronisiert. Vorhandene Werte werden nicht überschrieben. Eindeutig über `uniqueId` oder `xmlFilename` zuordenbare Preplaced-Nodes ohne `onCreate` werden ebenfalls vervollständigt. Innerhalb geladener Vorschauen und echter Preplaced-Objekte werden Nodes mit den Namen `aiSpline`, `pipeEffect` und `pipeEffectSmoke` rekursiv unsichtbar gesetzt. Fehlende oder doppelte `uniqueId` verhindern das Laden nicht: Die UI verwendet dafür einen temporären Runtime-Schlüssel. Ein sicherer XML-Sync benötigt weiterhin eine eindeutige `uniqueId`.

`Validate Data` liest zuerst die aktuelle `placeables.xml` neu in den Cache ein, ohne die vorhandenen Preview-Nodes neu aufzubauen oder zu löschen. Externe XML-Änderungen werden deshalb ohne vorgängigen Klick auf `Reload XML Data` berücksichtigt. Danach meldet die Aktion Preplaced-Asynchronitäten getrennt als `PREPLACED_XML_WITHOUT_SCENE`, `PREPLACED_SCENE_WITHOUT_XML`, `PREPLACED_SCENE_MISSING_UNIQUE_ID` oder `DUPLICATE_PREPLACED_SCENE_UNIQUE_ID`. Fehlt zu einem echten Scenegraph-Objekt der XML-Eintrag, bietet ein Dialog mit eindeutig beschriebenen Folgen zwei Wege an: `Yes` rekonstruiert nach einem Backup den `isPreplaced`-Eintrag aus der `uniqueId` sowie den unterstützten offiziellen Benutzerattributen; `No` löscht das Scenegraph-Objekt und alle seine Kinder. Die Map muss gespeichert werden, damit diese Scenegraph-Löschung bestehen bleibt. Fehlt umgekehrt das Scenegraph-Objekt, kann es nicht aus dem `isPreplaced`-XML-Eintrag rekonstruiert werden, weil dort weder Geometrie noch Position oder Rotation gespeichert sind. In diesem Fall bietet das Toolkit nur das gesicherte Löschen des XML-Eintrags an. Fehlende oder doppelte Scenegraph-IDs bleiben manuell zu behebende Fehler.

Die Dependency-Prüfung gleicht die Mod-Abhängigkeiten mit den in `placeables.xml` und der benachbarten `vehicles.xml` verwendeten Mods ab. Fehlende Placeable- und Fahrzeug-Dependencies werden ergänzt. Sonstige unbekannte bestehende Einträge bleiben konservativ erhalten. Entfernt werden nur Duplikate, die eigene Map-Mod-ID und nach dem Löschen eines Mod-Placeables dessen explizit identifizierte Dependency, sofern weder ein verbleibendes Placeable noch ein Fahrzeug sie benötigt.

## Debug Draw und Jump to

`Debug Draw` ist standardmässig ausgeschaltet. Die Aktion zeigt für geladene
normale Vorschauen und echte Preplaced-Gebäude eine orientierte Bounding-Box,
den sichtbaren Placeable-Namen, eine grüne Hervorhebung des ausgewählten
Eintrags und – sofern der XML-Eintrag einen normalen Transform besitzt – eine
Linie von der gespeicherten XML-Position zur aktuellen Scenegraph-Position.
Die Bounding-Box berücksichtigt bei allen Objekten ausschliesslich den direkten
`placeable`-Teilbaum. Geschwistergruppen wie `props`, `aiSplines` und
`dynamicallyLoadedParts` bleiben ausgeschlossen. Namenslabels
werden kontrastreich in Weiss auf einem dunklen, halbtransparenten Hintergrund
angezeigt.
Normale Zäune und Stallzäune verwenden statt einer Gesamt-OBB dieselbe
terrainadaptive cyan-blaue Segmentumrandung wie die Fence-Auswahl. RiceFields
erzeugen keine XML-Positionslinie. Bei `Clear All Previews`, XML-Wechsel,
Reload und beim Schliessen des Toolkits wird der Draw-Listener entfernt.

Die Checkbox `Jump to` steuert ausschliesslich die Kamera. Beim Aktivieren wird
die aktuelle Auswahl sofort eingerahmt; danach gilt dies automatisch für das im
Toolkit gewählte Placeable oder eine Preplaced-Parent-Gruppe. Die separate
Checkbox `Jump Fence Points` schliesst Fencepoints, Gates und Zaunzüge gemeinsam ein oder
aus, ohne den Objekt-Jump zu deaktivieren. Auswahl und bidirektionale Tree-/Scenegraph-
Synchronisierung funktionieren unabhängig von beiden Checkboxen unverändert.

Beispiel (neu erstellt):

```xml
<placeable modName="FS25_ExampleShelter"
           filename="$moddir$FS25_ExampleShelter/xml/shelter.xml"
           uniqueId="placeabled7dfd7f2bb91ca3191a7cb3b4be6a6fd"
           position="78.928 57.560 374.510"
           rotation="0.00 60.00 0.00"
           boughtWithFarmlandOverwrite="true"/>
```

---

## Statischer Referenzcheck

Der automatisierte Check meldet öffentliche Toolkit-Funktionen, die ausserhalb
ihrer Definition nirgends im Lua-Bestand referenziert werden. Dynamische
UI-Callbacks und GE-Hooks sind im Script ausdrücklich mit ihrem Zweck in einer
Allowlist geführt; veraltete Allowlist-Einträge führen ebenfalls zu einem Fehler.

Vom Repository-Root ausführen:

```powershell
.\PowerShell\Tests\Test-ModPlaceableToolkitReferences.ps1
```

Der Check schützt zusätzlich die grosse Fence-Control-Point-Testfunktion vor mehr lokalen Variablen, als der GE-Lua-Compiler mit seinem 200-Register-Limit verarbeiten kann. Die visuelle GE-Prüfung der Informations- und Bestätigungsdialoge erfolgt mit `Lua/Testing/TestMPTDialogs.lua`. Das Skript öffnet sechs unterschiedliche Dialogfälle nacheinander und beendet die Folge mit einer Abschlussmeldung.

## Offene Folgearbeiten

- **Zaunsegment-Sortierung:** Die reihenfolgeunabhängige Erkennung im Cache bleibt bestehen. Zusätzlich ist eine separate, ausdrücklich ausgelöste Sortierkorrektur für die Segmentreihenfolge in der XML offen. Zusammenhängende Zaunläufe sollen dabei nachvollziehbar geordnet werden, während echte grosse Lücken weiterhin als getrennte Läufe erkennbar bleiben.

## Hinweise für die Veröffentlichung der Map

- `ModPlaceableToolkit_Temporary` dient nur als Editor-Vorschau und wird mit `excludeFromSave` geschützt.
- Vor Release **Clear All Previews** ausführen. Ohne ungespeicherte Änderungen werden die Vorschauen direkt entfernt. Bei erkannten Transform-, Metadaten- oder Fencepoint-Änderungen fragt ein einzelner Dialog, ob vor dem Löschen gespeichert werden soll: `Yes` speichert und löscht, `No` verwirft und löscht. Gelöschte Vorschauen lassen sich mit `Reload XML Data` wieder aufbauen.
- **Validate Data** muss anschliessend melden, dass keine temporären Vorschauen vorhanden sind.
- Echte GIANTS-Preplaced-Nodes mit Präfix `preplaced_` werden nicht entfernt.

---

## Troubleshooting

- **`placeables.xml` ist gesperrt / lässt sich nicht speichern:**  
  Editor schliessen, Datei im Editor/Explorer prüfen und gegebenenfalls aus dem Backup wiederherstellen.
- **Rotation "stimmt nicht":**  
  Intern liefert `getWorldRotation()` Radiant; in der XML wird in Grad geschrieben → sicherstellen, dass umgerechnet wird.

---

## Lizenz / Nutzung

Interne Projekt-/Modding-Nutzung. Beachte die GIANTS EULA und die Lizenzbedingungen der verwendeten Mods.
