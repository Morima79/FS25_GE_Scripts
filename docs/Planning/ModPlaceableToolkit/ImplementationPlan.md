# ModPlaceableToolkit – konkreter Umsetzungsplan

> **Historische Planungsgrundlage:** Dieses Dokument hält den Planungsstand
> vom 2026-07-24 fest und wird nicht als aktueller Implementations- oder
> Teststatus fortgeführt. Der aktuelle Stand steht ausschliesslich im
> [Implementations-Statusbericht](ImplementationStatusReport.md) und in der
> [manuellen Testcheckliste](ManualTestChecklist.md).

Stand: 2026-07-24
Grundlage: `FeatureTransferAnalysis.md`, aktueller Code in `Lua/ModPlaceableToolkit/`, GIANTS `MapToolkitPlaceable` und `PlaceableImporter_v2.0`.

## 1. Zielbild und Abgrenzung

Das Toolkit verwaltet `placeables.xml` als dauerhafte Datenquelle und lädt Placeables nur als temporäre Arbeitsvorschau in den GIANTS Editor. Echte GIANTS-Preplaced-Placeables (`preplaced_*`, `isPreplaced="true"`) bleiben ein separater, unveränderter Workflow.

Nach Abschluss der geplanten Arbeiten kann der Benutzer:

1. eine `placeables.xml` laden und ihren vollständigen Inhalt im Toolkit überblicken,
2. Einträge nach Quelle und Mod filtern,
3. beim Start alle ladbaren Einträge als temporäre Vorschau-Nodes laden, auswählen und im Scenegraph anspringen,
4. Position und Rotation gezielt oder gesammelt in die XML zurückschreiben,
5. fehlende Mods, Dateien, Dependencies und inkonsistente Einträge gesammelt erkennen,
6. sämtliche temporären Vorschau-Nodes sicher entfernen und vor einem Release validieren.

Nicht Bestandteil der ersten Umsetzung sind ein vollständiges Neuschreiben der `placeables.xml`, eine Plugin-Architektur und dauerhaft gespeicherte Mod-Placeable-Nodes. Temporäre Vorschauen werden sowohl für `newFence`-Einträge als auch für `husbandryFence`-Segmente von preplaced Ställen unterstützt.

## 2. Verbindliche technische Entscheidungen

### 2.1 Scenegraph-Struktur

```text
ModPlaceableToolkit_Temporary                 mptTemporary=true, mptPreviewOnly=true
├── Basegame
├── Map
└── Mods
    ├── FS25_ModA
    │   └── mptPreview_<name>
    └── FS25_ModB
        └── mptPreview_<name>
```

- Neuer Root-Name: `ModPlaceableToolkit_Temporary`.
- Bestehende direkte Kinder von `ModPlaceables` werden während einer Übergangsphase weiterhin erkannt, aber nicht automatisch migriert.
- Neue Vorschau-Nodes erhalten den Präfix `mptPreview_`; `preplaced_` ist ausschließlich echten GIANTS-Preplaced-Nodes vorbehalten.
- Der temporäre Root wird unmittelbar nach Erstellung mit `excludeFromSave(root, true)` vom Speichern ausgeschlossen. Beim Löschen wird analog zum GIANTS Toolkit zuerst `excludeFromSave(root, false)` gesetzt und anschließend der Root gelöscht.
- Alle Traversierungen verwenden einen gemeinsamen Iterator, damit Gruppierungsebenen nicht die Funktionen `existsWrapper`, Sync und Validierung brechen.

### 2.2 User-Attribute der Vorschau-Nodes

Pflichtattribute:

