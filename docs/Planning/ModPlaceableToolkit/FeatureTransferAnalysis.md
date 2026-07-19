# ModPlaceableToolkit - Feature-Transfer-Analyse

Stand: 2026-07-08

Ziel: Funktionen aus `PlaceableImporter_v2.0` und dem originalen GIANTS `mapToolkit` bewerten und festhalten, was in der eigenen Version `ModPlaceableToolkit` übernommen, behalten oder später geprüft werden soll.

## Wichtiger Grundsatz

Mod-Placeables werden in diesem Toolkit nur temporär in den Scenegraph geladen. Sie dienen als Arbeits- und Vorschauobjekte, damit die Karte gestaltet werden kann und sichtbar ist, wo ein Placeable positioniert ist.

Vor der Veröffentlichung der Karte müssen diese temporären Mod-Placeable-Nodes wieder aus dem Scenegraph gelöscht werden. Die dauerhaft relevante Information liegt in der `placeables.xml` und den Mod-Dependencies, nicht in den geladenen Vorschau-Nodes.

Wichtig: Das gilt nicht für normale GIANTS-Preplaced-Nodes. Der Node-Name-Präfix `preplaced_` wird von GIANTS für echte Preplaced-Placeables verwendet und entspricht in der `placeables.xml` dem Attribut `isPreplaced="true"`. Diese Nodes sind echte Map-Bestandteile und werden vor Veröffentlichung nicht gelöscht; das Spiel behandelt sie selbst.

Konsequenzen für die weitere Entwicklung:

- Temporäre Scenegraph-Nodes müssen eindeutig gruppiert und markiert sein.
- Es braucht eine klare Root-Struktur, damit alle Vorschauobjekte schnell gefunden und gelöscht werden können.
- Temporäre Mod-Vorschau-Nodes sollten nicht den GIANTS-Präfix `preplaced_` verwenden.
- Die GUI soll Laden, Anzeigen, Positionieren, Synchronisieren und Bereinigen unterstützen.
- `excludeFromSave` sollte geprüft und nach Möglichkeit für temporäre Root-Nodes genutzt werden.
- Vor Release sollte es eine Validierung geben, die warnt, wenn noch temporäre Mod-Placeables im Scenegraph vorhanden sind.

## Quellen

