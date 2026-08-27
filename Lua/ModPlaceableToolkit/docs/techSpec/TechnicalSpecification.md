# Technische Spezifikation – ModPlaceableToolkit

Stand: 2026-08-27

Dieses Dokument beschreibt die verbindliche technische Struktur des gesamten Toolkits. Die ausführliche Zaunlogik steht getrennt in [FenceTechnicalSpecification.md](FenceTechnicalSpecification.md). Aktuelle Einschränkungen stehen in [Restrictions.md](Restrictions.md), offene Arbeiten in [Tasks.md](Tasks.md).

Der Stand wurde am 2026-08-27 direkt mit `ModPlaceableToolkit.lua`, allen 19 Produktionsmodulen unter `MPTModules` und den 41 in `Lua/Testing/Test.lua` registrierten Smoke-Tests abgeglichen. Dabei wurde kein neuer GE-Testlauf ausgeführt; der letzte dokumentierte Referenzlauf vom 2026-08-26 endete mit `41 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

## Zweck und Datenhoheit

Das Toolkit verwaltet Placeables einer FS25-Map im GIANTS Editor. Dauerhafte Datenquellen sind:

- die Map-`placeables.xml`,
- die `modDesc.xml` mit ihren Dependencies,
- echte Preplaced-Nodes in der Map-I3D.

Geladene Basegame-, Map- und Mod-Placeables dienen dagegen als temporäre Arbeitsvorschauen. Sie dürfen nicht als dauerhafte Map-Inhalte behandelt werden. Die einzige Ausnahme bilden echte GIANTS-Preplaced-Placeables mit `isPreplaced="true"` und einem zugehörigen Scenegraph-Node.

Das Toolkit verändert XML-Dateien gezielt. Ein vollständiges Neuschreiben der `placeables.xml` ist nicht vorgesehen.

## Start und Konfiguration

Die Map-Konfiguration wird aus dem aktuellen Map-Kontext geladen. Die `placeables.xml` wird normalerweise über die `modDesc.xml` ermittelt; die manuelle Auswahl ist ein Fallback. Map-spezifisch gespeichert werden unter anderem:

- Extracted-Mod-Ordner,
- `placeables.xml`, `modDesc.xml` und Backup-Ordner,
- zuletzt verwendete Importpfade,
- Jump-to-Einstellungen und aktiver Toolbar-Reiter,
- Fenster- und Dialogpositionen.

Beim Öffnen erscheint zuerst das Hauptfenster. Danach werden Placeables, dynamische Teile und Stallzäune schrittweise mit Fortschrittsdialog geladen. Validierungswarnungen, die erst durch diesen Ladevorgang aufgelöst werden können, werden bis zu dessen Abschluss zurückgestellt.

## Modulstruktur

`ModPlaceableToolkit.lua` lädt die GIANTS-Grundlagen und koordiniert UI, Lebenszyklus und fachliche Aktionen. Die Fachlogik ist auf Module unter `MPTModules` verteilt:

| Modul | Verantwortung |
| --- | --- |
| `M79Utils` | gemeinsame Pfad-, String-, Vektor- und Scenegraph-Helfer |
| `MPTDialog`, `MPTUI` | Dialoge, Widgets, Tree, Filter, Status und Auswahl |
| `MPTPlaceableMetadata` | XML- und Scenegraph-Metadaten |
| `MPTPlaceablesCache` | vollständiges Cache- und Statusmodell der `placeables.xml` |
| `MPTPathResolver` | Quellen-, Parent-, I3D- und Icon-Auflösung |
| `MPTPreviewManager` | temporäre Root-Struktur, Preview-Indizes und Lifecycle |
| `MPTFencePreview`, `MPTFenceSegmentEditor` | Zaunmodell, Geometrie und Segmentaktionen |
| `MPTFenceCatalog`, `MPTFenceGateCatalog`, `MPTFenceGateEditor` | Zaun-/Gate-Kataloge und Gate-Einfügen |
| `MPTRiceFieldPreview` | RiceField-Konturen und Pumpenvorschau |
| `MPTDebugRenderer` | OBBs, Labels, Auswahl- und Fence-Diagnose |
| `MPTValidation` | read-only Prüfungen und strukturierte Befunde |
| `MPTXmlTransaction` | Snapshot, Backup, atomare Änderung, Rollback und Nachverifikation |
| `MPTPlaceableCreator` | Placeables und Preplaced-Objekte hinzufügen oder konvertieren |
| `MPTSavegameImporter` | Savegame-Vorschau, Zuordnung und Import |
| `MPTPlaceableDeleter` | atomare Löschung und Preview-/Dependency-Nachführung |

GIANTS-Module, die in derselben Lua-Sitzung nicht sicher erneut geladen werden können, werden nur bei fehlender globaler Instanz eingebunden.

## Cache- und Identitätsmodell

`placeablesCache` ist die fachliche Quelle für UI, Status, Validierung und Ladeaktionen. Jeder XML-Eintrag erhält mindestens:

- XML-Index und XML-Key,
- `runtimeKey` für die laufende Sitzung,
- vollständige `uniqueId`,
- `filename`, `modName`, Position und Rotation,
- `sourceType` als `basegame`, `map` oder `mod`,
- Preplaced-, Fence-, RiceField- und Statusinformationen.

`uniqueId` ist der dauerhafte Join-Key. Der Runtime-Key hält auch Einträge mit fehlender oder kollidierender ID adressierbar, darf aber nicht als dauerhafte Identität geschrieben werden. Generierte `placeable...`- und `preplaced_...`-IDs werden für Savegame-Zuordnung zusätzlich über ihr 32-stelliges Hashsuffix verglichen. Benutzerdefinierte IDs werden vollständig verglichen.

Zusätzliche Indizes ordnen Cache-Einträge, Previews und Scenegraph-Nodes über `uniqueId` und Runtime-Key zu. Nach XML-Neunummerierungen werden Runtime-Keys rekursiv in betroffenen Preview-Unterbäumen nachgeführt.

## Quellen- und Pfadauflösung

Die Auflösung erfolgt deterministisch und liefert bei Fehlschlag die geprüften Kandidaten. Unterstützt werden:

1. existierende absolute oder direkte Pfade,
2. `$moddir$<ModName>/...` über den Extracted-Mod-Ordner,
3. bekannte Mod-Verzeichnisse,
4. `$mapdir$` und map-relative Pfade,
5. `$data` und `$dataS` relativ zum Spielverzeichnis,
6. relative Pfade zum jeweiligen Quellen- oder XML-Ordner.

Placeable-Definitionen dürfen `parentFile`-Ketten bis zu einer maximalen Auflösungstiefe von 16 Ebenen verwenden. Geerbte Attribute, I3D-Dateien und `deletedNodes` werden kontrolliert aufgelöst; Zyklen, überschrittene Tiefe und nicht auflösbare Dateien führen zu strukturierten Fehlern statt Teilimporten. Dynamisch geladene Teile werden nur zur Visualisierung eingebunden.

## Temporäre Scenegraph-Struktur

Der Root `ModPlaceableToolkit_Temporary` ist eindeutig als temporär und nicht speicherbar markiert. Darunter werden Quellen getrennt:

```text
ModPlaceableToolkit_Temporary
├── Basegame
├── Map
├── Mods
│   └── <ModName>
└── Fences
```

Normale Vorschauen verwenden den Präfix `mptPreview_`. Der Präfix `preplaced_` bleibt echten GIANTS-Preplaced-Nodes vorbehalten. Preview-Nodes besitzen typisierte Attribute für Identität, Quelle, XML-Zuordnung und editierbare Metadaten. Optionale Boolean-Werte werden nur angelegt, wenn der XML-Wert ausdrücklich vorhanden ist.

`Clear All Previews` entfernt ausschliesslich eindeutig markierte temporäre Nodes. Vor dem Löschen werden offene Transform- und Fencepoint-Änderungen erkannt; Speichern und Verwerfen benötigen den jeweils vorgesehenen sicheren Ablauf. Debug-Listener und Preview-Indizes werden gemeinsam bereinigt.

## UI- und Auswahlmodell

Die Oberfläche zeigt Quellenfilter und einen gemeinsamen Placeable-Tree. Die Aktionsbereiche `Placeables`, `Fence` und `Advanced` teilen sich die zentralen Daten-, Speicher- und Bereinigungsaktionen.

Tree und Scenegraph sind bidirektional synchronisiert. Auswahlzustände werden über fachliche Schlüssel erfasst und nach partiellen oder vollständigen Neuaufbauten wiederhergestellt. Verzögerte Auswahlaufträge dürfen eine spätere Benutzerauswahl nicht überschreiben. Zaununterbäume werden nur für den betroffenen Eintrag neu aufgebaut; globale Refreshes bleiben globalen Strukturänderungen vorbehalten.

## Schreiben und Transaktionen

Schreibende Änderungen an der `placeables.xml` verwenden `MPTXmlTransaction.execute` in dieser Reihenfolge:

1. **Preflight:** Pfad, fachliche Identität, Snapshot und Aktionsvoraussetzungen prüfen.
2. **Backup:** Sicherung der noch unveränderten Quelldatei anlegen.
3. **Revalidate:** unmittelbar vor dem Schreiben Dateistand und fachliche Voraussetzungen erneut prüfen.
4. **Write:** Änderung anwenden und XML speichern.
5. **Verify:** Datei neu lesen und erwartete Änderungen sowie unveränderte Daten prüfen.

Ein automatischer Rollback aus dem Backup erfolgt nur, wenn **Write** oder **Verify** fehlschlägt. Fehler vor dem Schreibzugriff verändern die Quelldatei nicht. Anschliessend werden Cache, Preview, Tree und Auswahl gezielt aktualisiert.

Toolkit-Einstellungen und der Dependency-Abgleich der `modDesc.xml` verwenden eigene verifizierte Speicherpfade und sind nicht Teil der `placeables.xml`-Transaktion.

`Save Selected Changes` und `Save All Changes` schreiben normale Placeable-Transforms, editierbare Metadaten und zulässige Fencepoint-Änderungen. Bei echten Preplaced-Einträgen werden keine `position`- oder `rotation`-Attribute erzeugt. Unbekannte Attribute und Subelemente bleiben erhalten.

## Preplaced- und Savegame-Workflow

Echte Preplaced-Placeables bestehen aus einem passenden Scenegraph-Node und einem `isPreplaced="true"`-Eintrag. Vor Importen wird ihre Synchronität geprüft. Fehlende oder doppelte IDs, verwaiste Gegenstücke und Identitätskollisionen sperren den Import.

Ein Scenegraph-Preplaced ohne XML kann aus seinen unterstützten Benutzerattributen rekonstruiert werden. Ein XML-only-Preplaced kann mangels Geometrie und Transform nicht sicher rekonstruiert werden und darf nur nach Bestätigung aus der XML entfernt werden.

Das manuelle Hinzufügen eines Placeables bietet keine Spielkonfiguration. Konfigurierte Placeables werden deshalb über den Savegame-Import übernommen. Der Import filtert savegamespezifische Daten, bewahrt fachliche Subelemente, erkennt Map-eigene Pfade und ergänzt erforderliche Mod-Dependencies.

## Validierung und Dependencies

Validierung ist grundsätzlich read-only. Reparaturen oder Löschungen werden als getrennte, bestätigte Transaktionen ausgeführt. Gesammelt werden unter anderem:

- fehlende, doppelte oder kollidierende IDs,
- fehlende Mods, XMLs, I3Ds oder Previews,
- unauflösbare Parent-Ketten,
- abweichende Transforms und Metadaten,
- inkonsistente Preplaced-Zuordnungen,
- fehlende oder ungültige Fence- und Husbandry-Fence-Segmentkoordinaten (`FENCE_SEGMENT_COORDINATES_INVALID` beziehungsweise `HUSBANDRY_FENCE_SEGMENT_COORDINATES_INVALID`),
- verbliebene temporäre Vorschauen vor einem Release.

Die Validierung verlangt keine fortlaufende XML-Reihenfolge und keine durchgehend verbundene Segmentkette. Getrennte oder ungeordnet gespeicherte Zaunläufe sind zulässig; ihre Topologie wird für die Vorschau aus den Koordinaten ermittelt.

Der Dependency-Abgleich berücksichtigt Referenzen aus `placeables.xml` und der benachbarten `vehicles.xml`. Er ergänzt fehlende Mods und entfernt leere Einträge, Duplikate, die eigene Map-Mod-Abhängigkeit sowie eine ausdrücklich als löschbar erkannte Mod-Abhängigkeit nur dann, wenn weder Placeables noch Vehicles sie noch verwenden. Andere bestehende oder unbekannte Dependencies bleiben erhalten.

## Nicht-Ziele

- Temporäre Vorschauen dauerhaft in der Map-I3D speichern.
- Die `placeables.xml` ohne Not vollständig neu schreiben.
- Spielkonfigurationen im manuellen Add-Dialog nachbilden.
- Mehrdeutige Identitäten, Pfade oder Zauntopologien automatisch erraten.
- Fehlerhafte XML-Strukturen durch erfundene Geometrie oder Koordinaten ersetzen.