| Attribut | Typ | Zweck |
| --- | --- | --- |
| `mptTemporary` | Boolean | eindeutige Erkennung eines temporären Nodes |
| `mptPreviewOnly` | Boolean | verhindert Verwechslung mit echten Map-Nodes |
| `mptSourceType` | String | `basegame`, `map` oder `mod` |
| `uniqueId` | String | stabiler Join-Key zu `placeables.xml` |
| `xmlFilename` | String | Originalwert aus `placeables.xml#filename` |
| `modName` | String | Mod-Zuordnung, bei Nicht-Mods leer |
| `modPlaceableXml` | String | relativer XML-Pfad innerhalb des Mods |
| `placeablesXmlIndex` | Integer | UI-/Diagnosereferenz; nicht als dauerhafter Join-Key verwenden |

Optionale Attribute bleiben: `boughtWithFarmlandOverwrite`, `canBeDeletedOverwrite`, `farmId`, `displayName`, `nameL10nKey`.

### 2.3 Datenmodell

`self.placeablesCache` ist die einzige Datenquelle für UI, Status und Ladeaktionen. Jeder Cache-Eintrag besitzt mindestens:

```lua
{
    index = 0,
    key = "placeables.placeable(0)",
    uniqueId = "...",
    filename = "...",
    modName = "...",
    position = "x y z",
    rotation = "x y z",
    sourceType = "mod",
    resolvedXmlFilename = nil,
    status = {
        duplicateUniqueId = false,
        missingMod = false,
        missingXml = false,
        previewLoaded = false,
        transformChanged = false
    }
}
```

Zusätzliche Indizes: `self.placeablesByUniqueId`, `self.placeablesByRuntimeKey`, `self.previewNodesByUniqueId`, `self.previewNodesByRuntimeKey`, `self.modNames` und `self.validationIssues`. `uniqueId` bleibt der einzige Schlüssel für XML-Sync. Ein sitzungsinterner Runtime-Schlüssel hält Einträge mit fehlender oder doppelter `uniqueId` trotzdem ladbar und auswählbar.

### 2.4 Terrainadaptive Zaunvorschau

- `MPTFencePreview` fragt die Terrainhöhe für jeden erzeugten Pfosten und für beide Enden eines Panels separat ab.
- Panels verwenden die Höhendifferenz ihrer Terrain-Endpunkte für den vorhandenen `yOffset`-Shader.
- Gates bleiben starre Einheiten mit unveränderter Breite und werden am Terrain ihres Startpunkts verankert.
- Die Anpassung betrifft ausschliesslich die temporäre Geometrie. Segment-, Steuerpunkt- und XML-Koordinaten bleiben unverändert.
- Fehlt ein Terrain-Node oder schlägt die Höhenabfrage fehl, dienen die Y-Werte aus `placeables.xml` als Fallback.

## 3. Umsetzungsphasen

Jede Phase soll als eigener, lauffähiger Commit umgesetzt werden. Eine folgende Phase beginnt erst, wenn die Abnahmekriterien der vorherigen erfüllt sind.

### Phase 0 – Baseline und sofortige Sicherheitskorrekturen

Ziel: bekannte, risikoarme Fehler beseitigen und eine reproduzierbare Testbasis schaffen.

Betroffene Dateien:

- `Lua/ModPlaceableToolkit/ModPlaceableToolkit.lua`
- `Lua/ModPlaceableToolkit/Scenarios.md`

Aufgaben:

- `addPendingConfigEntry(uniqueId)` mit `table.find` deduplizieren.
- `saveToXML()` vor jedem Datei-I/O mit `if #self.pendingUniqueIds == 0 then return end` verlassen.
- `createNewUniqueId(node)`:
  - Node-Name mit `string.trim` normalisieren,
  - Pending-IDs und bereits im Scenegraph vorhandene Preplaced-IDs in die Belegtliste aufnehmen,
  - einen deterministischen Zusatz wie `#self.pendingUniqueIds` in den Seed aufnehmen.
- Vor jedem schreibenden XML-Zugriff zentral prüfen, ob `placeablesConfigFilename` gesetzt und ladbar ist.
- Den aktuell fest codierten `source("D:/LS25Workspace/repos/...")`-Pfad durch eine skriptrelative oder gemeinsam konfigurierte Auflösung ersetzen; ohne dies ist das Toolkit nicht aus dem aktuellen Repository portabel.
- Die Szenarien 1–3 mit konkreten manuellen Smoke-Tests ausfüllen.