- Eigene Version: `D:\LS25Workspace\Projects\FS25_GE_Scripts\Lua\ModPlaceableToolkit\`
- Internet-Script: `D:\OneDrive\Dokumente\FarmingSimulator25\ToolsAndScripts\Scripts\PlaceableImporter_v2.0\`
- GIANTS Editor Original: `D:\LS25Workspace\References\GIANTS\FS25_API\GE_Scripts\map\`

## Aktueller Stand der eigenen Version

Die eigene Version ist bereits mehr als ein einfacher Preplaced-Placeable-Helfer. Sie enthält:

- Settings für Mod-Ordner, Extract-Ordner und `placeables.xml`.
- Erstellung klassischer `Placeable.onCreate`-Nodes mit `placeable`, `props`, `aiSplines`.
- Validierung klassischer Preplaced Nodes: fehlende XML-Einträge, verwaiste XML-Einträge, doppelte/fehlende `uniqueId`, verschachtelte Placeables, ungültige `aiSplines`.
- Mod-Placeable-Workflow über `ModPlaceables`-Gruppe:
  - Import aus entpacktem Mod-Ordner.
  - Erzeugen von `$moddir$<ModName>/...xml`-Einträgen.
  - Laden aller Mod-Placeables aus `placeables.xml`.
  - Aktualisieren von Position/Rotation für einzelne oder alle Mod-Placeables.
  - Validierung von Scenegraph gegen XML.
- Dependency-Check für `modDesc.xml`.
- Hilfsfunktionen in `M79Utils.lua` für Pfade, Vektoren, optionale XML-Attribute und Selection/Refresh.

## Behalten

Diese Teile der eigenen Version passen gut zum gewünschten Workflow und sollten als Basis bleiben:

- `ModPlaceables` als eigene Root-Gruppe für Mod-Referenzen. Das trennt echte Map-Preplaced-Nodes klar von importierten Mod-Placeable-Referenzen.
- Temporäre Mod-Placeables als Vorschauobjekte statt als echte veröffentlichte Map-Inhalte behandeln.
- `M79Utils` als kleiner lokaler Helper statt alles in eine Riesenklasse zu packen.
- `XMLFile`-basierte Updates in `upsertPlaceableByUniqueIdXML`. Das ist sicherer als Textmanipulation und vermeidet kaputte XML-Dateien bei Fehlern.
- Optional-Attribute sauber setzen/löschen: `boughtWithFarmlandOverwrite`, `canBeDeletedOverwrite`, `farmId`, `name`, `nameL10nKey`.
- Separate Buttons für Import, Laden aus XML, Positions-Update und Dependency-Check. Das passt zu einem manuellen GE-Workflow.
- Bestehende GIANTS-nahe Struktur für klassische Preplaced Placeables: `placeable`, `props`, `aiSplines`, `onCreate`, `xmlFilename`, `uniqueId`.
- GIANTS-Preplaced-Nodes mit `preplaced_` und `isPreplaced="true"` bleiben als eigener, echter Map-Workflow bestehen.

## Sofort Übernehmen

### 0. GUI-Grundstruktur aus PlaceableImporter

Quelle: PlaceableImporter `generateUI`, Mod-Liste, Placeable-Tree und Toolbar.

Die GUI vom PlaceableImporter passt sehr gut zum gewünschten Workflow und soll als Hauptvorbild übernommen werden:

- Toolbar für Reload, Laden aus anderer XML, Debug/Preview und Save/Sync.
- Mod-Liste aus der aktuellen `placeables.xml`.
- Vollständige Placeables-Liste im GUI.
- Auswahl eines Placeables mit Jump/Select im Scenegraph.
- Statusanzeige für fehlende Mods, fehlende Dateien und temporär geladene Vorschau-Nodes.

Anpassung an die eigene Version:

- Nicht als vollständiger Importer, der alles dauerhaft in die Map schreibt.
- Fokus auf temporäre Vorschau, Positionspflege und XML-Sync.
- Ein klarer Button zum Entfernen aller temporären Mod-Placeable-Nodes vor Veröffentlichung.

Priorität: sehr hoch  
Risiko: mittel

### 1. Duplikate in `pendingUniqueIds` verhindern

Quelle: GIANTS `MapToolkitPlaceable:addPendingConfigEntry`.

Aktuell fügt die eigene Version Pending-IDs immer per `table.insert` hinzu. Besser ist ein Guard mit `table.find`, damit `saveToXML` keine doppelten `isPreplaced`-Einträge erzeugt.

Priorität: hoch  
Risiko: niedrig

### 2. `saveToXML` früh verlassen, wenn nichts pending ist

Quelle: GIANTS `MapToolkitPlaceable:saveToXML`.

Aktuell wird die `placeables.xml` auch geladen, wenn keine Pending-IDs vorhanden sind. Das ist unnötiger IO und kann Fehler melden, obwohl nichts zu speichern ist.

Priorität: hoch  
Risiko: niedrig

### 3. `createNewUniqueId` stabiler machen

Quelle: GIANTS `MapToolkitPlaceable:createNewUniqueId`.

Übernehmen:

- `string.trim(name)`.
- Pending-Anzahl oder vorhandene Scene-IDs in den Seed einbeziehen.
- Prüfen, ob auch bereits vorhandene Scene-UniqueIds berücksichtigt werden sollten, nicht nur XML-Einträge.

Priorität: hoch  
Risiko: niedrig bis mittel

### 4. Pfadauflösung robuster machen

Quellen:

- GIANTS `MapToolkitPlaceable:resolvePlaceableFilename`.
- GIANTS `MapToolkit:updateModsDirectoryGlobal`.
- PlaceableImporter `convertXMLFilePath` und `getI3DFile`.

Die eigene Version kann aktuell `$moddir$`, `$data` und relative Mod-Pfade, aber noch nicht so robust:

- direkte Datei prüfen,
- Mapping über bekannte StoreItems,
- ZIP-Variante berücksichtigen,
- `g_modNameToDirectory` berücksichtigen,
- `$mapdir$` berücksichtigen,
- Parent-File-Vererbung berücksichtigen.

Priorität: hoch  
Risiko: mittel

### 5. Parent-Placeables und `deletedNodes`

Quelle: PlaceableImporter `getI3DFile` + `getChildDeletedNodes`.

Viele Placeables können `placeable.parentFile#xmlFilename` nutzen. Der Importer löst den Parent auf und entfernt Nodes aus `placeable.parentFile.attributes.set`, die `placeable.deletedNodes.deletedNode#node` betreffen.

