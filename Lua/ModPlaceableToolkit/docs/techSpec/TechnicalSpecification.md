# Technische Spezifikation – ModPlaceableToolkit

Stand der Quellprüfung 2026-12-20 auf `5575265`

Dieses Dokument beschreibt die verbindliche technische Struktur des gesamten Toolkits. Die ausführliche Zaunlogik steht getrennt in [FenceTechnicalSpecification.md](FenceTechnicalSpecification.md). Aktuelle Einschränkungen stehen in [Restrictions.md](Restrictions.md), offene Arbeiten in [Tasks.md](Tasks.md).

Die [historische Abnahme der früheren Ausgabe 1.0.0](Archive/ManualTestChecklist_T77-T87.md#abschluss) vom 19. Dezember 2026 belegt T79, T81 und einen vollständigen GE-Smoke-Lauf mit 44 bestandenen Tests. Der damalige Quellstand registrierte 45 Smoke-Tests einschliesslich des neuen Tests für Toleranz und Zeichenreihenfolge bei Zaunüberlappungen. Aktuelle GE-Prüfaufträge stehen in der [aktiven Testcheckliste](ManualTestChecklist.md).

## Zweck und Datenhoheit

Das Toolkit verwaltet Placeables einer FS25-Map im GIANTS Editor. Dauerhafte Datenquellen sind:

- die Map-`placeables.xml`,
- die `modDesc.xml` mit ihren Dependencies,
- echte Preplaced-Nodes in der Map-I3D.

Geladene Basegame-, Map- und Mod-Placeables dienen dagegen als temporäre Arbeitsvorschauen. Sie dürfen nicht als dauerhafte Map-Inhalte behandelt werden. Die einzige Ausnahme bilden echte GIANTS-Preplaced-Placeables mit `isPreplaced="true"` und einem zugehörigen Scenegraph-Node.

Das Toolkit verändert XML-Dateien gezielt. Ein vollständiges Neuschreiben der `placeables.xml` ist nicht vorgesehen.

## Start und Konfiguration

Die Map-Konfiguration wird aus dem aktuellen Map-Kontext geladen. Die `placeables.xml` wird normalerweise über die `modDesc.xml` ermittelt. Eine bestätigte externe Arbeitskopie ohne eigene `modDesc.xml` gilt nur für die Sitzung. Der Profilpfad der Karten-XML bleibt erhalten. Beim Schliessen werden die temporären Vorschauen der Kopie entfernt. Der Abgleich der Mod-Abhängigkeiten setzt weiterhin eine eindeutige Kartenzuordnung voraus.

Map-spezifisch gespeichert werden unter anderem:

- Mod-Ordner für ZIPs und entpackte Mods,
- `placeables.xml`, `modDesc.xml` und Backup-Ordner,
- zuletzt verwendete Importpfade,
- Jump-to-Einstellungen und aktiver Toolbar-Reiter,
- Fenster- und Dialogpositionen.

Beim Öffnen erscheint zuerst das Hauptfenster. Danach werden Placeables, dynamische Teile und Stallzäune schrittweise mit Fortschrittsdialog geladen. Validierungswarnungen, die erst durch diesen Ladevorgang aufgelöst werden können, werden bis zu dessen Abschluss zurückgestellt.

### Settings-Persistenz und Map-Zuordnung

Die Einstellungen liegen versionsübergreifend in `%LOCALAPPDATA%\ModPlaceableToolkit\modPlaceableToolkit.xml`. Fehlt die gemeinsame Datei, kopiert das Toolkit beim ersten Start die vorhandene Datei aus dem aktuellen GE-Profil. Ohne passendes Kartenprofil gelten die Standardwerte.

Jedes Profil wird unter `settings.maps.map` mit `#id` und `#sceneFilename` gespeichert. Die Zuordnung erfolgt zuerst über den normalisierten vollständigen Map-I3D-Pfad. Ist der gespeicherte Pfad nach einer Verschiebung nicht mehr verfügbar, darf die eindeutige `modDesc.maps.map#id` als Fallback dienen. Ein Profil ohne eindeutige Pfad- oder Map-ID-Zuordnung wird nicht geraten.

Map-spezifisch gespeichert werden:

- `modExtractFolder`, `placeablesConfigFilename`, `backupFolder` und `modDescFilename`,
- die zuletzt verwendeten Verzeichnisse der einzelnen XML-Auswahldialoge,
- `autoJump`, `autoJumpFencePoints`, `autoPanelLength` und `toolbarTab`,
- Dialogversatz sowie Position und Grösse des Hauptfensters.

Dialog- und Fenstergeometrie werden kompakt als Attribute der jeweiligen Profilelemente geschrieben. Vor jedem Speichern liest das Toolkit den vorhandenen Profilbestand erneut ein. Damit werden Profile anderer Maps nicht verworfen, wenn mehrere GE-Instanzen parallel arbeiten.

## Modulstruktur

`ModPlaceableToolkit.lua` lädt die GIANTS-Grundlagen und koordiniert UI, Lebenszyklus und fachliche Aktionen. Die Fachlogik ist auf Module unter `MPTModules` verteilt:

| Modul | Verantwortung |
| --- | --- |
| `M79Utils` | gemeinsame Pfad-, String-, Vektor- und Scenegraph-Helfer |
| `MPTDialog`, `MPTUI` | Dialoge, Widgets, Tree, Filter, Status und Auswahl |
| `MPTPlaceableMetadata` | XML- und Scenegraph-Metadaten |
| `MPTPlaceablesCache` | vollständiges Cache- und Statusmodell der `placeables.xml` |
| `MPTPlaceableGroups` | XML-Bereiche, Gruppenmarken und gemeinsamer gesicherter Schreibweg für Gruppen und Reihenfolge |
| `MPTPlaceableOrder` | [Sortiermodell](PlaceableReordering.de.md#sortiermodell-und-schreibweg) für Placeables und Kommentare mit Zuordnung der XML-Indizes |
| `MPTSettings` | Kartenprofile, Ordner und Fenstergeometrie |
| `MPTModArchive` | ZIP-Auswahl, Installation und Wiederherstellung beim Ersetzen |
| `MPTFileOperations` | Binärkopien mit Inhaltsprüfung |
| `MPTDependencies` | Abgleich und Prüfung der modDesc.xml mit eigener Sicherungsreihe |
| `MPTFenceDefinition` | Segmentdaten und Zuordnung zu I3D-Knoten |
| `MPTPathResolver` | Quellen-, Parent-, I3D- und Icon-Auflösung |
| `MPTPreviewLoad` | Gemeinsamer Ablauf für sofortiges und schrittweises Laden |
| `MPTFenceDrawing` | Zaunlinien, überlappende Abschnitte und Zeichenereignisse |
| `MPTPreviewManager` | temporäre Root-Struktur, Preview-Indizes und Lifecycle |
| `MPTTerrain` | Geländeprüfung, gewichtete Höhenänderung und Rücknahme im GE |
| `MPTFencePreview`, `MPTFencePanels`, `MPTFenceSegmentEditor` | Zaunmodell, Geometrie und Segmentaktionen |
| `MPTFenceCatalog`, `MPTFenceGateEditor` | Gemeinsamer Suchlauf für Zäune und Tore, Gate-Einfügen |
| `MPTRiceFieldPreview` | RiceField-Konturen und Pumpenvorschau |
| `MPTDebugRenderer` | OBBs, Labels, Auswahl- und Fence-Diagnose |
| `MPTValidation` | read-only Prüfungen und strukturierte Befunde |
| `MPTXmlTransaction` | XML-Kopie, Snapshot, Backup, atomare Änderung, Rollback und Nachverifikation |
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

Zusätzliche Indizes ordnen Cache-Einträge, Previews und Scenegraph-Nodes über `uniqueId` und Runtime-Key zu. Nach XML-Neunummerierungen werden Runtime-Keys rekursiv in betroffenen Preview-Unterbäumen nachgeführt. `MPTPreviewManager` bildet und zerlegt Zaun-Laufzeitschlüssel zentral. Die Stallzaun-Vorschau verwendet den Laufzeitschlüssel des Placeables mit dem Suffix `:husbandryFence`.

## Quellen- und Pfadauflösung

Die Auflösung erfolgt deterministisch und liefert bei Fehlschlag die geprüften Kandidaten. Unterstützt werden:

1. existierende absolute oder direkte Pfade,
2. `$moddir$<ModName>/...` über den Mod-Ordner für ZIPs und entpackte Mods,
3. bekannte Mod-Verzeichnisse,
4. `$mapdir$` und map-relative Pfade,
5. `$data` und `$dataS` relativ zum Spielverzeichnis,
6. relative Pfade zum jeweiligen Quellen- oder XML-Ordner.

Placeable-Definitionen dürfen `parentFile`-Ketten bis zu einer maximalen Auflösungstiefe von 16 Ebenen verwenden. Geerbte Attribute, I3D-Dateien, `deletedNodes` und `husbandry.fence`-Abschnitte werden kontrolliert aufgelöst; Zyklen, überschrittene Tiefe und nicht auflösbare Dateien führen zu strukturierten Fehlern statt Teilimporten. Die Stallzaun-Konfiguration bewahrt Quell-XML, Fence-Datei, Segment-ID, `customizable`, `isReversed` und die geordnete I3D-Knotenliste jedes Abschnitts. Dynamisch geladene Teile werden nur zur Visualisierung eingebunden.

Ergänzend gilt für die Quellenbestimmung echter Preplaced-Nodes: Ihr offizielles Scenegraph-Attribut `xmlFilename` ist massgebend. `data/...` bezeichnet dort das Basegame; `$moddir$...` liefert den enthaltenen Modnamen. Ein relativer `data/...`-Verweis innerhalb einer Map- oder Mod-XML bleibt dagegen vorrangig auf deren eigenen Quell-Root bezogen. Bei einem Fehler werden alle geprüften Pfadkandidaten protokolliert.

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

## Scenegraph-Attribute und XML-Zuordnung

Temporäre Vorschauen trennen editierbare XML-Metadaten, Identität und Herkunft durch Präfixe:

| Scenegraph-Benutzerattribut | XML-Ziel oder Bedeutung |
| --------------------------- | ----------------------- |
| `mpt01_boughtWithFarmlandOverwrite` | `#boughtWithFarmlandOverwrite` |
| `mpt01_canBeDeletedOverwrite` | `#canBeDeletedOverwrite` |
| `mpt01_farmId` | `#farmId` |
| `mpt01_displayName` | `#name` |
| `mpt01_nameL10nKey` | `#nameL10nKey` |
| `mpt01_customImageFilename` | `.customImage#filename` |
| `mpt02_uniqueId` | dauerhafte Identität |
| `mpt02_runtimeKey` | Identität der laufenden Sitzung |
| `mpt02_placeablesXmlIndex` | aktueller XML-Index |
| `mpt99_modName`, `mpt99_xmlFilename`, `mpt99_modPlaceableXml`, `mpt99_sourceType` | Herkunft und Quelldateien |

Die beiden optionalen Boolean-Werte unterscheiden XML-Abwesenheit, explizites `false` und explizites `true`. Ohne XML-Attribut wird kein entsprechendes Scenegraph-Attribut erzeugt; ein extern entferntes XML-Attribut wird beim Start oder bei `Reload XML Data` auch aus dem Scenegraph entfernt. Leere optionale Strings und `farmId=-1` werden nicht geschrieben. Wird `customImageFilename` geleert, entfernt die Metadatenlogik das vollständige `customImage`-Element.

Echte `preplaced_*`-Nodes verwenden die offiziellen GIANTS-Namen `onCreate`, `xmlFilename`, `uniqueId`, `customImageFilename` und `aiSplines`. `boughtWithFarmlandOverwrite` und `canBeDeletedOverwrite` werden nur bei tatsächlich vorhandenen XML-Attributen ergänzt. Identitäts- und Herkunftsattribute mit `mpt02_*` beziehungsweise `mpt99_*` werden nicht als frei editierbare Metadaten zurückgeschrieben.

## Start-Ladevorgang und Spezialvorschauen

Das schrittweise Startladen bleibt im GE-Hauptthread, verteilt die Arbeit aber auf kleine Pakete im Update-Loop. Der Fortschrittsdialog unterscheidet Placeable-Vorschauen, dynamisch geladene Teile und Stallzäune. Bereits erzeugte Root-Einträge bleiben während des Ladens bestehen; nach Abschluss werden Status und betroffene Zaununterbäume aktualisiert.

Die Hauptvorschauen für Nicht-Preplaced-Einträge werden unter `ModPlaceableToolkit_Temporary` geladen. Die zusätzliche Stallzaun-Vorschau hängt unter dem zugehörigen Stall-Node, auch bei einem echten Preplaced-Stall. RiceFields erhalten für jeden `field`-Block eine eigene Pumpenvorschau am Mittelpunkt der ersten Feldkante und auf deren `worldHeight`. Echte Preplaced-Einträge werden im bestehenden Scenegraph gesucht und nicht dupliziert.

Eindeutig über `uniqueId` oder `xmlFilename` zuordenbare Preplaced-Nodes werden bei Bedarf mit den offiziellen Attributen vervollständigt. Innerhalb geladener Vorschauen und echter Preplaced-Objekte werden Hilfsnodes namens `aiSpline`, `pipeEffect` und `pipeEffectSmoke` rekursiv ausgeblendet. Fehlende oder doppelte `uniqueId` verhindern die reine Anzeige nicht, weil der Runtime-Key die UI-Zuordnung übernimmt; schreibende XML-Synchronisation bleibt in diesem Zustand gesperrt.

## UI- und Auswahlmodell

Die Oberfläche zeigt Quellenfilter und einen gemeinsamen Placeable-Tree. Die optionale [Gruppierung nach XML-Abschnitten](PlaceableGrouping.de.md#format) verwendet die ungefilterten XML-Indizes und ändert weder die Scenegraph-Hierarchie noch die Objektidentitäten. Die Aktionsbereiche `Placeables`, `Fence` und `Advanced` teilen sich die zentralen Daten-, Speicher- und Bereinigungsaktionen.

Tree und Scenegraph sind bidirektional synchronisiert. Auswahlzustände werden über fachliche Schlüssel erfasst und nach partiellen oder vollständigen Neuaufbauten wiederhergestellt. Speichert `Save Selected Changes` einen ausgewählten Stall samt eingebettetem Stallzaun, bleibt der Stall-Root über `uniqueId` mit `runtimeKey`-Fallback die Wiederherstellungsidentität; der interne Zaun-Root darf die Auswahl nicht übernehmen. Verzögerte Auswahlaufträge dürfen eine spätere Benutzerauswahl nicht überschreiben. Zaununterbäume werden nur für den betroffenen Eintrag neu aufgebaut; globale Refreshes bleiben globalen Strukturänderungen vorbehalten.

### UI-Aktualisierung, Dialoge und Meldungen

Der Tree behält auch bei aktiven Filtern die Reihenfolge der `placeables.xml`. Normale Zäune und vollständige Stallzaun-Einträge werden initial zugeklappt; echte Preplaced-Placeables werden nach ihrer direkten Scenegraph-Transformgroup gruppiert.

Gezielte Aktionen aktualisieren nur die betroffenen Root- oder Zaununterbäume. Ein vollständiger Tree-Neuaufbau bleibt globalen Strukturänderungen wie Konvertierung oder vollständiger Placeable-Löschung vorbehalten. Neu erzeugte Objekte werden ausgewählt; verzögerte Auswahlaufträge dürfen eine zwischenzeitliche Benutzerauswahl nicht überschreiben.

Reine Erfolgs- und Ergebnisfenster werden vermieden. Statuszeile und Konsole melden das Ergebnis; Sicherheitsbestätigungen und echte Fehlerdialoge bleiben erhalten. Creator-Fehler werden einmal mit dem Präfix `[MPT]` in der GE-Konsole, zusätzlich im Status und als Fehlerdialog ausgegeben. Toolkit-Dialoge verwenden eine gemeinsame Innenbreite und kontrollierten Textumbruch. Ihre Position wird relativ zum Hauptfenster gespeichert, sodass sie einem verschobenen Toolkit-Fenster folgt.

## Schreiben und Transaktionen

Schreibende Änderungen an der `placeables.xml` verwenden `MPTXmlTransaction.execute` in dieser Reihenfolge:

1. **Preflight:** Pfad, fachliche Identität, Snapshot und Aktionsvoraussetzungen prüfen.
2. **Backup:** Sicherung der noch unveränderten Quelldatei anlegen.
3. **Revalidate:** unmittelbar vor dem Schreiben Dateistand und fachliche Voraussetzungen erneut prüfen.
4. **Write:** Änderung anwenden und XML speichern.
5. **Verify:** Datei neu lesen und erwartete Änderungen sowie unveränderte Daten prüfen.

Die Wiederherstellung nach einem Schreib-, Prüf- oder Szenenfehler setzt voraus, dass die Sicherung unverändert ist und das Ziel noch dem erwarteten Schreibstand entspricht. Bei fremden Änderungen bleibt die Datei unangetastet. Die Fehlermeldung nennt das Backup. Fehler vor dem Schreibzugriff verändern die Quelldatei nicht. Anschliessend werden Cache, Preview, Tree und Auswahl gezielt aktualisiert.

Toolkit-Einstellungen und der Dependency-Abgleich der `modDesc.xml` verwenden eigene verifizierte Speicherpfade und sind nicht Teil der `placeables.xml`-Transaktion.

`Save Selected Changes` und `Save All Changes` schreiben normale Placeable-Transforms, editierbare Metadaten und zulässige Fencepoint-Änderungen. Bei echten Preplaced-Einträgen werden keine `position`- oder `rotation`-Attribute erzeugt. Unbekannte Attribute und Subelemente bleiben erhalten.

Der Abgleich sucht die nächstgelegene `modDesc.xml` oberhalb der gewählten `placeables.xml`. Weicht sie vom Kartenprofil ab, unterbleibt der Schreibzugriff. Prüfung und Abgleich lesen Modnamen aus expliziten `$moddir$`-Pfaden und ersatzweise aus `modName`. Das gilt auch für die benachbarte `vehicles.xml`.

Beim Erstimport einer ZIP prüft das Toolkit eine Zwischenkopie im Zielordner. Es kopiert ohne Überschreiben an den freien Zielpfad. Nach einem Fehler bleiben Dateien mit ungeprüftem Inhalt erhalten. Der GE stellt kein atomares Umbenennen bereit. Ein Prozessabbruch während des Kopierens kann daher eine unvollständige Datei zurücklassen.

Vor dem Speichern der Einstellungen werden vorhandene Profile erneut eingelesen. Eine Zwischenkopie muss sich mit der erwarteten Version und Profilanzahl öffnen lassen. Bei fehlgeschlagener Übertragung bleibt die Sicherung der bisherigen Einstellungen erhalten.

### XML-Serialisierung und Backup-Aufbewahrung

Das Toolkit ermittelt den erwarteten XML-Inhalt mit `saveXMLFileToMemory` und speichert das erneut geprüfte Dokument mit `XMLFile:save()` oder `saveXMLFile`. Für Gruppen und Sortierung wird die geprüfte Zwischenkopie übernommen. Kommentare blieben in den bisherigen GE-Läufen erhalten; Leerzeilen und Formatierung sind jedoch kein stabiler Vertrag und können sich ändern.

Neue Placeable-Einträge schreiben die Kernattribute ausdrücklich in der Reihenfolge `modName`, `filename`, `uniqueId`, `position` und `rotation`; die Metadaten folgen ihrer zentralen Definitionsreihenfolge. Positionen werden mit drei, Rotationen mit zwei Dezimalstellen normalisiert. Bestehende Einträge werden über ihre eindeutige `uniqueId` gefunden. Nicht zugeordnete Attribute und Subelemente bleiben erhalten.

Beispiel eines neu erzeugten normalen Eintrags:

```xml
<placeable modName="FS25_ExampleShelter"
           filename="$moddir$FS25_ExampleShelter/xml/shelter.xml"
           uniqueId="placeabled7dfd7f2bb91ca3191a7cb3b4be6a6fd"
           position="78.928 57.560 374.510"
           rotation="0.00 60.00 0.00"
           boughtWithFarmlandOverwrite="true"/>
```

Vor dem ersten XML-Schreibzugriff entsteht `placeables_bak_<Zeitstempel>.xml`. Ein konfigurierter Backup-Ordner hat Vorrang; andernfalls wird der Ordner der aktiven `placeables.xml` verwendet. Pro Ordner bleiben die zehn neuesten eindeutig erkannten Toolkit-Backups erhalten. Das gerade erzeugte Backup ist beim Aufräumen geschützt; Löschfehler werden als Warnung gemeldet.

`Save Selected Changes` schreibt nur den gewählten freigegebenen Zustand. `Save All Changes` sammelt geänderte normale Transforms, editierbare Metadaten, offizielle Preplaced-Metadaten und verschobene Fencepoints in einer gemeinsamen Transaktion. Für echte Preplaced-Einträge werden dabei weder `position` noch `rotation` erzeugt oder verändert; deren Transform bleibt Aufgabe der Map-I3D.

## Preplaced- und Savegame-Workflow

Echte Preplaced-Placeables bestehen aus einem passenden Scenegraph-Node und einem `isPreplaced="true"`-Eintrag. Vor Importen wird ihre Synchronität geprüft. Fehlende oder doppelte IDs, verwaiste Gegenstücke und Identitätskollisionen sperren den Import.

Ein Scenegraph-Preplaced ohne XML kann aus seinen unterstützten Benutzerattributen rekonstruiert werden. Ein XML-only-Preplaced kann mangels Geometrie und Transform nicht sicher rekonstruiert werden und darf nur nach Bestätigung aus der XML entfernt werden.

Das manuelle Hinzufügen eines Placeables bietet keine Spielkonfiguration. Konfigurierte Placeables werden deshalb über den Savegame-Import übernommen. Der Import filtert savegamespezifische Daten, bewahrt fachliche Subelemente, erkennt Map-eigene Pfade und ergänzt erforderliche Mod-Dependencies.

### Erstellen und Konvertieren

`Add Placeable (Reference)` verwendet `createI3DReference`; `Add Placeable (Import)` übernimmt die Geometrie mit `loadSharedI3DFile` in die Map. Beide Pfade erstellen einen echten `preplaced_*`-Node mit `Placeable.onCreate`, eindeutiger ID und `boughtWithFarmlandOverwrite="true"` sowie den zugehörigen `isPreplaced`-XML-Eintrag. Scheitert das XML-Schreiben oder die anschliessende Cache-Verifikation, werden Scenegraph- und XML-Zustand über Node-Löschung beziehungsweise Backup-Rollback wiederhergestellt.

Enthält das gewählte Placeable eine auflösbare `husbandry.fence`-Konfiguration, wird der Stall zuerst im Scenegraph positioniert und danach die Zaunvariante abgefragt. `Standard fence` bildet alle konfigurierten Abschnittsknoten paarweise und in XML-Reihenfolge ab. `Start/end pieces` erhält feste Abschnitte vollständig und erzeugt am einzigen anpassbaren Abschnitt zwei freie Randstücke; deren Länge ist `panel#length × (2 − panels#maxScale)`. `Without fence` schreibt nur den Preplaced-Eintrag. Bei der Erzeugung korrigiert das Toolkit den gemeinsamen Punkt zwischen einem vorwärts gerichteten Tor und dem anschliessenden anpassbaren Abschnitt anhand der Torbreite. Im Standardmodus prüft es innere Punkte vom Ende zum Anfang und lässt gültige Nachbarsegmente gültig. Die Prüfung `HUSBANDRY_FENCE_OPEN_STUBS` zählt die festen Abschnitte separat und warnt bei zwei unverbundenen Segmenten des anpassbaren Abschnitts. Sie schliesst den Zaun nicht automatisch. Preplaced-Root und gewählte Husbandry-Fence-Segmente werden gemeinsam über den bestehenden gesicherten Append-Pfad geschrieben und nachverifiziert.

Vorschau, Einrasten und Prüfung verwenden die horizontale Länge. LS25 setzt vor das letzte Panel nur ganze Panels der Grundlänge L. Ohne `panels#maxScale` gilt S = 1. Bei einer Skalierungsgrenze S hat das letzte Panel eine Länge von L × (2 − S) bis L × S. Die Länge eines Segments mit n Panels liegt daher zwischen (n + 1 − S) × L und (n − 1 + S) × L. Das Toolkit vergleicht die beiden benachbarten Grenzen und bevorzugt bei gleichem Abstand die kürzere Variante. Die numerische Toleranz beträgt 0,00001 m. Zwischen zwei getrennten Längenbereichen rundet das Toolkit den Beginn des längeren Bereichs auf den nächsten darstellbaren Spielstand-Millimeter auf. Bei der EU-Variante von `fence01` fällt das zweite Panel im Spiel bei 3,400 m weg und bleibt bei 3,401 m erhalten.

Die Prüfung plant nur Änderungen, die benachbarte Segmente berücksichtigen. Sie reserviert jedes berührte Segment für höchstens eine Punktverschiebung pro Durchlauf. Die XML-Transaktion vergleicht vor dem Schreiben auch die gegenüberliegenden Koordinaten und Segment-IDs mit dem geprüften Stand.

Beim Erstellen eines normalen Fence-Placeables und bei `Insert New Fence Section` wird die Startlänge aus der ersten normalen `panels.panel(0)#length` der Fence-XML gelesen. Es existiert keine feste `2 m`-Startlänge mehr.

`Convert Placeable` ist auf Basegame- und Map-Placeables begrenzt. Normale Zäune, RiceFields und Mod-Placeables werden abgewiesen. Die Konvertierung erstellt bei Bedarf `preplacedPlaceables`, übernimmt den Preview- oder XML-Transform und entfernt atomar `modName`, `filename`, `position` und `rotation`; anschliessend setzt sie `isPreplaced="true"` und ergänzt bei Bedarf eine `uniqueId`. Bei generierten IDs bleibt das abschliessende 32-stellige Hashsuffix stabil, während das Präfix auf das Preplaced-Schema wechselt. Benutzerdefinierte IDs bleiben unverändert. Basegame- und Map-Ställe mit `husbandryFence` sind zulässig; ihre Zaunkonfiguration bleibt erhalten und wird nach der Konvertierung unter dem neuen Preplaced-Stall neu geladen.

### Savegame-Import

Vor dem Schreiben müssen Map und Savegame eindeutige vollständige IDs beziehungsweise eindeutige generierte Hashidentitäten besitzen. Fehlende Map-IDs sind zuerst mit `Add Missing Unique IDs` zu ergänzen; danach müssen Map und Spielstand neu gespeichert werden. Zusätzlich müssen echte `Placeable.onCreate`-Nodes und `isPreplaced`-Einträge vollständig synchron sein. Diese Voraussetzungen werden vor der Bestätigung und unmittelbar vor dem Schreiben erneut geprüft.

Nur tatsächlich fehlende Placeables werden angehängt. Der Import kopiert die übrigen Attribute und Subelemente rekursiv, entfernt jedoch im gesamten importierten Teilbaum `age`, `price` und `farmId` und setzt am Placeable-Root `boughtWithFarmlandOverwrite="true"`. `MPTSavegameImporter` definiert die Attributregeln einmal. `MPTXmlTransaction` wendet sie beim XML-Kopieren und beim Lesen des erwarteten Snapshots an.

Verweist ein Savegame-Eintrag mit `$moddir$<ModName>/...` auf denselben relativen Pfad innerhalb des aktuellen Map-Mod-Roots, wird er als Map-Placeable normalisiert: `modName` entfällt und `filename` wird map-relativ gespeichert. Externe Mods bleiben Mod-Placeables. Der vollständige importierte Teilbaum wird nach dem Schreiben verifiziert und fehlende Dependencies werden ergänzt. Ein identischer zweiter Import erzeugt weder XML-Änderung noch Backup oder Dependency-Aktualisierung.

### Vollständige Placeable-Löschung

`Delete Selected Object` verlangt eine eindeutige `uniqueId` und entfernt nach Backup und erneuter Konfliktprüfung genau den zugeordneten XML-Teilbaum. Alle übrigen Einträge werden gegen ihren vorherigen Strukturzustand geprüft. Nach dem Löschen eines Mod-Placeables wird dessen Dependency nur entfernt, wenn weder ein verbleibendes Placeable noch ein Fahrzeug sie benötigt.

Nur die betroffene temporäre Vorschau und ihre Hilfsvorschauen werden entfernt. Andere Vorschauen behalten auch ungespeicherte Transforms und werden nach verschobenen XML-Indizes über `uniqueId` neu zugeordnet. Der Tree wählt anschliessend bevorzugt den nächsten, sonst den vorherigen sichtbaren Nachbarn. Bei einem echten Preplaced-Placeable wird zusätzlich der reale Scenegraph-Node mit seinen Kindern gelöscht; diese Scenegraph-Änderung wird erst durch Speichern der Map dauerhaft.

## Validierung und Dependencies

Validierung ist grundsätzlich read-only. Reparaturen oder Löschungen werden als getrennte, bestätigte Transaktionen ausgeführt. Gesammelt werden unter anderem:

- fehlende, doppelte oder kollidierende IDs,
- fehlende Mods, XMLs, I3Ds oder Previews,
- unauflösbare Parent-Ketten,
- abweichende Transforms und Metadaten,
- inkonsistente Preplaced-Zuordnungen,
- fehlende oder ungültige Fence- und Husbandry-Fence-Segmentkoordinaten (`FENCE_SEGMENT_COORDINATES_INVALID` beziehungsweise `HUSBANDRY_FENCE_SEGMENT_COORDINATES_INVALID`),
- nicht auflösbare oder vom Gebäude abweichende äussere Stallzaun-Anker (`HUSBANDRY_FENCE_ANCHOR_UNRESOLVED`, `HUSBANDRY_FENCE_START_MISMATCH` und `HUSBANDRY_FENCE_END_MISMATCH`),
- verbliebene temporäre Vorschauen vor einem Release.

Die Validierung verlangt keine fortlaufende XML-Reihenfolge und keine durchgehend verbundene Segmentkette. Getrennte oder ungeordnet gespeicherte Zaunläufe sind zulässig; ihre Topologie wird für die Vorschau aus den Koordinaten ermittelt.

Der Dependency-Abgleich berücksichtigt Referenzen aus `placeables.xml` und der benachbarten `vehicles.xml`. Er ergänzt fehlende Mods und entfernt leere Einträge, Duplikate, die eigene Map-Mod-Abhängigkeit sowie eine ausdrücklich als löschbar erkannte Mod-Abhängigkeit nur dann, wenn weder Placeables noch Vehicles sie noch verwenden. Andere bestehende oder unbekannte Dependencies bleiben erhalten.

`Validate Data` lädt die aktuelle `placeables.xml` zuerst neu in den Cache, ohne vorhandene Vorschauen zu löschen oder neu aufzubauen. Externe XML-Änderungen werden dadurch auch ohne vorgängiges `Reload XML Data` berücksichtigt.

Für vorhandene Stallzäune werden der erste XML-`start` und der letzte XML-`end` mit den aus dem aktuellen Stall-Scenegraph aufgelösten äusseren Markern verglichen. Die bestehende Topologietoleranz von `0,01 m` gilt in allen drei Koordinaten. Nach Bestätigung schreibt `MPTXmlTransaction.saveChanges` ausschliesslich die abweichenden äusseren Segmentseiten, prüft Identität und Ausgangskoordinaten erneut, erstellt ein Backup und verifiziert die gespeicherten Werte. Bei offenen Preview-Änderungen wird die Reparatur abgebrochen; nach Erfolg wird nur die betroffene Husbandry-Fence-Vorschau entfernt und aus dem aktualisierten Cache neu aufgebaut.

Preplaced-Asynchronitäten werden mindestens als `PREPLACED_XML_WITHOUT_SCENE`, `PREPLACED_SCENE_WITHOUT_XML`, `PREPLACED_SCENE_MISSING_UNIQUE_ID` oder `DUPLICATE_PREPLACED_SCENE_UNIQUE_ID` getrennt gemeldet. Ein Scenegraph-Preplaced ohne XML kann nach Einzelbestätigung aus `uniqueId` und unterstützten offiziellen Benutzerattributen rekonstruiert oder samt Kindern aus dem Scenegraph gelöscht werden. Ein XML-only-Preplaced kann mangels Geometrie und Transform nicht rekonstruiert und nur nach Einzelbestätigung aus der XML entfernt werden. Fehlende oder doppelte Scenegraph-IDs bleiben manuell zu beheben.

## Debug-Rendering

`Debug Draw` ist standardmässig deaktiviert. Für normale geladene Vorschauen und echte Preplaced-Gebäude zeichnet es eine orientierte Bounding-Box und den sichtbaren Placeable-Namen. Der ausgewählte Eintrag wird grün hervorgehoben. Eine Positionslinie verbindet den gespeicherten XML-Transform mit dem aktuellen Scenegraph-Transform, sofern der Eintrag einen normalen schreibbaren Transform besitzt.

Die Bounding-Box berücksichtigt nur den direkten `placeable`-Teilbaum; `props`, `aiSplines` und `dynamicallyLoadedParts` bleiben ausgeschlossen. Normale Zäune und Stallzäune verwenden statt einer Gesamt-OBB ihre terrainadaptive Segmentumrandung. RiceFields erzeugen keine XML-Positionslinie. Bei `Clear All Previews`, XML-Wechsel, Reload und beim Schliessen wird der Draw-Listener entfernt.

## Technische Prüfungen

`PowerShell/Tests/Test-ModPlaceableToolkitReferences.ps1` meldet öffentliche Toolkit-Funktionen ohne statische Verwendung. Lua-Dateien unter `Lua/ModPlaceableToolkit/docs/` zählen weder als öffentliche Definitionen noch als Aufrufstellen. Der [Regressionstest zum Placeable-Detail](PlaceableDetailSpezifikation.de.md) läuft separat mit Lua 5.4. Dynamische GE-Hooks und UI-Callbacks sowie ausschliesslich für Smoke-Tests exportierte Funktionen stehen in getrennten, begründeten Allowlists. Veraltete Einträge, fehlende Testreferenzen und inzwischen produktiv verwendete Testexporte führen zu einem Fehler.

Der Referenzcheck überwacht zusätzlich die grosse Fence-Control-Point-Testfunktion, damit sie vor Überschreiten des GE-Lua-Limits von 200 lokalen Registern aufgeteilt wird. `Lua/Testing/TestMPTDialogs.lua` führt sechs visuelle Dialogfälle nacheinander aus und beendet die Folge mit einer Abschlussmeldung.

Der vollständige Smoke-Test leitet `ModPlaceableToolkit.SETTINGS_PATH` während des gesamten Laufs auf eine isolierte Kopie in einem temporären AppData-Testordner um. Die echten Mapprofile werden weder verändert noch gelöscht.

## Nicht-Ziele

- Temporäre Vorschauen dauerhaft in der Map-I3D speichern.
- Die `placeables.xml` ohne Not vollständig neu schreiben.
- Spielkonfigurationen im manuellen Add-Dialog nachbilden.
- Mehrdeutige Identitäten, Pfade oder Zauntopologien automatisch erraten.
- Fehlerhafte XML-Strukturen durch erfundene Geometrie oder Koordinaten ersetzen.