Abnahme:

- Zwei Aufrufe von `addPendingConfigEntry` mit derselben ID erzeugen genau einen XML-Eintrag.
- Ein GE-Save ohne Pending-IDs öffnet oder verändert `placeables.xml` nicht.
- Zwei gleich benannte neue Preplaced-Nodes erhalten unterschiedliche IDs.
- Toolkit startet aus dem tatsächlichen Repositorypfad ohne lokale Pfadanpassung.

### Phase 1 – Cache und Statusmodell

Ziel: Lesen, Anzeigen, Validieren und Laden greifen auf dasselbe vollständige Modell zu.

Betroffene Dateien:

- neue Datei `Lua/ModPlaceableToolkit/MPTModules/MPTPlaceablesCache.lua`
- `Lua/ModPlaceableToolkit/ModPlaceableToolkit.lua`
- `Lua/ModPlaceableToolkit/MPTModules/M79Utils.lua`

Aufgaben:

- `loadPlaceablesCache(filename)` mit `XMLFile` implementieren; alle Placeable-Einträge lesen, einschließlich Basegame-, Map-, Mod- und `isPreplaced`-Einträgen.
- `sourceType` eindeutig bestimmen:
  - `$moddir$` oder `modName` → `mod`,
  - `$data`/`data/` → `basegame`,
  - `$mapdir$` oder relativer Map-Pfad → `map`,
  - `isPreplaced=true` zusätzlich als `isPreplaced` markieren und niemals als temporäre Mod-Vorschau behandeln.
- Doppelte und fehlende `uniqueId` beim Cache-Aufbau sammeln, nicht nur loggen.
- Mod-Liste deduplizieren und stabil alphabetisch sortieren.
- `getModPlaceableConfigEntries()` zunächst als Adapter auf den Cache umstellen; später entfernen.
- Status-Neuberechnung in `refreshCacheStatus()` bündeln und nach Reload, Import, Clear und Sync ausführen.
- Fehler als strukturierte Datensätze `{severity, code, uniqueId, message}` sammeln; Dialoge erst in der UI-Schicht erzeugen.

Abnahme:

- Anzahl der Cache-Einträge entspricht der Anzahl `placeables.placeable` in der XML.
- Einträge werden korrekt als `basegame`, `map`, `mod` und `isPreplaced` klassifiziert.
- Doppelte IDs, fehlende IDs und fehlende Mod-Ordner werden in einem Lauf vollständig gemeldet.
- Kein Validierungslauf bricht beim ersten fehlerhaften Eintrag ab.

### Phase 2 – Temporäre Preview-Struktur und Lifecycle

Ziel: temporäre Nodes sind eindeutig, gruppiert, nicht speicherbar und mit einer Aktion vollständig entfernbar.

Betroffene Dateien:

- neue Datei `Lua/ModPlaceableToolkit/MPTModules/MPTPreviewManager.lua`
- `Lua/ModPlaceableToolkit/ModPlaceableToolkit.lua`
- `Lua/ModPlaceableToolkit/MPTModules/M79Utils.lua`

Aufgaben:

- Konstanten `TEMP_ROOT_NAME`, `PREVIEW_PREFIX` und Attributnamen zentral definieren.
- `getOrCreateTemporaryRoot()`, `getOrCreateSourceGroup(entry)` und `iteratePreviewNodes(callback)` implementieren.
- `createWrapperUnderModPlacables` in `createPreviewNode(entry, i3dRef)` überführen und alle festgelegten Attribute setzen.
- Root mit `excludeFromSave(..., true)` schützen; Capability per `type(excludeFromSave) == "function"` prüfen und andernfalls deutlich warnen.
- `clearTemporaryPreviewNodes(requireConfirmation)` implementieren:
  - nur den eindeutig markierten temporären Root löschen,
  - Debug-Listener vorher entfernen,
  - Cache/Node-Indizes leeren,
  - UI-Status aktualisieren.