Das wäre für Mod-Placeables wertvoll, weil sonst Child-Placeables optisch falsch geladen werden können.

Priorität: hoch  
Risiko: mittel

### 6. Backup vor grösseren XML-Rewrites

Quelle: PlaceableImporter `savePlaceablesXML`.

Die eigene Version nutzt meist gezielte XMLFile-Upserts. Falls später ganze XMLs neu geschrieben werden, vorher automatisch `_bak.xml` erzeugen.

Priorität: mittel  
Risiko: niedrig

## Übernehmen, aber angepasst

### 1. Placeables-Liste / TreeView aus Importer

Quelle: PlaceableImporter UI mit `UIList`/`UITree`, Mod-Liste, Placeable-Liste, Auswahlmapping.

Soll übernommen werden:

- komplette Placeables-Liste aus `placeables.xml`, nicht nur Mod-Placeables,
- separate Mod-Liste aus den vorkommenden `modName`-Attributen,
- Liste aller Mod-Placeables aus `placeables.xml`.
- Farbmarkierung, wenn entpackter Mod fehlt.
- Auswahl eines Eintrags und Jump/Select im Scenegraph.
- Anzeige von Dateiname, ModName, uniqueId und Status.

Nicht 1:1 übernehmen, weil die eigene Version einen anderen Zweck hat. Die Liste soll der Übersicht, Vorschau und Positionierung dienen, nicht als vollständiger Ersatz für alle Placeable-Workflows.

Priorität: sehr hoch  
Risiko: mittel

### 2. Transformgroups und Benutzerattribute neu strukturieren

Quellen:

- PlaceableImporter `createPlaceholdersNode`, `Objects`, `Fences`, Gruppierung nach ModName.
- GIANTS `MapToolkitPlaceable:createPlaceable`, User-Attribute wie `xmlFilename`, `uniqueId`, `aiSplines`, `boughtWithFarmlandOverwrite`, `customImageFilename`.

Zielstruktur für temporäre Vorschau-Nodes:

- Ein klarer temporärer Root, z.B. `ModPlaceableToolkit_Temporary` oder weiterhin `ModPlaceables`.
- Darunter getrennte Bereiche wie `Basegame`, `Map`, `Mods`.
- Unter `Mods` jeweils Gruppen pro ModName.
- Jeder geladene Vorschau-Node bekommt klare User-Attribute.
- Node-Namen sollten einen eigenen Vorschau-Präfix verwenden, z.B. `mptPreview_`, nicht `preplaced_`.

Mögliche User-Attribute:

- `mptTemporary = true`
- `mptPreviewOnly = true`
- `mptSourceType = "basegame" | "map" | "mod"`
- `modName`
- `xmlFilename`
- `uniqueId`
- `placeableXmlFilename`
- `placeablesXmlIndex` oder `placeableID` als UI-/Cache-Referenz
- `boughtWithFarmlandOverwrite`
- `canBeDeletedOverwrite`
- `farmId`
- `name` / `nameL10nKey`

Wichtig: Die GIANTS-Attribute sind nützlich, aber im Original gibt es keinen klaren temporären Ort für Mod-Vorschauobjekte. Die eigene Version sollte deshalb die bessere Gruppierung des PlaceableImporters mit ausgewählten GIANTS-User-Attributen kombinieren.

Abgrenzung: `preplaced_` und `isPreplaced="true"` gehören zum echten GIANTS-Preplaced-System. Die temporären Vorschau-Nodes des Toolkits sollen dagegen über Root-Gruppe, eigenen Präfix und `mptTemporary`/`mptPreviewOnly` erkennbar sein.

Priorität: sehr hoch  
Risiko: mittel

### 3. ZIP-Verhalten sauber prüfen

Quelle: GIANTS Pfadlogik und PlaceableImporter Annahmen zu entpackten Mods.

Aktuelle Annahme: ZIP-Dateien können im GE-Script wahrscheinlich nicht zuverlässig extrahiert werden. Ob direktes Lesen aus ZIP-Pfaden funktioniert, muss separat geprüft werden.

Zu prüfen:

- Kann `fileExists` Pfade wie `FS25_Mod.zip/modDesc.xml` erkennen?
- Können `XMLFile.load`, `loadXMLFile`, `createI3DReference` oder `loadSharedI3DFile` direkt aus ZIP-Pfaden lesen?
- Gibt es im GE eine Script-API zum Extrahieren von ZIP-Dateien?
- Falls nein: Workflow bleibt auf entpackte Mods im Extract-Ordner ausgelegt.