- Release-Check `validateNoTemporaryPreviewNodes()` implementieren. Ergebnis ist rot/fehlerhaft, sobald markierte Preview-Nodes existieren.
- Bestehende Funktionen (`existsWrapper`, Update all, Validation) auf rekursive Preview-Traversierung umstellen.
- Legacy-Root `ModPlaceables` nur lesen und in der Validierung als `LEGACY_PREVIEW_ROOT` melden.

Abnahme:

- Neue Mod-Vorschauen landen unter `.../Mods/<ModName>/mptPreview_*`.
- Basegame-/Map-Einträge können später dieselbe Struktur nutzen, ohne Sonderlogik im Iterator.
- Speichern der I3D übernimmt den temporären Root nicht, sofern die API verfügbar ist.
- „Clear Preview Nodes“ löscht ausschließlich markierte Vorschau-Nodes; echte `preplaced_*`-Nodes bleiben erhalten.
- Release-Validierung ist nach Clear grün und bei mindestens einer Vorschau rot.

### Phase 3 – Robuste Pfad-, Parent- und I3D-Auflösung

Ziel: Vorschau-Laden funktioniert für die in der Analyse genannten Pfadvarianten und Child-Placeables.

Betroffene Dateien:

- neue Datei `Lua/ModPlaceableToolkit/MPTModules/MPTPathResolver.lua`
- `Lua/ModPlaceableToolkit/MPTModules/M79Utils.lua`
- `Lua/ModPlaceableToolkit/MPTModules/MPTPreviewManager.lua`

Aufgaben:

- Eine zentrale Funktion `resolvePlaceableXml(entry, context)` mit folgender Reihenfolge implementieren:
  1. direkter/absoluter existierender Pfad,
  2. `$moddir$<ModName>/...` über `modExtractFolder`,
  3. `g_modNameToDirectory[modName]`,
  4. bekannte StoreItem-Zuordnung, falls im Editor verfügbar,
  5. `$mapdir$` relativ zum Map-Mod-Root,
  6. `$data`/`data/` relativ zum Game-Pfad,
  7. relative Datei zum passenden Source-Root.
- `resolveModDirPath`, `resolveMapDirPath` und Diagnoseausgabe mit allen geprüften Kandidaten ergänzen.
- `resolvePlaceableDefinition(xmlPath)` rekursiv implementieren:
  - `placeable.parentFile#xmlFilename` auflösen,
  - Zyklenerkennung und maximale Rekursionstiefe vorsehen,
  - I3D-Datei vom Parent erben,
  - `placeable.parentFile.attributes.set` auswerten,
  - referenzierte `placeable.deletedNodes.deletedNode#node` sammeln.
- Nach Laden der I3D die gesammelten Child-Nodes relativ zur geladenen Referenz entfernen; nicht gefundene Node-Pfade als Warnung sammeln.
- `loadXmlAndImportI3dNode` durch den Resolver ersetzen und keine Pfadlogik mehr direkt in UI-/Importfunktionen halten.

Abnahme:

- Je ein Testfall für `$moddir$`, `$data`, `$mapdir$`, absoluten und relativen Pfad lädt oder liefert eine präzise Kandidatenliste als Fehler.
- Ein Child-Placeable übernimmt die Parent-I3D und entfernt konfigurierte `deletedNodes` sichtbar korrekt.
- Parent-Zyklen führen zu einer kontrollierten Fehlermeldung statt Rekursion ohne Ende.
- Fehlender Extract-Mod verhindert nicht das Laden anderer Einträge.

### Phase 4 – Haupt-GUI und Arbeitsabläufe

Ziel: der bisherige Button-Dialog wird zur zentralen Übersicht für XML, Mods, Placeables und Vorschauen.

Betroffene Dateien:

- neue Datei `Lua/ModPlaceableToolkit/MPTModules/MPTUI.lua`
- `Lua/ModPlaceableToolkit/ModPlaceableToolkit.lua`

Geplantes Layout:

```text
[Reload] [Andere XML öffnen] [Load Preview] [Sync selected] [Sync all]
[Clear Preview Nodes] [Validate] [Dependencies] [Debug Draw]

Mods/Quellen                   Placeables
┌────────────────────┐         ┌──────────────────────────────────────────┐
│ All                │         │ Status | Name | uniqueId | filename      │
│ Basegame           │         │ ...                                      │
│ Map                │         │ ...                                      │
│ FS25_ModA          │         │ ...                                      │
└────────────────────┘         └──────────────────────────────────────────┘
Status: 42 Einträge | 8 Vorschauen | 2 Fehler | 3 Warnungen
```

Aufgaben:

- Bestehende Pfad-Settings in einen einklappbaren/oberen Settings-Bereich übernehmen.
- `UIList` für Quellen/Mods und `UITree` für Placeables verwenden.
- Filter `All`, `Basegame`, `Map` und je Mod bereitstellen.
- Statusfarben festlegen:
  - rot: Quelle/XML fehlt oder doppelte/fehlende ID,
  - orange: Preview nicht geladen oder Dependency fehlt,
  - grün: Preview geladen und synchron,
  - blau/markiert: aktuelle Auswahl.
- Toolbar-Aktionen klar trennen:
  - `Reload XML` verändert den Scenegraph nicht,
  - beim Toolkit-Start werden alle ladbaren Einträge geladen; `Load Preview` lädt einen zuvor fehlgeschlagenen oder nachträglich ausgewählten Eintrag erneut,
  - `Sync selected` schreibt nur Transformdaten des ausgewählten Preview-Nodes,
  - `Sync all` schreibt alle gültigen geladenen Preview-Nodes,
  - `Clear Preview Nodes` verändert die XML nicht.
- Zeilenauswahl über den Runtime-Schlüssel auf Node abbilden und `M79Utils.selectAndRefresh` aufrufen; `uniqueId` wird ausschließlich für eindeutigen XML-Sync vorausgesetzt.
- Aktionen, die XML schreiben oder Nodes löschen, mit Ergebniszusammenfassung abschließen.
- Beim Import eines neuen Mod-Placeables fehlende Dependency hinzufügen, aber die eigene Map-Mod-ID ausschließen.
- Überflüssige Dependencies nur warnen und niemals ohne explizite Bestätigung löschen.

Abnahme:

- Reload, Filter, Auswahl und Jump/Select funktionieren ohne Scenegraph-Neuaufbau.
- Fehlender Mod/fehlende Datei ist in der Liste sichtbar und blockiert andere Einträge nicht.
- Clear löscht keine XML-Einträge; Sync löscht keine Scenegraph-Nodes.
- Alle Toolbar-Aktionen aktualisieren Statuszeile und Listenfarben konsistent.
- Eigene Map-Mod-ID wird nicht als Dependency hinzugefügt.

### Phase 5 – Validierung, XML-Sicherheit und Release-Workflow

Ziel: Änderungen sind nachvollziehbar und ein Release mit verbliebenen Vorschau-Nodes wird zuverlässig erkannt.

Betroffene Dateien:

- neue Datei `Lua/ModPlaceableToolkit/MPTModules/MPTValidation.lua`
- `Lua/ModPlaceableToolkit/ModPlaceableToolkit.lua`
- `Lua/ModPlaceableToolkit/README.md`
- `Lua/ModPlaceableToolkit/Scenarios.md`

Aufgaben:

- Bestehende Preplaced- und Mod-Validierung in einen zweiphasigen Ablauf überführen:
  1. read-only Scan aller Probleme,
  2. optionale, einzeln bestätigte Reparaturen.