Empfehlung:

- ZIP-Support erst als Capability-Test implementieren.
- Kein automatisches Extrahieren einplanen, solange die API nicht sicher bekannt ist.
- GUI soll fehlende entpackte Mods klar markieren und den erwarteten Extract-Pfad anzeigen.

Priorität: hoch  
Risiko: mittel

### 4. Debug-Rendering für ModPlaceables

Quelle: PlaceableImporter `computeNodeOBB`, `buildDebugNodeCache`, `toggleRender`, `drawPlaceables`.

Sehr nützlich:

- Bounding-Box pro importiertem Placeable.
- Label mit ID/uniqueId.
- Linie zwischen XML-Position und aktueller Position.
- Hervorhebung der Auswahl.

Anpassung:

- Nicht mit `placeableID`, sondern mit `uniqueId` arbeiten.
- Nur `ModPlaceables` rendern.
- Optional als Button "Debug Draw ModPlaceables".

Priorität: mittel  
Risiko: mittel

### 5. Automatisches Recreate verwaister XML-Einträge

Quelle: eigene Version hat es teilweise schon; PlaceableImporter und GIANTS zeigen stabilere Varianten für Reload/Sync.

Die eigene Version kann bereits verwaiste Mod-Entries neu erzeugen. Verbessern:

- fehlende Dateien klarer melden,
- bei fehlendem Extract-Ordner Mod in Liste rot markieren,
- Recreate nicht sofort abbrechen, sondern alle Fehler sammeln.

Priorität: mittel  
Risiko: niedrig bis mittel

### 6. Dependency-Handling

Quellen:

- Eigene Version `CheckDependencies`.
- GIANTS `MapToolkit:addModDependencyIfMissing`.
- PlaceableImporter `checkModDescDependencies`.

Behalten: eigener vollständiger Check, der auch überflüssige Dependencies entfernen kann.

Ergänzen:

- Beim Import eines Mod-Placeables sofort Dependency adden.
- Warnen statt automatisch löschen, wenn nicht sicher ist, ob Dependency für etwas anderes gebraucht wird.
- Eigene Map-Mod-Dependency niemals hinzufügen.

Priorität: mittel  
Risiko: mittel

### 7. Settings und AutoLoad

Quelle: PlaceableImporter `ensureInit`, `autoLoad`, `onUpdate`, `togglePlayingState`.

Interessant, aber vorsichtig:

- Automatisches Öffnen/Initialisieren kann angenehm sein.
- Kann im GE aber stören, wenn das Script nur gelegentlich gebraucht wird.

Empfehlung: Nicht automatisch aktivieren. Eher optionaler Button oder Setting.

Priorität: niedrig  
Risiko: mittel

## Später Prüfen

### 1. Fence-Unterstützung

Quelle: PlaceableImporter Fence-Block:

- `loadFenceDataFromXML`
- `loadFence`
- `generateFenceSegments`
- `placeFenceGate`
- `loadPlaceableHusbandryFence`

Das ist funktional spannend, aber gross. Für die eigene Version nur übernehmen, wenn wirklich Zaun-Placeables aus XML visualisiert oder bearbeitet werden sollen.

Offene Fragen:

- Sollen `newFence.segment`-Einträge in der Map direkt als echte Scenegraph-Objekte sichtbar werden?
- Sollen erzeugte Fence-Geometrien gespeichert werden oder nur als Vorschau dienen?
- Wie passt das zu `ModPlaceables` und normalen Placeables?

Priorität: niedrig bis mittel  
Risiko: hoch

### 2. Vollständiger Importer-Workflow

Quelle: PlaceableImporter `loadPlaceablesCache`, `importPlaceables`, `syncFromScenegraph`, `savePlaceablesXML`.

Der Importer behandelt `placeables.xml` als vollständige Arbeitsliste und schreibt sie komplett neu. Das ist mächtig, aber für die eigene Version wahrscheinlich zu gross und riskant.

Empfehlung:

- Nicht 1:1 übernehmen.
- Einzelne Bausteine extrahieren: Cache lesen, Debug-Anzeige, Jump-To, Backup.

Priorität: niedrig  
Risiko: hoch

### 3. GIANTS Plugin-Architektur

Quelle: `MapToolkit:addPlugin`, `removePlugin`, Settings pro Plugin, i18n.