- Validierungsregeln mindestens für folgende Codes implementieren:
  - `TEMP_PREVIEWS_PRESENT`, `LEGACY_PREVIEW_ROOT`,
  - `MISSING_UNIQUE_ID`, `DUPLICATE_UNIQUE_ID`,
  - `MISSING_MOD`, `MISSING_XML`, `UNRESOLVED_I3D`,
  - `MISSING_PREVIEW`, `ORPHAN_PREVIEW`, `TRANSFORM_CHANGED`,
  - `MISSING_DEPENDENCY`, `UNUSED_DEPENDENCY`.
- `upsertPlaceableByUniqueIdXML` weiter als gezielten Upsert behalten. Optionalattribute bei einem bestehenden Eintrag nur dann aktualisieren, wenn die UI ausdrücklich „Metadaten synchronisieren“ ausführt; normaler Transform-Sync schreibt ausschließlich Position/Rotation.
- Vor jeder schreibenden Placeables-Operation das zentrale `createPlaceablesXmlBackup()` verwenden (`placeables_bak_<timestamp>.xml`). Der Backup-Ordner ist konfigurierbar; pro Ordner bleiben höchstens zehn Toolkit-Backups erhalten. Für die erste Version ist keine Vollrewrite-Funktion vorgesehen.
- Nach Sync eine Zusammenfassung mit `updated`, `unchanged`, `skipped`, `failed` ausgeben.
- README auf den temporären Workflow umstellen; „unsichtbar machen“ nicht mehr als Release-Alternative empfehlen.
- Manuelle Regressionstests in `Scenarios.md` dokumentieren.

Abnahme:

- Validierung zeigt alle Probleme gesammelt und verändert ohne Reparaturbestätigung weder XML noch Scenegraph.
- Normaler Sync ändert bei vorhandenen Einträgen ausschließlich `position` und `rotation`.
- Ein fehlgeschlagener Eintrag verhindert nicht den Sync weiterer gültiger Einträge.
- Release-Szenario endet erst dann fehlerfrei, wenn alle temporären/Legacy-Vorschauen entfernt sind.
- README beschreibt dieselben Root-Namen, Attribute und Aktionen wie der Code.

### Phase 6 – Optionales Debug-Rendering

Ziel: räumliche Abweichungen werden sichtbar, ohne den Kernworkflow zu beeinflussen.

Status: implementiert und am 2026-07-29 mit T15 im GE abgenommen.

Betroffene Dateien:

- neue Datei `Lua/ModPlaceableToolkit/MPTModules/MPTDebugRenderer.lua`
- `Lua/ModPlaceableToolkit/MPTModules/MPTUI.lua`
- `Lua/ModPlaceableToolkit/ModPlaceableToolkit.lua`

Aufgaben:

- Debug-Cache aus den geladenen Toolkit-Einträgen und ihren temporären beziehungsweise echten Preplaced-Nodes aufbauen.
- OBB ohne `dynamicallyLoadedPart`-Dekorationen, kontrastreich hinterlegtes Placeable-Namenslabel, Auswahlhervorhebung und Linie zwischen XML- und aktueller Position implementieren.
- Normale Zäune und Stallzäune mit der bestehenden terrainadaptiven cyan-blauen Segmentumrandung statt einer Gesamt-OBB zeichnen; RiceFields erhalten keine XML-Positionslinie.
- Listener bei Clear, Dialog-Close, Dateiwechsel und Script-Reload sicher entfernen.
- Cache nach Laden, Sync, Transform-/Auswahlwechsel gezielt invalidieren.
- Debug-Fehler dürfen Laden und XML-Sync nicht blockieren.

Abnahme:

- Debug Draw zeigt geladene normale Vorschauen und echte Preplaced-Gebäude ohne `dynamicallyLoadedPart`-Dekorationen in der OBB; Fence-Umrandungen bleiben segmentbasiert.
- Ausgewählter Eintrag ist eindeutig hervorgehoben.
- Nach Clear oder Dialog-Close bleibt kein Draw-Listener aktiv.
- Deaktiviertes Debug Draw hat keinen Einfluss auf Preview- und Sync-Funktionen.

## 4. Empfohlene Modulaufteilung

Die aktuelle Hauptdatei enthält UI, Preplaced-Logik, Pfadauflösung, Preview-Lifecycle, XML-Sync, Validierung und Dependencies. Ohne vollständige Plugin-Architektur sollte sie in kleine, explizit geladene Module geteilt werden:

| Modul | Verantwortung |
| --- | --- |
| `ModPlaceableToolkit.lua` | Lifecycle, Settings, Orchestrierung, bestehender Preplaced-Workflow |
| `M79Utils.lua` | kleine generische GE-/String-/XML-Helfer |
| `MPTPlaceablesCache.lua` | XML lesen, Cache/Indizes und Statusgrundlage |
| `MPTPathResolver.lua` | Source-, Parent-, I3D- und Capability-Auflösung |
| `MPTPreviewManager.lua` | Root/Gruppen, Nodes laden, Attribute, Traversierung, Clear |
| `MPTFencePreview.lua` | `newFence`- und `husbandryFence`-Segmente lesen und temporäre Zaun-/Tor-Geometrie erzeugen |
| `MPTPlaceableCreator.lua` | neue Mod-Placeables und echte referenzierte/importierte Preplaced-Placeables erstellen |
| `MPTValidation.lua` | read-only Regeln und strukturierter Report |
| `MPTUI.lua` | Widgets, Filter, Auswahlmapping, Toolbar-Aktionen |
| `MPTDebugRenderer.lua` | optionaler Draw-Listener und Debug-Cache |

Die Module erhalten den Toolkit-Kontext explizit oder werden als Tabellen mit Funktionen geladen. Globale Zustände außer dem bestehenden Dialog-Handle sollen vermieden werden.

## 5. Testmatrix

Die Tests müssen im GIANTS Editor mit einer versionierten Test-Map und einer Kopie ihrer `placeables.xml` laufen.

| ID | Testfall | Erwartung |
| --- | --- | --- |
| T01 | GE-Save ohne Pending-IDs | XML unverändert |
| T02 | Pending-ID doppelt hinzufügen | genau ein `isPreplaced`-Eintrag |
| T03 | zwei gleich benannte Preplaced-Nodes | unterschiedliche `uniqueId` |
| T04 | XML mit Basegame, Map, Mod, Preplaced | korrekte Cache-Klassifikation |
| T05 | entpackter Mod vorhanden | Preview wird unter richtiger Mod-Gruppe geladen |
| T06 | Mod-Ordner fehlt | roter Status, übrige Einträge laden weiter |
| T07 | Parent-Placeable mit `deletedNodes` | Parent-I3D korrekt, Child-Nodes entfernt |
| T08 | Preview verschieben und Sync selected | nur zugehörige Position/Rotation geändert |
| T09 | Sync all mit einem defekten Node | gültige Nodes aktualisiert, Fehler zusammengefasst |
| T10 | doppelte/fehlende `uniqueId` | alle Probleme in einem Report |
| T11 | Clear Preview Nodes | Preview-Root weg, XML und `preplaced_*` unverändert |
| T12 | I3D speichern bei Preview-Root | temporärer Root nicht gespeichert |
| T13 | fehlende Dependency beim Import | Dependency ergänzt, eigene Map ausgeschlossen |
| T14 | ungenutzte Dependency | Warnung in der Validierung; `Update Dependencies` entfernt den Eintrag |
| T15 | Debug Draw an, dann Clear/Close | Listener sicher entfernt |
| T16 | Zaunvorschau auf unebenem Terrain | Pfosten, Panels und Gates terrainadaptiv; XML unverändert |
| T17 | Mod-Placeable aus entpacktem Mod hinzufügen | Backup, neuer XML-Eintrag, Dependency und temporäre Vorschau korrekt |
| T18 | referenziertes Preplaced unter bestätigtem Parent | I3D-Referenz, Attribute, direkt gesicherter `isPreplaced`-Eintrag, Tree-Refresh und Auswahl korrekt |
| T19 | importiertes Preplaced unter bestätigtem Parent | importierte Geometrie, Attribute, direkt gesicherter `isPreplaced`-Eintrag, Tree-Refresh und Auswahl korrekt |
| T20 | Creator-Usability | XML-Reihenfolge, getrennte letzte Pfade und reduzierte Erfolgsdialoge korrekt |
| T21 | `Save Selected Changes` mit echtem Preplaced | `position`/`rotation` werden im `isPreplaced="true"`-Eintrag nicht angelegt; `boughtWithFarmlandOverwrite` wird mit Backup synchronisiert |
| T22 | eigener Backup-Ordner und Aufbewahrung | Backup entsteht im gewählten Ordner; höchstens zehn Toolkit-Backups bleiben erhalten |