Die eigene Version ist klein genug für eine einzelne Klasse plus Utils. Plugin-Architektur lohnt sich erst, wenn deutlich mehr Bereiche entstehen:

- Import
- Validate
- Dependencies
- Debug
- Fences

Priorität: niedrig  
Risiko: mittel

### 4. Validierungen aus `MapToolkitValidate`

Quelle: GIANTS `MapToolkitValidate`.

Nicht direkt Placeable-spezifisch, aber eventuell als separate Tools interessant:

- Floating Decals.
- Floating/Submerged Trees.
- ProgressDialog für längere Validierungen.

Priorität: niedrig  
Risiko: niedrig

## Nicht Übernehmen

- Komplettes Neuschreiben der `placeables.xml` wie im Importer, solange gezielte Upserts reichen.
- Dauerhaftes Speichern temporär geladener Mod-Placeable-Nodes in der Map-I3D.
- Temporäre Vorschau-Nodes mit dem GIANTS-Präfix `preplaced_` benennen.
- Automatisches Löschen von Dependencies ohne Rückfrage. Dependencies können auch für andere Map-Inhalte gebraucht werden.
- Fence-Geometrie-Generierung ohne klaren Use Case. Der Code ist gross und würde den Wartungsaufwand deutlich erhöhen.
- Vollständige GIANTS-i18n-Struktur, solange das Toolkit privat/klein bleibt.

## Empfohlene Umsetzungsreihenfolge

1. GUI und Datenmodell:
   - PlaceableImporter-GUI als Grundlage übernehmen.
   - Mod-Liste und vollständige Placeables-Liste aufbauen.
   - Auswahl, Jump/Select und Statusfarben einbauen.

2. Temporäre Scenegraph-Struktur:
   - Root-Gruppe für temporäre Vorschau-Nodes definieren.
   - Gruppierung nach `Basegame`, `Map`, ModName übernehmen.
   - Benutzerattribute für Quelle, XML, `uniqueId`, Cache/UI-Referenz und temporären Status festlegen.
   - Eigenen Node-Präfix für Vorschauobjekte festlegen, nicht `preplaced_`.
   - Button/Validierung zum Entfernen aller temporären Vorschau-Nodes ergänzen.

3. Kleine Sicherheitsverbesserungen:
   - `addPendingConfigEntry` deduplizieren.
   - `saveToXML` ohne Pending-IDs sofort verlassen.
   - `createNewUniqueId` stabilisieren.

4. Pfad- und XML-Robustheit:
   - `resolvePlaceableFilename`/`resolveI3D` ausbauen.
   - Parent-Placeables und `deletedNodes` unterstützen.
   - Fehlende Dateien sauber sammeln und melden.
   - ZIP-Lesbarkeit und mögliche Extract-APIs gezielt testen.

5. Debug:
   - OBB/Label-Rendering nur für `ModPlaceables`.
   - Aktualisierung nach Import/Reload.

6. Optional:
   - Fence-Vorschau.
   - Teilweise Plugin-Aufteilung, falls Datei zu gross wird.

## Konkrete Nächste Code-Aufgaben

- GUI-Konzept aus PlaceableImporter in eigene Struktur übertragen.
- Cache für komplette `placeables.xml` einführen, inklusive Mod-Liste und Placeable-Liste.
- Temporäre Root-Gruppe und Untergruppen für `Basegame`, `Map` und Mod-Namen definieren.
- User-Attribute für temporäre Vorschau-Nodes festlegen und dokumentieren.
- Namensschema für temporäre Vorschau-Nodes festlegen, z.B. `mptPreview_<name>`.
- Funktion `deleteTemporaryModPlaceables` bzw. "Clear Preview Nodes" ergänzen.
- `ModPlaceableToolkit:addPendingConfigEntry` gegen doppelte IDs absichern.
- `ModPlaceableToolkit:saveToXML` mit `if #self.pendingUniqueIds == 0 then return end` starten.
- `M79Utils` um robuste Pfadhelfer erweitern:
  - `fileExistsNormalized`
  - `resolveModDirPath`
  - `resolveMapDirPath`
  - optional `resolveZipVariant`
- Capability-Test für ZIP-Pfade ergänzen.
- `loadXmlAndImportI3dNode` so umbauen, dass Parent-XML und `deletedNodes` berücksichtigt werden.
- `createWrapperUnderModPlacables` optional eine Liste zu löschender Child-Nodes übergeben.
- `validateModPlaceables` Fehlermeldungen sammeln und am Ende zusammenfassen.