Für T08/T09 wird vor und nach dem Lauf ein Text-Diff der XML geprüft. Neben `position` und `rotation` dürfen bei bestehenden Einträgen keine Attribute oder Sub-Tags verändert werden.

## 6. Reihenfolge, Aufwand und Meilensteine

Grobe Größenordnung in fokussierten Entwicklungstagen inklusive manueller GE-Tests:

| Meilenstein | Phasen | Aufwand | Ergebnis |
| --- | ---: | ---: | --- |
| M1 Stabiler Bestand | 0 | 0,5–1 Tag | sichere Pending-/Save-/ID-Basis |
| M2 Daten und Lifecycle | 1–2 | 2–4 Tage | Cache, eindeutige Preview-Struktur, Clear/Release-Check |
| M3 Robustes Laden | 3 | 2–4 Tage | Pfadvarianten, Parent-Placeables, `deletedNodes` |
| M4 Bedienbarer Workflow | 4 | 2–4 Tage | Mod-/Placeable-Listen, Filter, Auswahl, Load/Sync/Clear |
| M5 Release-tauglich | 5 | 1,5–3 Tage | Sammelvalidierung, sichere XML-Regeln, Doku/Regression |
| M6 Komfort | 6 | 1–2 Tage | optionales Debug-Rendering |

Gesamt für den Kernumfang M1–M5: etwa 8–16 Entwicklungstage. M6 ist implementiert und mit T15 sowie T29 im GE abgenommen.

## 7. Definition of Done für Version 1

Version 1 ist abgeschlossen, wenn:

- M1–M5 vollständig abgenommen sind,
- alle Testfälle T01–T22 dokumentiert durchgeführt wurden,
- keine temporären Nodes unter dem GIANTS-Präfix `preplaced_` erzeugt werden,
- `placeables.xml` bei Transform-Sync keine unerwarteten Änderungen zeigt,
- fehlende Mods/Dateien als Einzelfehler behandelt werden und Batch-Aktionen fortlaufen,
- ein einziger Clear-Befehl alle markierten Vorschau-Nodes entfernt,
- die Release-Validierung verbliebene Preview- und Legacy-Nodes erkennt,
- README und Szenarien den tatsächlich implementierten Workflow beschreiben.

## 8. Erster konkreter Implementierungs-Sprint

Der erste Sprint sollte bewusst nur M1 und den Datenkern von M2 umfassen:

1. Pending-Deduplizierung und `saveToXML`-Early-Return.
2. Unique-ID-Belegtliste aus XML, Pending und Scenegraph.
3. portablen Include-Pfad für `M79Utils.lua` herstellen.
4. `MPTPlaceablesCache.lua` anlegen und vollständige XML-Einträge lesen.
5. Cache-Indizes, Source-Klassifikation und strukturierte Fehlerliste ergänzen.
6. Bestehendes `getModPlaceableConfigEntries()` auf den Cache adaptieren.
7. T01–T04 im GIANTS Editor ausführen und Ergebnisse in `Scenarios.md` festhalten.

Damit ist die Grundlage stabil, bevor Scenegraph-Struktur und GUI gleichzeitig verändert werden.
