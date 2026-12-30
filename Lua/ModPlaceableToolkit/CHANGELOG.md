# Changelog

Alle fachlich relevanten Änderungen am ModPlaceableToolkit werden ab diesem Stand in dieser Datei dokumentiert.

## [Unreleased]

### English

- **Changed:** Changes to `main` go through pull requests. Local checks run before each commit and all planned checks must pass before merging.
- **Changed:** Release builds now require a successful check of repository instructions and skill references.
- **Added:** GitHub Actions checks the repository instructions, Markdown links and skill references on pushes and pull requests.
- **Changed:** Release notes are checked against the changelog before publication. Both languages use the same categories in the same order.

### Deutsch

- **Changed:** Änderungen an `main` erfolgen über Pull Requests. Vor jedem Commit wird lokal geprüft. Vor dem Merge müssen alle vorgesehenen Prüfungen erfolgreich sein.
- **Changed:** Release-Builds setzen eine erfolgreiche Prüfung der Projektregeln und Skill-Verweise voraus.
- **Added:** GitHub Actions prüft die Projektregeln, Markdown-Links und Skill-Verweise bei Pushes und Pull Requests.
- **Changed:** Die Release-Beschreibung wird vor der Veröffentlichung mit dem Changelog abgeglichen. Beide Sprachen verwenden dieselben Kategorien in derselben Reihenfolge.

## [v1.0.2] - 2026-12-29

### English

- **Fixed:** Browse XML accepts standalone placeables files after confirmation for the current session. The saved map path and dependencies stay unchanged. Files from another mod or a savegame get a specific message.
- **Fixed:** Separate editors saving different settings for the same map preserve each other’s changes.
- **Fixed:** Fence repairs reject external changes to models, transforms and segments. Merges also check the stationary endpoint.
- **Fixed:** Save All includes terrain heights on other fences during merges. Failed saves leave pending point heights intact.
- **Changed:** A failed ZIP import preserves unverified destination files. Check the destination before retrying.
- **Changed:** Saving fences and husbandry fences now aligns point heights with the terrain. Anchor checks and gate widths use horizontal distances.
- **Fixed:** Only the first panel of a segment may fall up to 10 mm short of its minimum length.
- **Fixed:** Cancel pending husbandry placement when the fence picker closes. Reject stale choices and verify external ZIP contents before replacing an installed mod.
- **Fixed:** Reject incomplete coordinates, prevent accidental fence joins and repeated panel repairs, and recheck object footprints before leveling terrain.
- **Changed:** Skip preview geometry above 65,536 panels per segment and report the affected segment.
- **Fixed:** Ignore panel length overruns up to 0.5 mm and use the unrounded XML scale to decide when another panel fits.
- **Fixed:** Validate fence panels and terrain for preplaced animal husbandries whose XML path is stored only in the scene graph.
- **Added:** Check fence slopes, gate height differences, ground intrusion and possible swing conflicts. Level terrain under selected gates or placeables with XML leveling areas and undo the latest edit.
- **Fixed:** Treat panels without `maxScale` as rigid. Fit new standard husbandry fences to valid panel lengths and use the configured gate width at adjoining sections.
- **Added:** Data validation warns when a husbandry has only two disconnected end pieces in its customizable section.
- **Fixed:** Match FS25 fence lengths by scaling only the final panel. Use the same limits for preview, snapping, validation and short husbandry fence pieces.
- **Added:** Snap individual fence points to a valid panel length. Automatically fit the remaining fence when inserting a gate if the opposite point can move safely. Validate existing fence panels and confirm repairs with a backup.
- **Changed:** Identify affected husbandries by list number and name before repairing fence anchors. Log the distance and signed axis offsets in centimetres for each endpoint.
- **Fixed:** Start the toolkit from the GIANTS Editor Scripts menu by passing the local toolkit class to the settings and preview modules.
- **Changed:** Store map profiles in `%LOCALAPPDATA%\ModPlaceableToolkit\modPlaceableToolkit.xml` across GIANTS Editor updates. Copy the current editor’s settings on first use without replacing an existing shared file.
- **Fixed:** Validate the map XML before switching, protect pending edits and reject stale preview and repair targets. Preserve external ZIP changes during recovery and recognise embedded mod names in filters and titles. Separate configuration, scene indexing and fence topology. Reuse validation data, backup listings and shared fence heights and skip unchanged profile writes.
- **Fixed:** Check map ownership and scene identity, preserve external XML edits, detect embedded mod references and verify staged ZIP and settings writes. Split preview loading and fence drawing into modules.
- **Changed:** Reuse independent copies of resolved definitions within each preview load. Separate settings, archive handling, XML dependencies and fence definitions.
- **Changed:** Scan fence and gate resources together, reset definitions after archive changes and respect explicit mod roots.
- **Fixed:** Verify XML copies and dependency writes, defer dependency removal until scene deletion succeeds and report partial saves.
- **Added:** Load ZIP mods from the configured mods folder and select placeables from external ZIPs. The toolkit copies the archive before loading, reuses identical files and asks before replacing a different version.
- **Changed:** The tree reuses unchanged rows. When rebuilding the tree, the toolkit loads entries in collapsed XML groups on first expansion or Scenegraph selection.
- **Changed:** Preplaced objects follow XML order and can belong to different XML groups even when they share a Scenegraph parent.
- **Changed:** Large placeable trees rebuild faster when switching sources or toggling XML groups. The toolkit reuses stored row handles for removal and draws the tree after rebuilding it.
- **Added:** Show XML comments in the tree per map. Use Groups… → Order to move placeables and comments within or between sections and save the previewed changes with one backup.
- **Fixed:** The group preview keeps the selected row visible when moving to the start or end.
- **Fixed:** Duplicate IDs no longer assign two preview nodes to the first object during index refresh.
- **Added:** Create, edit, delete and restore XML comments in the order preview. Save text and position changes together with one backup.
- **Added:** Edit XML groups beside the source filter or under Advanced. Set range boundaries from the resizable preview. The dialog remembers its size and position per map and shows the XML index and object name without the technical ID. Preview membership changes across all sources before creating, renaming, splitting, resizing or dissolving a section.
- **Changed:** Map writes check group boundaries before and after saving. Merging fences across sections requires confirmation and shows which fence and group will remain. Group edits require a byte-for-byte XML round trip.
- **Added:** Optional XML groups in the placeable tree. Repeated section names stay separate. Invalid boundaries keep the original tree and show a warning.
- **Changed:** The Sources dropdown leaves more vertical space for the placeable tree. If the selected mod disappears on reload, the filter returns to All.
- **Fixed:** Confirmation and selection dialogs use the same text scale as the main window. Save and discard buttons remain readable at 150% and 200%.
- **Changed:** Toolkit errors retain their codes and named parameters until display. The reference check now verifies Lua argument names against the language files.
- **Added:** Controls, dialogs, catalog labels, progress, validation results and error messages now follow the editor language at startup. German and English are included, with English as the fallback.
- **Fixed:** At high display scaling, the main window adapts to the editor font. In short windows, Fence offers Editing and Coordinates so both gate ends remain accessible.
- **Changed:** The Placeable details panel replaces Advanced → Optional Attribute. Both views and all three save actions share field permissions and XML checks.
- **Added:** Edit both optional Boolean overrides on fence and rice field roots in Placeable details. Use Save metadata to save them independently of geometry.
- **Added:** Choose Automatic, Integrated or Separate window under Advanced → Detail view for each map.
- **Fixed:** Saved window dimensions no longer prevent shrinking the toolkit. Switching tabs keeps the current size.
- **Changed:** Save, discard or cancel unsaved placeable details with one click. The narrower detail panel leaves more room for the tree.
- **Fixed:** The toolkit adjusts saved offsets to the available primary work area and keeps both detail actions accessible at 200% scaling.
- **Fixed:** Reload unlocks placeable details immediately. Cancelling close restores the tree branches and filter. Store name templates fall back to the mod title and fence merge errors fit the status line.
- **Fixed:** Details mark fields where the Scenegraph differs from XML, including missing flags and images stored only in the I3D. Conversion clears the selection before removing the preview.
- **Fixed:** Converting a base-game placeable now writes `$data/` in the map I3D so the game can load its XML from the base game.
- **Added:** Placeable details keep per-object drafts for six metadata fields, including custom images. Save metadata separately or with selected or all changes.
- **Added:** The Fence tab shows copyable model coordinates for a point or both gate ends, as XYZ or individual values.
- **Fixed:** Partial updates keep the tree selection and scroll position when fence rows are unchanged.
- **Fixed:** Rejecting a direct stall fence transform preserves the rotated section and its gate width.
- **Fixed:** Refreshing a rotated fence endpoint preserves its new position when joining fences.
- **Fixed:** Saving an unchanged temporary fence opening closes it and selects the joint without writing XML.
- **Fixed:** Confirming a stall fence section move with Tab or Enter no longer applies the displacement twice.
- **Fixed:** Updating the fence preview keeps the complete gate selected and discards unsupported section tilt and scale before calculating point positions.
- **Fixed:** Moving a stall fence section preserves the gate length. Resetting the fence under the stall no longer moves the section a second time near a 90-degree turn.
- **Fixed:** Confirming a fence start position in the GIANTS Editor or clicking Save after the automatic preview now applies the move only once.
- **Fixed:** The release check no longer counts Lua documentation examples and their XML test doubles as toolkit functions or callers.
- **Fixed:** Moving or rotating a barn now preserves the original gate lengths in its fence, including joints where the next panel starts slightly beyond the gate.
- **Fixed:** Automatic fence previews now detect movement of either boundary in the same frame that opens a section.
- **Fixed:** Snapping a temporarily opened fence back to its original joint now restores one selected joint even when no XML coordinates change.
- **Fixed:** Fence geometry rebuilds deselect obsolete gates before deletion so GIANTS Editor cannot keep a deleted gate selected during a direct save. Other selected nodes are preserved.
- **Changed:** New fence previews store section keys only on section roots, expected scale only on gates and local transform references only on embedded husbandry fences. Existing previews remain usable until rebuilt.

### Deutsch

- **Fixed:** «XML wählen» öffnet eigenständige Objektdateien nach Bestätigung für die aktuelle Sitzung. Der gespeicherte Kartenpfad und die Mod-Abhängigkeiten bleiben erhalten. Bei Dateien aus einer anderen Mod oder einem Spielstand erscheint ein eigener Hinweis.
- **Fixed:** Ändern zwei Editorfenster unterschiedliche Einstellungen derselben Karte, bleiben beide Änderungen erhalten.
- **Fixed:** Zaunkorrekturen brechen bei externen Änderungen an Modell, Position, Rotation oder Segmenten ab. Beim Zusammenführen wird auch der unbewegte Anschluss geprüft.
- **Fixed:** Alles speichern berücksichtigt beim Zusammenführen die Höhen anderer Zäune. Fehlgeschlagene Speichervorgänge behalten die bisherigen Punkthöhen bei.
- **Changed:** Bei einem fehlgeschlagenen ZIP-Import bleiben ungeprüfte Zieldateien erhalten. Prüfe die Zieldatei vor einem erneuten Versuch.
- **Changed:** Beim Speichern von Zäunen und Stallzäunen übernimmt das Toolkit die Geländehöhe der Zaunpunkte. Für Stallanker und Torbreiten zählt der horizontale Abstand.
- **Fixed:** Nur das erste Panel eines Segments darf seine Mindestlänge um bis zu 10 mm unterschreiten.
- **Fixed:** Schliessen der Zaunauswahl bricht die Stallplatzierung ab. Veraltete Auswahlen werden verworfen und externe ZIPs vor dem Ersetzen einer installierten Mod geprüft.
- **Fixed:** Unvollständige Koordinaten werden abgewiesen. Die Zaunbearbeitung verhindert unbeabsichtigte Verbindungen und wiederholte Längenkorrekturen. Vor dem Einebnen wird die Objektfläche erneut geprüft.
- **Changed:** Bei mehr als 65 536 Panels pro Segment entfällt dessen Vorschaugeometrie. Das Log nennt das betroffene Segment.
- **Fixed:** Die Zaunprüfung toleriert Überschreitungen bis 0,5 mm. Ob ein weiteres Panel passt, entscheidet der ungerundete Skalierungswert aus der XML.
- **Fixed:** Die Panel- und Geländeprüfung erfasst auch vorplatzierte Ställe, deren XML-Pfad nur im Scenegraph hinterlegt ist.
- **Added:** Steigungen, Torhöhen, Bodendurchdringungen und mögliche Schwenkbereichskonflikte prüfen. Gelände unter ausgewählten Toren und Objekten mit XML-Einebnungsflächen einebnen und die letzte Änderung zurücknehmen.
- **Fixed:** Panels ohne `maxScale` behalten ihre feste Länge. Neue Standardstallzäune berücksichtigen gültige Panellängen und die konfigurierte Torbreite am anschliessenden Abschnitt.
- **Added:** Die Datenprüfung warnt bei zwei unverbundenen Randstücken im anpassbaren Stallzaun.
- **Fixed:** Die Vorschau skaliert wie LS25 nur das letzte Zaunpanel. Einrasten, Prüfung und kurze Stallzaunstücke verwenden dieselben Längengrenzen.
- **Added:** Einzelne Zaunpunkte auf passende Panellängen einrasten lassen. Beim Toreinbau das Reststück automatisch anpassen, wenn der gegenüberliegende Punkt sicher verschoben werden kann. Bestehende Panellücken prüfen und nach Bestätigung mit Sicherung korrigieren.
- **Changed:** Vor der Stallzaunkorrektur zeigt der Dialog die Nummern und Namen der betroffenen Ställe. Das Log nennt je Endpunkt den Abstand und die Korrektur pro Achse in Zentimetern.
- **Fixed:** Das Toolkit startet wieder über das Skriptmenü des GIANTS Editors. Die Einstellungs- und Vorschaumodule erhalten die lokale Toolkit-Klasse direkt.
- **Changed:** Kartenprofile bleiben bei Updates des GIANTS Editors unter `%LOCALAPPDATA%\ModPlaceableToolkit\modPlaceableToolkit.xml` erhalten. Beim ersten Start werden die Einstellungen der aktuellen Editorversion übernommen, sofern noch keine gemeinsame Datei existiert.
- **Fixed:** Karten-XML vor dem Wechsel prüfen, offene Änderungen schützen und veraltete Vorschau- und Reparaturziele zurückweisen. Externe ZIP-Änderungen bei der Wiederherstellung bewahren und eingebettete Modnamen in Filtern und Titeln erkennen. Konfiguration, Szenenindex und Zaunlogik trennen. Validierungsdaten, Backup-Listen und gemeinsame Zaunhöhen wiederverwenden und unveränderte Profile nicht erneut schreiben.
- **Fixed:** Kartenzuordnung und Knotenidentität werden geprüft. Externe XML-Änderungen bleiben erhalten. Eingebettete Modpfade werden erkannt, ZIPs und Einstellungen vor dem Kopieren geprüft. Vorschau und Zaunzeichnung nutzen eigene Module.
- **Changed:** Jeder Vorschau-Ladevorgang nutzt eigene Kopien bereits aufgelöster Definitionen. Einstellungen, ZIP-Import, XML-Abhängigkeiten und Zaundefinitionen sind in getrennten Modulen gebündelt.
- **Changed:** Zäune und Tore nutzen eine gemeinsame Suche. Nach einem Archivwechsel werden Definitionen neu geladen. Explizite Modpfade haben Vorrang.
- **Fixed:** XML-Kopien und Änderungen an der modDesc.xml werden geprüft. Abhängigkeiten werden erst nach erfolgreichem Löschen in der Szene entfernt. Teilerfolge werden gemeldet.
- **Added:** ZIP-Mods aus dem eingestellten Mod-Ordner laden und Objekte aus externen ZIPs auswählen. Das Toolkit kopiert die ZIP vor dem Laden, verwendet identische Dateien erneut und fragt vor dem Ersetzen einer anderen Version nach.
- **Changed:** Der Baum verwendet unveränderte Zeilen weiter. Nach einem Neuaufbau lädt das Toolkit die Einträge geschlossener XML-Gruppen beim ersten Aufklappen oder bei der Auswahl im Scenegraph.
- **Changed:** Preplaced-Objekte folgen der XML-Reihenfolge und dürfen auch bei gleichem Scenegraph-Elternknoten zu verschiedenen XML-Gruppen gehören.
- **Changed:** Grosse Objektbäume werden beim Quellenwechsel und beim Umschalten der XML-Gruppen schneller aufgebaut. Das Toolkit entfernt Zeilen über gespeicherte Referenzen und zeigt den Baum nach dem Neuaufbau wieder an.
- **Added:** XML-Kommentare pro Karte im Baum einblenden. Über Gruppen… → Reihenfolge Placeables und Kommentare innerhalb eines Abschnitts oder zwischen Gruppen verschieben und alle Vorschauänderungen mit einer Sicherung speichern.
- **Fixed:** In der Gruppenvorschau bleibt die gewählte Zeile beim Verschieben an den Anfang oder ans Ende sichtbar.
- **Fixed:** Bei doppelten IDs werden beim Aktualisieren der Vorschauen nicht mehr beide Knoten dem ersten Objekt zugeordnet.
- **Added:** XML-Kommentare in der Reihenfolgevorschau erstellen, bearbeiten, löschen und wiederherstellen. Text und Position gemeinsam mit einer Sicherung speichern.
- **Added:** XML-Gruppen neben dem Quellenfilter oder unter «Erweitert» erstellen, umbenennen, teilen, neu begrenzen oder auflösen. Die vergrösserbare Änderungsvorschau zeigt alle Quellen und übernimmt Bereichsgrenzen aus der Liste. Der Dialog merkt sich Grösse und Position pro Karte und zeigt XML-Index und Objektname ohne technische ID.
- **Changed:** Schreibvorgänge prüfen die Gruppengrenzen vor und nach dem Speichern. Beim Verbinden von Zäunen über Abschnittsgrenzen zeigt eine Rückfrage den verbleibenden Zaun und seine Gruppe. Gruppenänderungen erfordern eine bytegleich reproduzierbare XML-Datei.
- **Added:** Optionale XML-Gruppen im Placeable-Baum. Gleichnamige Abschnitte bleiben getrennt. Bei ungültigen Grenzen bleibt die bisherige Ansicht mit Hinweis erhalten.
- **Changed:** Das Dropdown für die Quellen lässt dem Objektbaum mehr Platz in der Höhe. Fehlt der ausgewählte Mod nach dem Neuladen, wechselt der Filter auf «Alle».
- **Fixed:** Bestätigungs- und Auswahldialoge übernehmen die Textskalierung des Hauptfensters. Die Schaltflächen zum Speichern und Verwerfen bleiben bei 150 und 200 % lesbar.
- **Changed:** Fehlermeldungen behalten ihre Codes und benannten Parameter bis zur Anzeige. Die Referenzprüfung gleicht die Lua-Parameternamen mit den Sprachdateien ab.
- **Added:** Bedienelemente, Dialoge, Katalogbeschriftungen, Fortschritt, Prüfergebnisse und Fehlermeldungen folgen der Editorsprache beim Start. Deutsch und Englisch sind enthalten. Bei fehlenden Übersetzungen greift Englisch.
- **Fixed:** Bei hoher Skalierung passt sich das Hauptfenster der Schriftgrösse des Editors an. Bei geringer Höhe bietet Fence die Umschaltung zwischen Editing und Coordinates. Beide Gate-Enden bleiben erreichbar.
- **Changed:** Die Detailansicht ersetzt Advanced → Optional Attribute. Beide Ansichten und alle drei Speicheraktionen verwenden dieselben Feldfreigaben und XML-Prüfungen.
- **Added:** Die Detailansicht unterstützt beide optionalen Schalter an Zaun- und Reisfeldwurzeln. «Save metadata» speichert sie unabhängig von der Geometrie.
- **Added:** Unter Advanced → Detail view lässt sich für jede Map die automatische, integrierte oder separate Detailansicht wählen.
- **Fixed:** Auch nach dem Speichern einer grossen Fenstergrösse lässt sich das Toolkit verkleinern. Beim Reiterwechsel bleibt die aktuelle Grösse erhalten.
- **Changed:** Bei offenen Placeable-Entwürfen genügt ein Klick zum Speichern, Verwerfen oder Abbrechen. Der schmalere Detailbereich lässt mehr Platz für den Baum.
- **Fixed:** Das Toolkit begrenzt die gespeicherte Fensterposition auf die verfügbare Hauptanzeige. Beide Detailaktionen bleiben bei 200 % Skalierung erreichbar.
- **Fixed:** Nach dem Neuladen sind die Details sofort bedienbar. Beim Abbruch des Schliessens bleiben Baumzweige und Filter erhalten. Statt Platzhaltern erscheint der Modtitel. Der Konflikthinweis beim Zusammenführen von Zäunen passt in die Statuszeile.
- **Fixed:** Die Details markieren Abweichungen zwischen Scenegraph und XML, darunter fehlende Schalter und reine I3D-Bilder. Die Konvertierung hebt die Auswahl vor dem Entfernen der Vorschau auf.
- **Fixed:** Beim Konvertieren von Basegame-Placeables schreibt das Toolkit `$data/` in die Karten-I3D. So findet das Spiel die XML im Grundspiel.
- **Added:** Die Detailansicht behält Entwürfe für sechs Metadatenfelder einschliesslich Bild je Placeable. Metadaten lassen sich einzeln, mit der Auswahl oder mit allen Änderungen speichern.
- **Added:** Im Reiter Fence lassen sich Modellkoordinaten von Zaunpunkten und beiden Gate-Enden einzeln oder als XYZ-Wert kopieren.
- **Fixed:** Partielle Aktualisierungen erhalten Auswahl und Scrollposition bei unveränderten Zaunzeilen.
- **Fixed:** Das Zurücksetzen direkter Stallzaun-Eingaben erhält den gedrehten Abschnitt und seine Gatebreite.
- **Fixed:** Beim Verbinden von Zäunen bleibt der verschobene Endpunkt auch nach der Aktualisierung der GE-Attribute an seiner neuen Position.
- **Fixed:** Beide Speicherwege schliessen eine unveränderte temporäre Zaunöffnung und wählen den Verbindungspunkt ohne XML-Schreibzugriff aus.
- **Fixed:** Tab und Enter übernehmen die Verschiebung eines Stallzaunabschnitts nur einmal.
- **Fixed:** Beim Aktualisieren der Zaunvorschau bleibt das ganze Gate ausgewählt. Unzulässige Neigung und Skalierung eines Abschnitts werden vor der Berechnung der Punktpositionen entfernt.
- **Fixed:** Beim Verschieben eines Stallzaunabschnitts bleibt die Gatelänge erhalten. Das Zurücksetzen des Stallzauns verschiebt den Abschnitt bei Winkeln nahe 90° kein zweites Mal.
- **Fixed:** Nach der automatischen Vorschau wird die Verschiebung eines Zaunanfangs beim Bestätigen mit Enter oder beim direkten Speichern nur einmal übernommen.
- **Fixed:** Die Release-Prüfung zählt Lua-Beispiele aus der Dokumentation und ihre XML-Testobjekte nicht mehr als Toolkit-Funktionen oder Aufrufstellen.
- **Fixed:** Beim Verschieben oder Drehen eines Stalls bleiben die ursprünglichen Gatelängen erhalten, auch wenn das anschliessende Panel leicht versetzt beginnt.
- **Fixed:** Die automatische Zaunvorschau erkennt jetzt auch das Verschieben des Start- oder Endpunkts im selben Frame wie das Öffnen des Abschnitts.
- **Fixed:** Wenn ein vorübergehend geöffneter Zaun am ursprünglichen Verbindungspunkt einrastet, zeigt die Vorschau wieder einen einzigen ausgewählten Punkt. Das funktioniert auch ohne XML-Änderung.
- **Fixed:** Vor dem Löschen eines Gates beim Geometrieaufbau hebt das Toolkit dessen Auswahl auf. So bleibt beim direkten Speichern keine gelöschte Gate-ID ausgewählt. Andere ausgewählte Knoten bleiben erhalten.
- **Changed:** Neue Zaunvorschauen speichern Serienschlüssel nur an Serien-Roots, die Sollskalierung nur an Gates und lokale Transformreferenzen nur an Stallzaun-Wrappern. Bestehende Vorschauen bleiben bis zum Neuaufbau nutzbar.

## [v1.0.1] - 2026-12-20

### English

- **Changed:** Fence previews reuse overlap results while world endpoints and fence runs stay unchanged. Moving a section triggers a fresh check. Single runs skip the check entirely. Outline order and distance tolerance stay the same.
- **Changed:** The preview calculates each segment’s endpoints once and shares transforms across a section. Spatial indexing reduces the work needed to find neighbours, overlapping gates and possible joins.
- **Fixed:** Competing automatic merges now skip both contacts. Save All preserves the moved endpoints without snapping them. Ambiguous joins produce one warning per save.
- **Fixed:** After a merge, adding a section targets the retained fence by its unique ID. Points, gates and sections remain selected after segment renumbering and preview rebuilds.
- **Changed:** Saving an edited fence orders its segments by directed run in the same XML write. Attributes start with `id`, `start`, `end`, followed by other attributes alphabetically. Unedited fences keep their order.
- **Fixed:** Saving a husbandry fence section updates its position and rotation relative to the barn. Closing the toolkit no longer reports six unsaved points after a successful save.
- **Fixed:** Preview updates, Save Selected Changes and Save All apply the same movement checks. Invalid fence coordinates block a barn move and preserve the fence’s alignment. Both save actions also reconcile temporarily opened sections.
- **Fixed:** The GIANTS Editor Attributes panel keeps the selected placeable or fence node available after saving or rebuilding the preview. A new Scenegraph selection takes priority over a pending refresh.
- **Changed:** Fence and gate catalogs reuse design data until XML reload. Batch merges rebuild the preview index once. The editors share preview updates, XML copying and verification, including element text.
- **Changed:** Placeable edits reuse the XML document checked after backup. External changes or duplicate IDs stop a single-placeable save. Unchanged XML stays untouched. Savegame import applies the same attribute rules to the preview and the saved copy and processes only missing entries.
- **Changed:** Creation and conversion share the preplaced object hierarchy. Import, deletion and external gate insertion handle dependency errors consistently. PowerShell helpers share path validation, ZIP creation and checksum handling. GitHub and ModHub use the same prefab ZIP.
- **Docs:** The quick start and fence workflows now include GIANTS Editor screenshots. The technical reference and gate-selection checklist have been updated.
- **Tested:** All 51 smoke tests passed in GIANTS Editor 10.0.14 on `1e02e61`. Additional checks covered 30 preview rebuilds, both T88 gate-selection cases, barn and fence section saves, and loading the unpacked prefab.

### Deutsch

- **Changed:** Die Zaunvorschau verwendet erkannte Überlappungen erneut, solange die Weltkoordinaten der Endpunkte und die Zuordnung zu den Zaunabschnitten gleich bleiben. Nach einer Verschiebung prüft sie erneut. Bei einem einzelnen Zaunabschnitt entfällt die Prüfung. Zeichenreihenfolge und Abstandstoleranz bleiben gleich.
- **Changed:** Die Vorschau berechnet die Endpunkte jedes Segments einmal und verwendet dieselbe Transformation für den ganzen Abschnitt. Ein räumlicher Index beschleunigt die Suche nach Nachbarn, überlappenden Toren und möglichen Verbindungen.
- **Fixed:** Bei konkurrierenden automatischen Zusammenführungen entfallen beide Verbindungen. «Save All» speichert die verschobenen Endpunkte ohne Einrasten. Mehrdeutige Verbindungen erzeugen eine Warnung pro Speichervorgang.
- **Fixed:** Nach einer Zusammenführung ordnet das Toolkit neue Abschnitte über die eindeutige ID dem beibehaltenen Zaun zu. Punkte, Tore und Abschnitte bleiben nach einer Neunummerierung oder einem Neuaufbau der Vorschau ausgewählt.
- **Changed:** Beim Speichern eines bearbeiteten Zauns ordnet das Toolkit die Segmente im selben XML-Schreibvorgang nach gerichteten Zaunabschnitten. Auf `id`, `start` und `end` folgen weitere Attribute alphabetisch. Unbearbeitete Zäune behalten ihre Reihenfolge.
- **Fixed:** Beim Speichern eines Stallzaunabschnitts aktualisiert das Toolkit dessen Position und Drehung relativ zum Stall. Nach erfolgreichem Speichern meldet es beim Schliessen keine sechs offenen Zaunpunkte mehr.
- **Fixed:** Die Vorschau, «Save Selected Changes» und «Save All» prüfen Bewegungen einheitlich. Ungültige Zaunkoordinaten blockieren das Speichern eines verschobenen Stalls. Der Zaun behält seine Ausrichtung zum Stall. Beide Speicherwege berücksichtigen auch vorübergehend geöffnete Abschnitte.
- **Fixed:** Das Attributfenster im GIANTS Editor zeigt das gewählte Placeable oder den Zaunknoten nach dem Speichern oder einem Neuaufbau der Vorschau weiter an. Eine neue Auswahl im Scenegraph hat Vorrang vor einer ausstehenden Aktualisierung.
- **Changed:** Zaun- und Torkataloge verwenden die eingelesenen Definitionen bis zum erneuten Laden der XML-Daten. Mehrere Zusammenführungen benötigen nur einen Neuaufbau des Vorschauindex. Die Editoren nutzen gemeinsame Funktionen für Vorschau, XML-Kopie und Nachprüfung einschliesslich Elementtext.
- **Changed:** Placeable-Änderungen verwenden das nach dem Backup geprüfte XML-Dokument. Externe Änderungen oder doppelte IDs stoppen das Speichern eines einzelnen Placeables. Unveränderte XML-Daten bleiben unangetastet. Der Spielstandimport verwendet dieselben Attributregeln für Vorschau und Kopie und verarbeitet nur fehlende Einträge.
- **Changed:** Erstellung und Umwandlung nutzen dieselbe Hierarchie für vorplatzierte Objekte. Import, Löschen und das Einfügen externer Tore behandeln Abhängigkeitsfehler einheitlich. Die PowerShell-Helfer teilen Funktionen für Pfadprüfung, ZIP-Erstellung und Prüfsummen. GitHub und ModHub verwenden dasselbe Prefab-ZIP.
- **Docs:** Der Schnellstart und die Anleitungen zur Zaunbearbeitung enthalten jetzt Aufnahmen aus dem GIANTS Editor. Die technische Referenz und die Prüfliste zur Torauswahl wurden aktualisiert.
- **Tested:** Alle 51 Smoke-Tests bestanden in GIANTS Editor 10.0.14 auf `1e02e61`. Weitere Prüfungen umfassten 30 Vorschau-Neuaufbauten, beide T88-Fälle zur Torauswahl, das Speichern von Stall und Zaunabschnitt sowie den Start des entpackten Prefabs.

## [v1.0.0] - 2026-12-19

### English

First release of ModPlaceableToolkit for Farming Simulator 25, tested in GIANTS Editor 10.0.14.

- Load and position base-game, map and mod placeables as temporary previews. Add referenced or imported preplaced objects and bring eligible placeables over from a savegame.
- Edit placeable metadata, fence sections and gates. Convert map-owned husbandries to preplaced objects while preserving their fences and metadata.
- Validate map data, unique IDs and mod dependencies. Save supported XML changes with backups, conflict checks and verification.
- Extract the ZIP into the editor's scripts folder, restart GIANTS Editor and launch ModPlaceableToolkit from the Scripts menu. The ZIP includes the MIT license and the release provides a separate SHA-256 checksum.
- A fresh ZIP installation passed validation and all 44 smoke tests in GIANTS Editor 10.0.14.

### Deutsch

Erster Release des ModPlaceableToolkits für Farming Simulator 25, geprüft in GIANTS Editor 10.0.14.

- Placeables aus dem Basisspiel, der Karte und Mods als temporäre Vorschauen laden und positionieren. Preplaced-Objekte als Referenz oder importierte Geometrie hinzufügen und geeignete Placeables aus einem Spielstand übernehmen.
- Placeable-Metadaten, Zaunabschnitte und Tore bearbeiten. Karteneigene Ställe als Preplaced-Objekte konvertieren und dabei Stallzäune und Metadaten erhalten.
- Kartendaten, eindeutige IDs und Mod-Abhängigkeiten prüfen. Unterstützte XML-Änderungen mit Backups, Konfliktprüfung und Nachverifikation speichern.
- Das ZIP in den Skriptordner des Editors entpacken, GIANTS Editor neu starten und ModPlaceableToolkit im Skriptmenü öffnen. Das ZIP enthält die MIT-Lizenz. Zum Release gehört eine separate SHA-256-Prüfsumme.
- Eine frische ZIP-Installation bestand die Validierung und alle 44 Smoke-Tests in GIANTS Editor 10.0.14.

## 2026-12-19

- **Tested:** Das Release-ZIP 1.0.0 mit MIT-Lizenz und SHA-256-Prüfsumme wurde frisch in GE 10.0.14 installiert. Der Start über das Nutzerskript-Menü, der Vorschauaufbau und die Validierung waren erfolgreich. Der Smoke-Test ergab `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Tested:** T77 bestand in GIANTS Editor 10.0.14. Ein map-eigener Pferdestall und sein Stallzaun blieben nach Konvertierung, Kartenspeicherung und vollständigem Neustart eindeutig zugeordnet und deckungsgleich. Der vollständige Smoke-Test ergab `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** Der statische Referenzcheck erkennt Lua-Kommentare und Zeichenketten in einem Durchlauf. Apostrophe in Kommentaren und Kommentarzeichen in Zeichenketten blendeten zuvor gültige Referenzen aus.
- **Tested:** T85 bestand in GIANTS Editor 10.0.14 nach Kartenspeicherung und vollständigem Neustart sowohl mit direkt verbundenen Doppel-Gates als auch mit genau einem Füllsegment. Der vollständige Smoke-Test ergab `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** Werden zwei benachbarte Gates mit ihrem gemeinsamen Zaunabschnitt verschoben, prüft das Toolkit die Gate-Reihenfolge relativ zum Abschnitt und erhält den gemeinsamen Anschlusspunkt exakt.
- **Fixed:** Bei einem teilweise überlagerten Gate bleiben beide Zaun-Placeables beim Aktualisieren der Vorschau und beim Speichern getrennt. Ein eindeutiger End-Start-Kontakt ohne Überlappung rastet weiterhin ein.
- **Tested:** T79 bestand in GIANTS Editor 10.0.14 für das bewegte Gate, das bewegte Zaunende und den zulässigen Einsegment-Gate-Merge. Der vollständige Smoke-Test endete mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

## 2026-08-30

- **Tested:** T87 bestand nach vollständigem GE-Neustart: Nach dem Löschen des Joints zwischen zwei Gates blieb die vollständige Gate-Einheit korrekt ausgewählt. Der anschliessende Smoke-Test endete mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** Fällt die Auswahlwiederherstellung nach `Delete Segment at Point` auf einen internen Gate-Kontrollpunkt, wird dieser neu über seinen Gate-Segmentindex auf die vollständige `gate_###`-Einheit hochgestuft. Dadurch bleibt insbesondere nach dem Löschen eines Joints zwischen zwei Gates nicht mehr ein einzelner Gate-Punkt ausgewählt.
- **Tested:** Nach vollständigem GE-Neustart blieb das vollständige ausgewählte Gate nach `Save Selected Changes` ausgewählt; der anschliessende Smoke-Test endete mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Zusätzlich wurde ein Einsegment-Gate in einem separaten Fence-Placeable erfolgreich mit einer normalen Serie desselben Zauntyps zusammengeführt.
- **Fixed:** `Save Selected Changes` erfasst neu auch die Auswahl einer vollständigen `gate_###`-Einheit. Nach dem partiellen Cache- und Preview-Neuaufbau wird das Gate über Laufzeitidentität und Segmentindex erneut im Toolkit-Baum sowie im Scenegraph ausgewählt. Entfernte frühere Segmente und Fence-Placeable-Merges werden vor der Wiederherstellung auf den neuen Gate-Segmentindex abgebildet.
- **Fixed:** Werden zwei zuvor direkt verbundene Gates durch die Bewegung einer starren `gate_###`-Einheit getrennt, ergänzt die Vorschau genau ein normales Füllsegment. Eine neu berechnete Vorschau-Topologie macht das temporär angehängte Segment bereits vor dem Speichern sichtbar. Beim Speichern werden Gate-Koordinaten und Segment gemeinsam atomar mit Backup, Konfliktprüfung und Nachverifikation übernommen; das neue Segment wird angehängt, sodass bestehende Segmentindizes und Gate-IDs stabil bleiben und der vollständige Neuaufbau weiterhin genau einen Zaunabschnitt bildet.
- **Fixed:** Wird das einzelne normale Segment zwischen zwei Gates durch eine Gate-Bewegung horizontal auf höchstens `0.500 m` zusammengeschoben, rastet die vollständige bewegte Gate-Einheit zuerst exakt am unveränderten Gate-Punkt ein; Gate-Breite und äussere Anschlussseite bleiben erhalten. Danach entfernt derselbe atomare Speicherpfad das Segment unabhängig von seiner XML-Position. Nachfolgende Segmente und Gates werden korrekt neu nummeriert, beide Gate-Seiten direkt verbunden und Vorschau sowie Kontrollpunkte vollständig neu aufgebaut. Damit ist auch der reale Rollback-Fall behoben, bei dem `0.018 m` Restlänge die direkte Nachverifikation zu Recht scheitern liess.
- **Added:** Das GE-Fixture bildet den Doppel-Gate-Roundtrip mit ungeordneter XML-Segmentreihenfolge, atomarem Einfügen, Backup, Reload, Zusammenschieben, atomarem Entfernen und erneutem Reload ab. Ein zweiter Fall prüft die Entfernung eines bereits vorhandenen Segments an einer mittleren XML-Position.
- **Fixed:** Wird ein Gate über das benachbarte Gate hinaus auf die Gegenseite verschoben, wird der unzulässige Reihenfolgenwechsel vor der Modell- und Vorschauübernahme erkannt. Die vollständige starre Gate-Einheit springt auf ihre letzte gültige Position zurück und eine eindeutige Warnung nennt das überquerte Gate. Dadurch entstehen weder eine nicht rückgängig zu machende Serienaufteilung noch zusätzliche Zaunabschnitte. Die zusätzliche Preview-Root-Absicherung verhindert weiterhin `Unknown entity id ... in link`-Fehler, falls eine anderweitig temporär aufgeteilte Topologie neu aufgebaut wird.
- **Changed:** Ein Einsegment-Gate ohne enthaltene beziehungsweise überlagerte Fremdgeometrie besitzt neu zwei kontrollierte Wiederherstellungs-Ränder. Ein bewegter reziprok eindeutiger `end -> start`-Kontakt innerhalb `0.500 m` darf es mit einer normalen Serie desselben Zaun-Designs verbinden, sowohl innerhalb eines Fence-Placeables als auch zwischen zwei passenden Fence-Placeables. Wird das Gate bewegt, folgen Partnerpunkt und vollständige Gate-Einheit translationsgleich; andere Designs, Mehrdeutigkeiten und unberührte Lücken bleiben ausgeschlossen.
- **Tested:** T85 bestand nach vollständigem GE-Neustart im realen Roundtrip: Die zuvor aufgeteilten Gate-/Panel-Serien liessen sich wieder zusammensetzen, der Seitenwechsel über das benachbarte Gate wurde ohne Topologieschaden zurückgesetzt und Gates konnten danach weiterhin zusammengeschoben sowie erneut getrennt werden. Der vollständige Smoke-Test endete mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

## 2026-08-29

- **Tested:** T84 bestand nach vollständigem GE-Neustart vollständig: Beim Löschen des äusseren Segments bleibt das Gate starr, die innere Verbindung folgt und die vollständige `gate_###`-Einheit wird ausgewählt. Der abschliessende Smoke-Test endete mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten Log traten keine neuen MPT- oder Lua-Laufzeitfehler auf.
- **Fixed:** Nach dem Löschen eines äusseren normalen Zaunsegments direkt neben einem Gate wird nun die vollständige verbleibende `gate_###`-Einheit statt eines ihrer internen Gate-Punkte ausgewählt. Dafür verwendet der Randlöschplan den bestehenden Gate-Auswahlpfad mit dem nach der XML-Neunummerierung gültigen Segmentindex.
- **Fixed:** Wird ein normaler Zaun-Start- oder Endabschnitt direkt neben einem Gate gelöscht, verschiebt der atomare Löschplan nun beide Gate-Punkte um dasselbe Delta und führt eine eindeutig angeschlossene innere normale Segmentseite mit. Zuvor wurde nur die äussere Gate-Seite auf den bisherigen Randpunkt gesetzt und dadurch die starre Gate-Breite verändert.
- **Tested:** Der korrigierte vollständige Smoke-Test für T82/T83 bestand nach vollständigem GE-Neustart mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Die Endpunkt-Auswahl, Gate-Segment-Einfügung und der isolierte Gate-Fall wurden ebenfalls real bestätigt; der danach entdeckte Randsegment-Löschfehler wird getrennt als T84 nachgetestet.
- **Changed:** Nach `Insert New Fence` und `Insert New Fence Section` wird der neue fachliche Endpunkt statt des Placeable- beziehungsweise Abschnitts-Roots ausgewählt. Dadurch kann die Länge unmittelbar über das bereits aktive Fencepoint-Gizmo angepasst werden.
- **Changed:** `Insert Segment at Point` akzeptiert auch ein ausgewähltes `gate_###`. Das Toolkit teilt den angrenzenden normalen Zaunabschnitt in gerichteter Reihenfolge hinter dem Gate, ersatzweise davor; das starre Gate selbst und isolierte Gates ohne angrenzendes Panel bleiben unverändert.
- **Tested:** Die manuellen T82-Fälle für Stallauswahl, Terrain-Joints, Validierungsabfrage sowie Fence-/Gate-Katalogfortschritt bestanden nach vollständigem GE-Neustart. Der Smoke-Test endete mit `43 bestanden, 1 fehlgeschlagen, 0 übersprungen`; einzig die neue Phase-5-Assertion erwartete beim zweiten beabsichtigten Validierungslauf noch den ersten Reload-Zählerwert. Das Fixture ist korrigiert, der Smoke-Nachtest bleibt offen, und im relevanten Log traten keine neuen Lua-Laufzeitfehler auf.
- **Fixed:** Nach `Save Selected Changes` für einen verschobenen oder gedrehten Stall wird der zuvor gewählte Stall-Root wieder im Scenegraph und Toolkit-Baum ausgewählt; der interne Stallzaun-Root übernimmt die Auswahl nicht mehr.
- **Fixed:** Nicht-Gate-Kontrollpunkte eines Stallzauns werden nach der Übernahme einer Stall-Parent-Translation oder -Y-Rotation erneut auf die aktuelle Terrainhöhe gesetzt. Die gespeicherten XML-Höhendeltas und die bereits korrekte Geometrieprojektion bleiben erhalten.
- **Changed:** `Validate Data` fragt bei ungespeicherten Preview-Änderungen zuerst nach dem Speichern. Bestätigen speichert atomar und validiert danach; Ablehnen bricht die Validierung ab, ohne die Vorschauänderungen zu verwerfen.
- **Changed:** Fence- und Gate-Kataloge werden über den bestehenden Fortschritts-Task geladen und zeigen während des Quellen-Scans einen Fortschrittsdialog.
- **Tested:** T81 wurde im realen GE abgenommen. Reference/Import, die drei Stallzaunvarianten, Ankerkorrektur, Gate-Behandlung, Mod-Stall-Pfad, Reload und vollständiger GE-Neustart bestanden; der abschliessende Smoke-Test endete mit `44 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Später gemeldete Nacharbeiten an Auswahlwiederherstellung, Terrainhöhe, Validierungsabfrage und Katalog-Fortschritt sind davon getrennt.
- **Fixed:** `Add Mod Placeable` bietet bei entpackten Mod-Ställen dieselbe Standard-/Randstück-/Ohne-Zaun-Auswahl wie der Preplaced-Workflow. Die gewählten Segmente werden in der bestehenden atomaren Creator-Transaktion gespeichert und die eingebettete Stallzaunvorschau wird direkt geladen.
- **Fixed:** Mod-Vorschauen ohne aufgelösten Anzeigenamen verwenden `xmlFilename` als Scenegraph-Namensfallback statt `(unnamed)`.
- **Fixed:** Der Phase-5-Smoke-Test erwartet bei bereits synchronisierten Preplaced-Daten keinen unnötigen Reparaturdialog mehr.
- **Changed:** Fehlen in der aktuellen Stallzaun-XML kompatible `FenceGate`-Segmente, erklärt die Meldung ausdrücklich, dass Stallzäune nur Gates ihres eigenen Designs verwenden.
- **Fixed:** Headless Smoke-Test-Kontexte ersetzen nicht mehr die globalen Dialog-Positionscallbacks des aktiven Toolkit-Fensters. Dadurch kann eine spätere Dialogbewegung keinen temporären Test-Backupordner mehr in das echte Mapprofil schreiben.
- **Added:** Beim Hinzufügen eines Preplaced-Stalls mit auflösbarer `husbandry.fence`-Konfiguration fragt das Toolkit nach der Platzierung nach `Standard fence`, minimalen `Start/end pieces` oder `Without fence`. Standardzäune übernehmen die geordneten Abschnittsknoten und Segment-IDs der Stall-XML; kurze Randstücke leiten ihre unterstützte Minimal-Länge aus `panel#length / panels#maxScale` ab.
- **Added:** `Validate Data` vergleicht den ersten und letzten Stallzaunpunkt mit den äusseren I3D-Gebäudeankern. Bestätigte Abweichungen werden über den bestehenden atomaren Fence-Speicherpfad mit Backup, Konfliktprüfung und Nachverifikation korrigiert; nur die betroffene Stallzaunvorschau wird neu aufgebaut.
- **Changed:** Neue Fence-Placeables und `Insert New Fence Section` verwenden die tatsächliche erste normale Panel-Länge der jeweiligen Fence-XML statt einer festen Startlänge von `2 m`.
- **Changed:** Der Placeable-Resolver übernimmt `husbandry.fence`-Datei, Abschnitte, Segment-IDs, Flags und geordnete I3D-Marker aus `parentFile`-Ketten. Creator, Validierung und Vorschau verwenden damit dieselbe aufgelöste Definition.
- **Added:** Der 44. Smoke-Test prüft Panel- und Minimal-Längen, Standard-/Randstückerzeugung und Gebäudeanker; das bestehende Parent-Resolver-Fixture prüft zusätzlich die geerbte Stallzaun-Konfiguration. Die reale GE-Abnahme T81 bleibt offen.
- **Docs:** T81 und die Benutzer-, Technik- und Restriktionsdokumentation beschreiben die drei Stallzaunvarianten, die dynamischen Zaunlängen sowie den bestätigten Anker-Korrekturpfad.

## 2026-08-28

- **Tested:** T80 wurde im realen GE vollständig abgenommen. Der Smoke-Test endete mit `43 bestanden, 0 fehlgeschlagen, 0 übersprungen`; der neue Test der Restriktions-Rückwege und sämtliche anwendbaren Auswahl-, Meldungs-, Reset-, Speicher-, Reload- und Neustartfälle bestanden. Im relevanten Logintervall traten keine neuen MPT-/Lua-Laufzeitfehler auf. Ein gesperrter Stallzaun-Randpunkt existiert im aktuellen Modell nicht und war deshalb nicht anwendbar.
- **Changed:** Benutzerseitige Abweisungen für Mod-Quellen, Konvertierung, Preplaced-Parents, Savegame-Import, Löschen sowie Fence-, Gate- und Strukturaktionen nennen neben dem konkreten Grund nun auch den Weg zurück in einen gültigen Arbeitszustand. Die zugrunde liegenden Stallzaun-, Gate-, Identitäts- und Transaktionsschutzregeln bleiben unverändert.
- **Added:** Der 43. Smoke-Test prüft exemplarisch, dass zentrale Restriktionsmeldungen eine konkrete Abhilfe für Ordner-, ID-, Gate-, Fence-Rand- und Savegame-Fehler nennen.
- **Docs:** `Restrictions.md` inventarisiert die allgemeinen, aktionsbezogenen und zaunspezifischen Sperren mit Schutzgrund und Rückweg, dokumentiert bereits entfernte Alt-Sperren und trennt statische Prüfung von der neuen GE-Abnahme T80.

## 2026-08-27

- **Tested:** Nach einem vollständigen GE-Neustart führte ein realer `Save Selected Changes`-Fall zwei passende Fence-Placeables mit sechs und einem Segment zu einem Ziel mit sieben Segmenten zusammen. Ziel-`uniqueId` und Root-Metadaten blieben erhalten, der Quell-Eintrag wurde entfernt, die Auswahl auf den neuen Joint wiederhergestellt und der vollständige Smoke-Test endete mit `42 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Gleichstand, `Save All Changes`, Negativ- und Gate-Randfälle aus T79 bleiben offen.
- **Added:** Zwei normale Fence-Placeables desselben aufgelösten Zaun-Designs werden beim Speichern einer reziprok eindeutigen bewegten `end -> start`-Verbindung atomar zusammengeführt. Das Placeable mit mehr Segmenten bleibt erhalten, bei Gleichstand entscheidet die höhere Gate-Anzahl und danach die `end`-Seite. Sämtliche Segment-Teilbäume des kleineren Eintrags werden verlustfrei vorangestellt oder angehängt; Quell-Eintrag, Auswahl, Cache und Preview werden danach auf das gemeinsame Ziel abgebildet.
- **Fixed:** Fence-Placeable-Kandidaten werden nach einem Cache-Refresh bei Bedarf erneut auf ihre absolute Fence-XML aufgelöst. Dadurch verhindert ein zwischenzeitliches Speichern nicht mehr das automatische Einrasten eines ansonsten passenden Gegen-Placeables.
- **Docs:** Die vor der README-Kürzung nicht vollständig abgeglichenen technischen Verträge wurden anhand des aktuellen Produktionssources in `TechnicalSpecification.md` und `FenceTechnicalSpecification.md` nachgetragen; die README bleibt als kompakte Einstiegsseite erhalten.
- **Docs:** Das README wurde auf eine kompakte Einstiegsseite reduziert und verweist für Benutzerabläufe sowie technische Details auf die jeweiligen Dokumentationsdateien.
- **Docs:** Nach der Verschiebung der ModPlaceableToolkit-Dokumentation wurden ungültige Querverweise in aktiven und archivierten Dokumenten korrigiert.
- **Documented:** Die aktiven technischen Spezifikationen und Restriktionen wurden mit dem aktuellen Produktionssource und den 41 registrierten Smoke-Tests abgeglichen. Korrigiert wurden insbesondere Transaktionsreihenfolge, Validierungsumfang, Dependency-Vertrag, Pfadauflösung, Fence-Toleranzen, Terrainprojektion, Transformzustand und noch verwendete Fencepoint-Attribute.
- **Documented:** Die offene XML-Zaunsegmentsortierung wurde aus dem README in die einzige aktive Aufgabenliste übernommen; das README verweist für weitere Planung nur noch auf `docs/techSpec/Tasks.md`.

## 2026-08-26

- **Tested:** Der vollständige GE-Nachtest bestätigte Randpunktverlängerung samt Konsolenausgabe, Einsegment-Placeable-Löschung, weiter bearbeitbare verbleibende Zaunvorschauen und die Root-Gizmos am logischen Start beider ungeordneter Zaunserien. Nach Korrektur der zwei aufgedeckten Fixture-Abweichungen endete der wiederholte Smoke-Test mit `41 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** Nach dem Löschen eines normalen Start- oder Endpunkts wird das Randsegment entfernt und der benachbarte Joint bis zur bisherigen äusseren Start- beziehungsweise Endposition verlängert. Der neue Randpunkt wird über seine erhaltene Segmentseite stabil ausgewählt; Status und Konsole melden die Segmentlöschung sowie die Joint-Verschiebung ausdrücklich.
- **Fixed:** Nach einer vollständigen Placeable-Löschung werden geänderte XML-Runtime-Keys nicht nur am Preview-Root, sondern auch an dessen Fencepoints, Serien-Roots und Gates aktualisiert. Fehlt dem Root sein Runtime-Key, wird der bisherige Kindknoten-Schlüssel aus dem gespeicherten XML-Index abgeleitet. Die verbleibenden Zaunvorschauen behalten dadurch ihre korrekte Auswahl- und Bearbeitungszuordnung.
- **Fixed:** Der Transform-Anker eines vollständigen Fence-Preview-Roots folgt dem logischen Start der gerichteten Zaunserie, die das erste XML-Segment enthält. Ist deren tatsächlicher Vorgänger erst später in der XML gespeichert, liegt das Root-Gizmo dadurch nicht mehr fälschlich an einem inneren Segment oder Gate.

## 2026-08-19

- **Fixed:** Zwei direkt verbundene Gates desselben Fence-Placeables bleiben in einer gemeinsamen Zaunserie als getrennte starre `gate_###`-Einheiten auswählbar. Der gemeinsame XML-Joint erhält je ein deckungsgleiches gate-lokales Handle, statt wegen doppelter Gate-Mitgliedschaft alle beteiligten Gatepoints zu sperren.
- **Changed:** Das automatische Zusammenführen prüft die 0,5-m-Toleranz nur noch horizontal in X/Z. Der Höhenunterschied Y blockiert keinen Kandidaten; beim Einschnappen werden alle XYZ-Koordinaten des gerichteten Gegenpunkts übernommen.
- **Changed:** Start und Ende derselben offenen Zaunserie dürfen sich wieder zu einem geschlossenen Ring verbinden. `Open/Close Fence at Point` schliesst eine unveränderte temporäre Öffnung ohne XML-Schreibzugriff oder bereitet einen kompatiblen dauerhaften Randpunkt zum Speichern vor.
- **Changed:** Die automatische Vorschauaktualisierung wendet denselben begrenzten `end → start`-Snap wie der Speicherpfad an und zeigt das Ergebnis sichtbar, bevor XML geschrieben wird. Unbewegte bestehende Lücken und mehrdeutige Kandidaten bleiben geschützt.
- **Added:** `docs/Planning/ModPlaceableToolkit/Restrictions.md` dokumentiert die aktuellen Öffnungs-, Verbindungs-, Gate-, Transform- und Speicherrestriktionen sowie bewusst entfernte und weiterhin offene Einschränkungen.
- **Added:** Gate- und Serien-Fixtures decken Same-Series-Schliessen, einen bewegten normalen Start gegen ein stationäres Gate-Ende mit grossem Höhenunterschied und die weiterhin horizontale X/Z-Grenze ab.

## 2026-08-18

- **Added:** Geschlossene reziprok eindeutige Zaunserien werden im Toolkit-Tree als `Zaunabs. ### (geschlossen)` gekennzeichnet. `Open Fence at Point` teilt einen ausgewählten normalen Joint zunächst nur in der Vorschau in zwei deckungsgleiche, getrennt auswählbare Randpunkte; erst eine tatsächliche Bewegung wird über den bestehenden atomaren Fence-Speicherpfad übernommen. Gate-Joints und Stallzäune bleiben geschützt.
- **Changed:** Das automatische Zusammenführen akzeptiert auch ein Gate am Start oder Ende einer echten mehrsegmentigen Zaunserie desselben Fence-Placeables. Beim Einrasten wird das vollständige starre Gate translationsgleich verschoben und seine innere Anschlussseite mitgeführt; isolierte, überlagerte und fremde Einsegment-Gates bleiben ausgeschlossen.
- **Added:** GE-Fixtures decken geschlossene und temporär geöffnete Serien, beide Gate-Richtungen, starre Gate-Translation sowie den Ausschluss isolierter Gate-Serien ab. Die reale GE-Abnahme ist noch offen.

## 2026-08-17

- **Changed:** `Clear All Previews`, `Save Selected Changes` und `Save All Changes` stehen nun dauerhaft oberhalb der Reiter direkt nach den Datenaktionen. Dadurch bleiben die häufig verwendeten Aktionen unabhängig vom aktiven Reiter in einem kurzen Mausweg erreichbar; `Advanced` enthält nur noch die selteneren Werkzeuge.
- **Tested:** T75 wurde nach der Panel-Layoutkorrektur im GE vollständig bestätigt; der Smoke-Test bestand mit `39 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Auch die abschliessende ergonomische Reihenfolge der dauerhaft sichtbaren Clear- und Save-Aktionen wurde im GE bestätigt.
- **Fixed:** Beim Wechsel auf `Fence` oder `Advanced` wird das sichtbare Toolbar-Panel nun neu eingepasst und das Fenster aktualisiert. Zuvor blieben die beim initialen Fensteraufbau versteckten Panel-Inhalte ohne brauchbare Geometrie und erschienen leer beziehungsweise nahezu unsichtbar am linken oberen Fensterrand.
- **Changed:** Die linke Toolbar verwendet die drei horizontalen Aktionsreiter `Placeables`, `Fence` und `Advanced`; Daten- und Speicheraktionen bleiben dauerhaft sichtbar. Der zuletzt gewählte Reiter wird pro Map gespeichert und ändert sich nicht automatisch mit der Tree-Auswahl.
- **Changed:** Im Fence-Reiter stehen alle vier Insert-Aktionen direkt nacheinander, gefolgt von Vorschau- und Strukturaktionen; `Delete Segment at Point` ist als letzte Warnaktion abgesetzt. Die beiden optionalen Boolean-Abschnitte sind in einem gemeinsamen Attribut-Editor im Reiter `Advanced` zusammengeführt.
- **Added:** GE-Fixtures prüfen Reiterreihenfolge, Sichtbarkeitsumschaltung, aktive Farbgebung, map-spezifische Reiterpersistenz und den Rückfall auf `Placeables` bei ungültigen gespeicherten Werten.
- **Changed:** Beim Konvertieren erhält eine generierte `placeable<Hash>`-ID das von `Add Placeable` verwendete Präfix `preplaced_<Name>_0`, während der abschliessende 32-stellige Hash unverändert bleibt. Benutzerdefinierte IDs ausserhalb des generierten Schemas werden nicht umgeschrieben.
- **Fixed:** `Import Savegame` ordnet alle generierten `placeable...`- und `preplaced_...`-Varianten unabhängig vom Präfix über den abschliessenden 32-stelligen Hash zu. Mehrdeutige Hashes innerhalb einer XML markieren bereits beim Cache-Aufbau beide Einträge als Fehler und sperren Import sowie Konvertierung vor dem Bestätigungsdialog beziehungsweise Schreiben; benutzerdefinierte IDs ohne diese Präfixe werden weiterhin exakt verglichen.
- **Added:** Die GE-Fixtures prüfen Präfixwechsel, präfixunabhängige Savegame-Zuordnung, den real beobachteten `placeable_<Name>_0<Hash>`-Grenzfall sowie die Cache- und Transaktionssperren bei Kollisionen.
- **Tested:** T74 wurde nach einem vollständigen GE-Neustart bestanden. Der Benutzer bestätigte Konvertierung, Savegame-Zuordnung, Kollisionssperren und benutzerdefinierte IDs; der vollständige GE-Smoke-Test endete mit `39 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Tested:** Die statische Bestandsprüfung der drei installierten FS25-Basegame-Maps und von Testkarte A fand unter zusammen `314` erkannten generierten IDs keine Kollision innerhalb einer Map.

## 2026-08-16

- **Tested:** Die vollständige Sourcecode-Prüfung umfasste alle `22` Lua- und `8` PowerShell-Dateien, XML-/JSON-/Prefab-Referenzen, LuaLS, Referenz- und Parserprüfungen sowie synthetische Archiv-, Textur- und Paketläufe. Die zwei gefundenen Paketverlust-Befunde wurden korrigiert und regressionsgeprüft; der vollständige Bericht steht in `docs/Planning/ModPlaceableToolkit/Archive/SourceCodeReview.md`.
- **Fixed:** `New-FS25ModPackage.ps1` und `New-ModPlaceableToolkitPrefab.ps1` erstellen ZIP und optionale Prüfsumme vollständig temporär und ersetzen bestehende Artefakte erst nach erfolgreichem Aufbau beziehungsweise erfolgreicher Prefab-Verifikation atomar. Bei gesperrten oder unlesbaren Quelldateien bleiben das bisherige ZIP und dessen Prüfsumme erhalten; veraltete Prüfsummen werden erst nach einem erfolgreichen Neubau ohne Prüfsumme entfernt.
- **Tested:** Die T73-Abschlussprüfung auf dem Funktionsstand `16f2045` bestätigte die T73-Aufrufpfade ohne weitere Lua-Codekorrektur. Der reale GE-Lauf lud zuletzt `387` Vorschauen bei `1` bereits vorhandenem Preplaced-Node und `0` Fehlern; der anschliessende Smoke-Test bestand mit `39 bestanden, 0 fehlgeschlagen, 0 übersprungen` und ohne neue Problemzeile im relevanten Logabschnitt. Ergänzend bestanden der Referenzcheck mit `308` öffentlichen Funktionen, `7` dynamischen Callbacks und `10` Testexporten, der Parserlauf über alle `8` PowerShell-Dateien, der XML-Parserlauf und `git diff --check`.
- **Tested:** T73 wurde im GIANTS Editor vollständig bestanden. Der optimierte Toolkit-Tree-/Preview-Index-Ablauf einschliesslich dateilosem Preplaced-Reload wurde bestätigt; der GE-Smoke-Test endete mit `39 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** `Reload XML Data` ordnet echte Preplaced-Einträge beim einzigen zusammengelegten Preview-Indexlauf vor dynamischen Teilen und Stallzäunen ihrem Scenegraph-Node zu. Ein absichtlich fehlendes `#filename` am `isPreplaced`-Eintrag erzeugt dadurch keine falsche `[MISSING_XML] Filename is empty`-Meldung mehr; die Quell-XML bleibt weiterhin im `xmlFilename`-Benutzerattribut des Scenegraph-Nodes.
- **Changed:** Neue Mod-Placeables, Fence-Katalog-Zäune und Preplaced-Placeables laden den XML-Cache ohne vorzeitigen Tree-Aufbau, erstellen beziehungsweise indexieren ihre Vorschau und aktualisieren den Toolkit-Tree danach genau einmal. Der Abschluss des schrittweisen Startladens aktualisiert bestehende Tree-Einträge statt den vollständigen Tree erneut aufzubauen und stellt nach dem Ergänzen der Kinder den zugeklappten Zustand der Fence-/Stall-Placeable-Nodes wieder her; eine ausgewählte Unterzeile öffnet ihren Pfad weiterhin gezielt. `Reload XML Data` vermeidet zwei redundante globale Preview-Index-Scans.
- **Added:** `Insert New Fence` öffnet einen Fence-Katalog für Basegame-, Map- und extrahierte Mod-Zäune. Herkunft, lokalisierter Anzeigename, kurzer XML-Dateiname und Storebild verwenden die bestehende Gate-Katalogdarstellung; nach der Auswahl erstellt der atomare Creator-Pfad ein unabhängiges Fence-Placeable mit einem 2-m-Startsegment samt Backup, Konfliktschutz, Vorschau, Auswahl und Dependency-Abgleich.
- **Changed:** `fenceSeries_###`-Transformgruppen sind als gesperrte GE-Gruppen markiert. Dadurch bleiben die direkt editierbaren Fencepoints eigenständige Ziele, während die erzeugte Abschnittsgeometrie nicht als ungeschützte interne Gruppe ausgewählt wird.
- **Tested:** Die vollständige T72-Abnahme für den Fence-Katalog und die gesperrten Zaunabschnitte wurde bestätigt; der GE-Smoke-Test endete mit `38 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Changed:** Der reale GE-Nachtest bestätigte die automatische Serienverbindung, den vollständigen Tree-Neuaufbau und die Auswahl des neuen gemeinsamen Joints. Der korrigierte Smoke-Test bestand mit `38 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** Das neue Serienverbindungs-Fixture erwartet nach einer gezielten Verbindung drei statt fälschlich nur eine verbleibende Serie: Das verbundene Segmentpaar bildet eine Serie, während das absichtlich vorhandene zweite Lückenpaar getrennt bleiben muss.
- **Fixed:** War beim Verbinden der Randpunkt einer anschliessend verschwindenden Zaunserie ausgewählt, wird nach `Save Selected Changes` der daraus entstandene gemeinsame Joint in Scenegraph und Toolkit-Tree ausgewählt. Die Wiederherstellung verwendet dafür die erhaltene angrenzende Segmentseite statt des nicht mehr gültigen Punkt- oder Serienindex.
- **Fixed:** `Save Selected Changes` baut nach einer automatischen Verbindung die Fencepoints und `fenceSeries_###`-Roots vollständig neu auf. Dadurch verschwindet der bisherige zweite Zaunabschnitt unmittelbar aus Scenegraph und Toolkit-Tree, analog zum bereits funktionierenden Neuaufbau nach `Delete Segment at Point`.
- **Added:** Beim Speichern rastet ein aktuell verschobener normaler Serien-Randpunkt innerhalb von zunächst 0,5 m auf genau einen reziprok eindeutigen Gegenpunkt ein. Nur `end → start` wird verbunden; `start/start`, `end/end`, mehrdeutige Treffer und bereits vorhandene kleine Lücken ohne bewegten Randpunkt bleiben unverändert. Nach dem Preview-Neuaufbau wird eine zuvor ausgewählte Serie anhand ihrer erhaltenen Segmentindizes auch dann wiedergefunden, wenn sie in der neuen gemeinsamen Serie einen anderen laufenden Index besitzt.
- **Changed:** Die Storebild-Vorschau im Gate-Katalog wird mit der nativen FS25-Storebildbreite von 512 Pixeln statt mit höchstens 256 Pixeln gezeichnet.
- **Fixed:** Der letzte `fencePoint_###_end` eines Zaunabschnitts übernimmt nun wie Start- und Joint-Punkte die lokale Richtung seines angrenzenden Segments. Dadurch ist auch das Transform-Gizmo des Endpunkts korrekt ausgerichtet, ohne den Pole doppelt zu drehen.
- **Changed:** Wird mit `Delete Segment at Point` das einzige Segment oder Gate eines normalen temporären Fence-Placeables gelöscht, entfernt das Toolkit automatisch das vollständige Placeable über den bestehenden atomaren Backup-, Verifikations- und Preview-Löschpfad. Stall- und echte Preplaced-Placeables behalten ihren Schutz.
- **Changed:** Der Gate-Dialog zeigt den kurzen ursprünglichen XML-Dateinamen nach dem lokalisierten Anzeigenamen, platziert den Store-Icon-Hinweis als schmale Zeile oberhalb der wieder vollbreiten Listbox und verschiebt die Viewport-Vorschau etwas nach oben.
- **Fixed:** Der oberhalb der Gate-Liste platzierte Store-Icon-Hinweis verwendet die von seinem vertikalen `UIRowLayoutSizer` verlangte obere Textausrichtung und erzeugt beim Öffnen des Katalogs keine Alignment-Warnung mehr.
- **Fixed:** Der cyanfarbene Vorschauhintergrund stammte von einer gegenüber der Bildanalyse vertikal gespiegelten DDS-V-Koordinate. Der Overlay-Renderer adressiert nun den tatsächlich neutralen, deckenden RGBA-Texel in der GE-Koordinatenrichtung.
- **Fixed:** Beim Löschen eines eingefügten Gates wird die eindeutig angrenzende, zuvor verkürzte normale Segmentseite in derselben atomaren Transaktion bis zur gegenüberliegenden Gate-Position verlängert. Dadurch bleiben weder eine Lücke noch ein künstlich getrennter Zaunabschnitt zurück.
- **Fixed:** Der Gate-Auswahldialog zeichnet weissen Hintergrund und dunklen Rahmen mit zwei nativen Overlays aus einer mit dem Editor gelieferten Textur. Damit ist die Fläche auch im GE-Draw-Listener sichtbar und benötigt weder das dort wirkungslose `drawFilledRect` noch den nicht auflösbaren Pfad `dataS/menu/base/graph_pixel.png`. Ein bereits offenes Choice-Fenster wird ohne den fehlerhaften `isVisible`-Aufruf geschlossen.
- **Fixed:** Der Gate-Katalog folgt `parentFile`-Ketten und berücksichtigt deren `attributes.set`, um geerbte beziehungsweise überschriebene Store-Namen und Store-Icons zu lesen. Für Basegame-Namen lädt er die Spiel-Lokalisierung einmalig in eine eigene I18N-Instanz, weil `g_i18n` im Editor diese Texte nicht enthält. Relative Icon-Pfade werden gegen die XML aufgelöst, in der das Icon tatsächlich definiert ist; verweist eine Basegame-XML auf eine nicht installierte PNG, wird die vorhandene kompilierte DDS-Datei desselben Namens verwendet.
- **Fixed:** Der experimentelle `fencePointCoordinates`-Root wurde zurückgenommen. Er meldete im realen GE 29 unveränderte Fencepoints als geändert und verursachte bei aktiver Auswahl einen trägen, ruckelnden Editor. Fencepoints verwenden wieder den stabilen serienlokalen Transformpfad; eine sichere direkt kopierbare Modellkoordinate bleibt offen.
- **Changed:** `Delete Segment at Point` speichert offene Änderungen desselben Zauns wie die übrigen Strukturaktionen automatisch über den atomaren Backup-Pfad und blockiert den Arbeitsablauf nicht mehr mit einer manuellen Save-or-discard-Aufforderung.
- **Fixed:** Der zusätzliche Koordinaten-Testcode überschritt das GE-Lua-Limit von 200 lokalen Registern und verhinderte das Kompilieren von `Test.lua`. Die Erweiterung wurde entfernt; der statische Referenzcheck schützt die betroffene grosse Testfunktion nun vor einer erneuten Überschreitung.
- **Added:** Gate-Fixtures prüfen das Schliessen der Gate-Lücke sowie geerbte Store-Namen und die Auflösung eines relativen PNG-Verweises auf die vorhandene kompilierte DDS-Datei.
- **Changed:** Der korrigierte vollständige GE-Smoke-Test wurde mit `37 bestanden, 0 fehlgeschlagen, 0 übersprungen` bestätigt. Alle Zaunbearbeitungs-Buttons funktionierten im manuellen Lauf einwandfrei; die erneute Sichtprüfung der nach diesem Lauf weiter korrigierten Basegame-Namen, Icons und Bildhintergründe bleibt offen.
- **Fixed:** Der reale Nachtest zeigt die Basegame-Storebilder nun im Gate-Dialog. Der zunächst weiterhin rote Hintergrund stammte vom roten Ein-Kanal-Format der verwendeten Editor-Textur; Hintergrund und Rahmen verwenden deshalb einen neutralen deckenden Texel der gebündelten RGBA-Textur. Die Vorschau setzt ihre Höhe wie gewünscht direkt auf ihre Breite. Die Namensauflösung bleibt trotz sichtbarer Bilder offen.
- **Changed:** Auch der nach der DDS- und Overlay-Nacharbeit ausgeführte GE-Smoke-Test bestand mit `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** Die nach dem Zwischencommit erneut untersuchte Basegame-Namensauflösung liest die kompakten Einträge `l10n.elements.e#k/#v` nun direkt mit dem bereits bewährten nativen XML-Pfad. Die zuvor verwendete separate `I18N`-Instanz lieferte im realen Gate-Katalog ohne Fehlermeldung keine Texte. Das Gate-Fixture fordert neu einen tatsächlich aufgelösten Basegame-Zaunnamen; die GE-Abnahme dieser Nacharbeit ist offen.
- **Fixed:** Der erste Lauf des nativen Lokalisierungspfads brach ab, weil der letzte `M79Utils.joinPath`-Aufruf seine zusätzliche interne `gsub`-Rückgabe in `table.insert` auffaltete. Dateinamen werden nun vor dem Einfügen ausdrücklich an einzelne lokale Variablen gebunden; ausserdem wird der Lokalisierungs-Cache erst nach einem abgeschlossenen Ladeversuch veröffentlicht.
- **Changed:** Der reale Nachtest bestätigt erstmals die aufgelösten Basegame-Zaunnamen im Gate-Katalog; der vollständige GE-Smoke-Test bestand mit `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

## 2026-08-15

- **Fixed:** Der Store-Icon-Wechsel liest die aktuelle Gate-Auswahl direkt aus der GE-Liste, statt einen nicht dokumentierten Callback-Parameter als Index zu behandeln.
- **Changed:** PNG- und DDS-Store-Icons verwenden im Gate-Auswahldialog genau denselben nativen Viewport-Renderer. Beim Wechseln oder Schliessen wird die vorherige Vorschau zuverlässig freigegeben; Mod- und Map-Dateien bleiben unverändert.
- **Fixed:** Der Gate-Auswahldialog ist für die DDS-Vorschau nicht-modal. Dadurch führt GE den benötigten Viewport-Draw-Listener auch bei geöffnetem Dialog weiter aus; eine zwischenzeitlich geänderte Scenegraph-Auswahl bleibt durch die bestehende Abschlussprüfung geschützt.
- **Known issue:** Der GE-Nachtest löst `dataS/menu/base/graph_pixel.png` nicht auf. Hintergrund und Rahmen fehlen deshalb, beim Listenwechsel bleibt nur das Icon des aktuellen Zauns sichtbar, und ein erneutes Öffnen des Dialogs ruft `isVisible` mit der falschen GE-Signatur auf.
- **Fixed:** Nach dem Löschen eines Fencepoints, Gates oder Zaunabschnitts wird der topologisch beziehungsweise in der XML benachbarte verbleibende Fencepoint, das Gate oder der Zaunabschnitt in Toolkit-Tree und Scenegraph ausgewählt, statt auf den Fence-Root zurückzufallen.
- **Known issue:** Das Löschen eines Gates entfernt bislang nur das Gate-Segment. Die beim Einfügen verkürzte normale Segmentseite wird nicht wieder verlängert; dadurch bleiben eine Lücke und ein zusätzlicher Zaunabschnitt zurück.
- **Known issue:** Ein Serien-Startpunkt besitzt als Kind des bereits positionierten `fenceSeries_###`-Roots lokal `0/0/0`. Die massgebende Modellposition ist im normalen Transformfeld nicht direkt kopierbar, wodurch eine exakte Ausrichtung zwischen getrennten Zaunabschnitten unnötig erschwert wird.
- **Fixed:** Nach dem Gate-Einfügen wird der sichtbare neue `gate_###`-Tree-Eintrag als direkte Quelle für den zugehörigen Scenegraph-Node verwendet. Wiederverwendete Tree-IDs verlieren beim Aufbau vorsorglich alle konkurrierenden Punkt-, Gate- und Abschnittszuordnungen, sodass ein Gate nicht mehr als alter Zaunabschnitt behandelt und eingeklappt wird.
- **Fixed:** `Reverse Fence Section` baut die sichtbare Vorschau unmittelbar aus dem verifizierten Transaktionsergebnis neu auf. Dasselbe korrigierte Modell wird beim Einfügen eines neuen Zaunabschnitts verwendet.
- **Changed:** Eindeutig gerichtete Zaunabschnitte mit Gates dürfen umgekehrt werden. Start und Ende des Gate-Segments werden atomar vertauscht, wodurch sich das Gate zusammen mit dem Abschnitt dreht; nur unvollständige oder mehrdeutige Topologien bleiben geschützt.
- **Fixed:** Die automatische Vorschauaktualisierung eines ausgewählten `Zaunabs. ###` oder Gates übernimmt nur dessen bewegte Fencepoints. Andere beobachtete Punkte desselben Zauns werden nicht mehr fälschlich als beispielsweise `63 moved point(s)` einbezogen.
- **Changed:** Fencepoints, Gates, Zaunabschnitte und normale Fence-Roots aktualisieren ihre Vorschaugeometrie nach einem stabilen Transformzustand automatisch, ohne die XML zu speichern. Strukturaktionen übernehmen offene Änderungen desselben Zauns vorab über den atomaren Speicherpfad, statt die zulässige Bearbeitung pauschal zu blockieren.
- **Added:** `Reverse Fence Section` kehrt einen eindeutig gerichteten normalen Zaunabschnitt atomar um, erhält Segmentindizes und unbekannte XML-Daten und stellt Vorschau sowie Auswahl gezielt wieder her.
- **Fixed:** Partielle Fence-Tree-Aktualisierungen erhalten die Auswahl von Placeable, Fencepoint, Gate oder Zaunabschnitt. Gate- und Abschnittseinfügungen aktualisieren nur betroffene Einträge; ein verspäteter Auswahlauftrag überschreibt keinen zwischenzeitlichen Benutzerwechsel mehr.
- **Changed:** Fence-Preview-Roots sind wie normale Placeable-Vorschauen gesperrt, damit ein Klick auf erzeugte Geometrie den fachlichen `mptPreview_*`-Root statt einer internen Geometriegruppe auswählt.
- **Changed:** Der Gate-Dialog ist mindestens 560 Pixel hoch, löst verfügbare `$l10n_...`-Store-Namen auf und zeigt nach Möglichkeit das Store-Icon des gewählten Zauns mit Text-Fallback.
- **Changed:** `Load Selected Preview` heisst nun `Retry Selected Preview` und beschreibt damit seinen verbleibenden Zweck als gezielter Wiederherstellungspfad für fehlgeschlagene oder wieder verfügbare Quellen. Die partielle Tree-Aktualisierung bleibt erhalten.
- **Changed:** Toolkit-eigene Konsolenausgaben verwenden einheitlich das Präfix `[MPT]`.
- **Docs:** Aufgabenstand, README und die bisher getrennten Zaunprüfungen T68 bis T71 wurden zu einem gemeinsamen manuellen Zaunworkflow-Test zusammengefasst.

## 2026-08-14

- **Fixed:** Neu eingefügte Gates und Zaunabschnitte werden im Toolkit-Tree sichtbar gemacht, indem ihre eingeklappten Zaun- beziehungsweise Abschnittseltern vor der Auswahl geöffnet werden. Beide Strukturpfade kombinieren ausserdem die sofortige Scenegraph-Auswahl des funktionierenden Fencepoint-Ablaufs mit dem verzögerten Nachlauf gegen nachgelagerte GE-Auswahlereignisse.
- **Fixed:** `Insert New Fence Section` verwendet jetzt denselben Kamera-/Terrain-Spawnpunkt wie `Add Placeable`, damit der neue 2-m-Zaunabschnitt im anvisierten sichtbaren Bereich statt am Ursprung des ausgewählten Abschnitts entsteht.
- **Fixed:** `Update Fence Preview` übergibt bei einem ausgewählten Fencepoint nur noch genau diesen Punkt an die Übernahmelogik; bei einem Gate wird ausschliesslich der notwendige Partner ergänzt. Der Einzelpunktpfad kann dadurch nicht mehr alle sonstigen beobachteten Abweichungen desselben Zauns als beispielsweise `65 moved point(s)` übernehmen und anschliessend speichern.
- **Changed:** Ein verschobener Fencepoint, ein Gate oder Zaunabschnitt kann direkt mit `Delete Segment at Point` entfernt werden. Änderungen, die ausschliesslich zum gelöschten Element gehören, werden nicht mehr unnötig vorab gespeichert; nur echte andere Änderungen desselben Placeables müssen vor dem partiellen Neuaufbau weiterhin gespeichert oder verworfen werden. `Insert Segment at Point` übernimmt vorhandene Änderungen weiterhin automatisch über den atomaren Backup-Pfad.
- **Changed:** `Delete Segment at Point` verarbeitet neben Fencepoints auch ausgewählte vollständige Gates und `fenceSeries_###`-Zaunabschnitte. Ein innerer Fencepoint wird sicher verschmolzen; bei einem Start- oder Endpunkt verschwindet der ausgewählte Randpunkt samt Randsegment, ohne den Nachbarpunkt an die alte Aussenposition zu ziehen. Gate- und Abschnittsauswahl entfernen ausschliesslich die zugeordneten XML-Segmente in einer atomaren Transaktion.
- **Added:** `Insert New Fence Section` erstellt im ausgewählten normalen Zaun einen unabhängigen Zaunabschnitt mit genau einem 2 m langen Standardsegment und selektiert dessen neuen Abschnitts-Root.
- **Changed:** Wird über `Add Mod Placeable`, `Add Placeable (Reference)` oder `Add Placeable (Import)` eine Fence-Definition gewählt, entsteht ein normaler Fence-Eintrag mit einem ersten 2-m-Zaunabschnitt statt eines leeren beziehungsweise ungeeigneten Preplaced-Eintrags.
- **Added:** Das GE-Smoke-Fixture prüft die atomare Löschung ausgewählter Gates und Zaunabschnitte sowie das Einfügen eines unabhängigen 2-m-Zaunabschnitts.

## 2026-08-13

- **Fixed:** Jeder `fenceSeries_###`-Root liegt im neutralen Zustand am Startpunkt seines Zaunabschnitts und ist entlang dessen erstem Segment um Y gedreht. Das Transform-Gizmo erscheint dadurch am bearbeiteten Abschnitt mit der passenden Orientierung statt am Start des gesamten Zauns.
- **Changed:** Zaunabschnitte erscheinen im Toolkit-Tree kompakt als `Zaunabs. ###`. Das Einklappen erfolgt erst nach dem Anhängen ihrer Fencepoints und Gates, damit der echte GE-Tree die Gruppen nicht beim weiteren Aufbau wieder öffnet.
- **Changed:** Die farbigen Zusatzlinien vollständig überlagerter Zaunabschnitte erhalten neben der bestehenden Höhentrennung einen seitlichen Versatz von je `4 cm`.
- **Fixed:** Unveränderte startverankerte Abschnitts-Roots werden mit einer kleinen Transformtoleranz und normalisierter Y-Winkeldifferenz geprüft. Gleichwertige Euler-Winkel oder Rundungsabweichungen markieren nach dem Laden nicht mehr sämtliche Abschnittspunkte als geändert.
- **Changed:** Überlagerungen werden statt einzelner Farbstriche als rechteckige Farbumrandungen mit unterschiedlicher Breite sowie Seiten- und Höhenversatz dargestellt.
- **Fixed:** Das UI-Fixture leert die native GE-Auswahl, bevor es das zuvor ausgewählte synthetische Gate und seine Preview-Nodes löscht. Dadurch bleibt kein ungültiger Auswahlverweis für den folgenden Fence-Test zurück.
- **Fixed:** Ein abweichender interner Sollwert des Abschnitts-Roots markiert nicht mehr pauschal alle zugeordneten Fencepoints als geändert. Entscheidend ist nun zusätzlich die effektiv beobachtete Weltposition jedes Punkts.
- **Changed:** Beim erneuten Öffnen des Toolkits wird ein bereits vollständig geladener Preview-Satz derselben Szene und `placeables.xml` wiederverwendet, ohne den Ladefortschritt nochmals zu starten.
- **Changed:** Ja-/Nein- und Auswahldialoge schreiben Titel, Fragetext und verfügbare Antworten zusätzlich in die GE-Konsole.
- **Fixed:** Die neutralen Translationen und Y-Rotationen der Abschnitts-Roots werden mit neun statt drei Dezimalstellen gespeichert. Koordinatenumrechnungen erzeugen dadurch über lange Zaunabschnitte keinen scheinbaren Positionsversatz mehr.
- **Fixed:** Beim Speichern werden nur noch die zuvor als bewegt erkannten Fencepoints übernommen. Eine Meldung über 21 Kandidaten kann dadurch nicht mehr nachträglich auf sämtliche 973 Punkte mehrerer Zäune anwachsen; bei Gates wird lediglich der notwendige Partnerpunkt ergänzt.
- **Fixed:** Ist beim Speichern ein `fenceSeries_###`-Node ausgewählt, werden Runtime-Key und Abschnittsindex vor dem Preview-Rebuild gesichert. Nach Cache-Reload und Tree-Aufbau werden der neue Abschnitts-Node im Scenegraph und `Zaunabs. ###` im Toolkit-Tree wieder ausgewählt. Dies gilt sowohl für `Save All Changes` als auch für den separaten Zaunpfad von `Save Selected Changes`.

## 2026-08-12

- **Changed:** Der vollständige GE-Smoke-Test bestätigte die Tests für Zaunabschnitte und die bereinigte Scenegraph-Auswahl mit `37 bestanden, 0 fehlgeschlagen, 0 übersprungen`; der vorherige native Absturz trat nicht mehr auf.
- **Fixed:** Das neue Test-Szenario für Zaunabschnitte im Objektbaum leert die GE-Auswahl, bevor es seinen ausgewählten synthetischen `fenceSeries_###`-Node löscht. Dadurch bleibt kein ungültiger nativer Auswahlverweis für den folgenden Fence-Test zurück, der GE zuvor mit `0xc0000005` zum Absturz brachte.
- **Fixed:** Die Erkennung eines vollständig auf einem fremden Segment liegenden Gates übernimmt wieder alle drei Rückgabewerte von `parseVec3`. Der Hintergrundlader bricht dadurch nicht mehr bei der ersten Gate-Prüfung mit einer Subtraktion auf `nil` ab.
- **Changed:** Die Zauntopologie bildet nur noch reziprok eindeutige gerichtete `end → start`-Verbindungen als Joint. `start/start`, `end/end`, mehrdeutige Verzweigungen und räumliche Berührungen bleiben als unabhängige editierbare Segmentseiten erhalten.
- **Added:** Jeder maximale gerichtete Zaunabschnitt besitzt einen eigenen `fenceSeries_###`-Preview-Root und erscheint im Toolkit-Tree als `Zaunabschnitt ###`. Translation und Y-Rotation wirken ausschliesslich auf die zugeordneten Segmente; X-/Z-Neigung und Skalierung werden zurückgesetzt.
- **Changed:** `Save Selected Changes` begrenzt Übernahme und XML-Schreibgruppe bei einem ausgewählten Zaunabschnitt auf dessen eigene Kontrollpunkte; ungespeicherte Änderungen anderer Zaunabschnitte bleiben ausgenommen.
- **Fixed:** Ein vollständig auf einem fremden normalen Segment liegendes Gate bildet einen eigenen Zaunabschnitt. Seine starre Gate-Einheit und der darunterliegende normale Joint beeinflussen einander beim Verschieben und Speichern nicht.
- **Changed:** Überlagerte Teilstrecken erhalten pro beteiligtem Zaunabschnitt eine stabile Zusatzlinie in Magenta, Orange-Rot, Grün oder Violett auf leicht unterschiedlicher Höhe; Gelb bleibt der GE-Auswahl vorbehalten.
- **Added:** Synthetische Topologie-Fixtures prüfen eindeutige Ketten, gleichgerichtete Endkontakte, Dreiweg-Verzweigungen, enthaltene Gates sowie serienbegrenzte Transformationen.

## 2026-08-11

- **Docs:** Das neue Modell für Zaunabschnitte trennt räumliche Berührungen von logischen `end → start`-Verbindungen, definiert eigene Wurzelknoten und Kontrollpunkte je Zaunabschnitt sowie eine spätere ausdrückliche Zusammenführung kompatibler Zaunabschnitte.
- **Changed:** Nach dem Gate-Neuaufbau versucht das Toolkit, den neuen `gate_###`-Node über zwei GE-Draw-Zyklen auszuwählen und gegen eine verspätete Leer-Auswahl zu bestätigen. Der reale Test vom 2026-08-11 zeigt, dass das eingefügte Gate damit noch nicht zuverlässig ausgewählt wird; der Auswahl-Nachlauf bleibt ein Zwischenstand für die weitere Diagnose.
- **Fixed:** Das Gate-Smoke-Fixture erstellt seinen temporären Backup-Ordner vor der atomaren XML-Transaktion. Die Gate-Prüfung bricht dadurch nicht mehr vor ihrer eigentlichen Schreib- und Verifikationslogik mit `Could not copy source XML: nil` ab.

## 2026-08-10

- **Fixed:** Vor dem Gate-Preview-Neuaufbau wird die Auswahl wie bei den stabilen Segmentaktionen geschützt geleert. Der anschliessend neu erzeugte `gate_###`-Node kann dadurch gezielt in Toolkit-Tree und Scenegraph ausgewählt werden, ohne dass der gelöschte frühere Fencepoint die Auswahl verzögert zurücksetzt.
- **Fixed:** Die rekursive Map- und Mod-Suche verarbeitet die von `Files.getFilesRecursive` gelieferten GE-Dateieinträge über deren `path`-Feld und ignoriert Verzeichnisse. Der Katalog übergibt nicht mehr irrtümlich eine Eintragstabelle an `string.lower`.
- **Fixed:** Native XML-Handles des Gate-Katalogs werden über den bestehenden `MPTXmlTransaction.closeXml`-Pfad freigegeben. Der in GE nicht vorhandene Aufruf `deleteXMLFile` bricht den Katalog nach dem ersten erfolgreich gelesenen Fence nicht mehr ab.
- **Fixed:** Die rekursive Gate-Suche liest Fence-Kandidaten mit dem nativen XML-Handle, ohne die für Placeable-Vererbung vorgesehene `XMLFile`-Initialisierung auszulösen. Dadurch kann eine fremde XML mit `parentFile` und fehlendem GE-Basisverzeichnis den gesamten Gate-Katalog nicht mehr in `XMLFile.initInheritance` abbrechen.
- **Fixed:** Toolkit und Smoke-Test laden die nicht mehrfach ausführbaren GIANTS-Kernmodule `XMLFile`, `XMLManager` und `Files` innerhalb derselben GE-Lua-Sitzung nur noch, wenn sie noch nicht vorhanden sind. Dadurch werden deren globale Tabellen bei einem erneuten Skriptstart nicht mehr durch einen abbrechenden zweiten `source`-Aufruf unvollständig überschrieben.
- **Fixed:** Der Gate-Katalog löst `$dataS`, `$data`, `$mapdir$`, absolute und relative StoreItem-Pfade deterministisch mit dem beim Toolkit-Start gesicherten Basisverzeichnis auf. Er verwendet dafür nicht mehr das in diesem GE-Callback unzuverlässige `Utils.getFilename`; die wiederholten Abbrüche mit `attempt to concatenate nil with string` entfallen damit für den gesamten Katalogpfad.
- **Added:** `Insert Gate at Point` zeigt die verfügbaren Tore des aktuellen Zauns sowie anderer Basegame-, Map- und extrahierter Mod-Zäune in einem abbrechbaren Auswahldialog mit klarer Herkunftskennzeichnung an.
- **Added:** Ein ausgewähltes Tor ersetzt mit seiner fest definierten Breite den Anfang beziehungsweise das Ende des angrenzenden Segments. Tore des aktuellen Designs werden in den bestehenden Zaunabschnitt eingefügt; fremde Tore entstehen als eigenes Einsegment-Fence-Placeable und ergänzen bei Mod-Quellen die erforderliche Abhängigkeit.
- **Changed:** Stallzäune bieten beim Gate-Einfügen ausschliesslich Tore ihrer eigenen Fence-Definition an. Zu kurze Segmente, Gate-Punkte, ungespeicherte Änderungen, eine während des Dialogs geänderte Auswahl und externe XML-Änderungen werden vor dem Schreiben abgelehnt.

## 2026-08-09

- **Fixed:** Die initiale UI-Auswertung meldet geladene Objekte auf Testkarte A nicht mehr vorzeitig als `MISSING_PREVIEW`. Validierungswarnungen werden erst nach Abschluss des Hintergrund-Ladevorgangs beziehungsweise des synchronen Fallbacks ausgegeben; die reale Abnahme T67 ist erfolgreich bestanden.
- **Docs:** Die separate XML-Sortierkorrektur für Zaunsegmente und eine platzsparendere Toolbar-Struktur mit noch zu bewertenden einklappbaren Gruppen oder Tabs sind als offene Folgearbeiten festgehalten.
- **Changed:** Die reale Abnahme auf Testkarte B T66 für das inkrementelle Hintergrund-Laden ist vollständig bestanden. Hauptfenster und Fortschrittsdialog wurden korrekt angezeigt; 375 Placeables, 8 Stallzäune und 137 dynamische Teile luden ohne Fehler, anschliessend bestand der bereinigte Smoke-Test mit `36 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Changed:** Das Toolkit-Hauptfenster erscheint vor dem initialen Vorschauaufbau. Placeables, dynamische Teile und Stallzäune werden danach in kleinen Paketen über den GE-Update-Loop geladen und in einem nativen Fortschrittsdialog angezeigt; der generische Fortschritts-Task kann auch von weiteren längeren Aktionen verwendet werden.
- **Changed:** Die reale Abnahme auf Testkarte B für den präzisen Stallzaun-Reset ist erfolgreich: Nach dem automatischen Root-Reset wurden keine Kontrollpunkte mehr als geändert erkannt und `Clear All Previews` zeigte keinen unnötigen Speicherdialog.
- **Fixed:** Das Zurücksetzen eines intern verschobenen oder gedrehten Stallzaun-Roots bewahrt seinen Vorschau-Transform mit hoher interner Genauigkeit. Dadurch werden entfernte Kontrollpunkte nach dem Reset nicht mehr durch Rundungsabweichungen als verschoben übernommen und `Clear All Previews` fragt nicht fälschlich nach deren Speicherung.
- **Changed:** Die reale Abnahme auf Testkarte B T64 für das automatische Zurücksetzen sämtlicher gesperrter Zaun-Transforms ist vollständig bestanden.
- **Changed:** Abgelehnte Zaun-Transforms werden automatisch auf den letzten gültigen Vorschauzustand zurückgesetzt. Gate-Breitenänderungen, verzogene Gate-Endpunkte, Gate- und Zaun-Skalierungen sowie Ganzzaunbewegungen bei ungültiger Segmentkette bleiben nicht mehr im Scenegraph stehen; zulässige Translation und Y-Rotation bleiben bei einer isolierten Skalierungs- oder Neigungskorrektur erhalten. Eine erfolgreich restaurierte Gate-Breite oder -Skalierung wird als Warnung gemeldet und lässt `Update Fence Preview` weiterlaufen, statt den bereits korrigierten Vorgang fälschlich als Fehler zu beenden.
- **Changed:** Die reale Abnahme auf Testkarte B T63 für terrainausgerichtete Stallzaun-Roots und Kontrollpunkte, unveränderte XML-Höhen, Punkt- und Stallbewegungen sowie Gate-Drehungen um einen positionsgleichen Endpunkt ist vollständig bestanden.
- **Fixed:** Ein Gate kann um einen unveränderten Endpunkt gedreht und gespeichert werden. Die Gate-Prüfung validiert weiterhin das vollständige Partnerpaar und seine konstante Breite, verlangt aber nicht mehr fälschlich, dass der positionsgleiche Drehpunkt selbst als geändert gespeichert wird.
- **Fixed:** Der interne Preview-Root eines Stallzauns und seine Nicht-Gate-Kontrollpunkte liegen in der Vorschau auf Terrainhöhe statt auf einer abweichenden rohen XML-Y-Höhe. Eine gespeicherte XML-Koordinate wird dadurch allein nicht verändert; echte Punkt- und Stallbewegungen werden als Delta zur visuellen Ausgangsposition übertragen.
- **Changed:** Die reale Abnahme auf Testkarte B T62 für reihenfolgeunabhängige Zauntopologie, getrennte grosse Lücken sowie Segmentbearbeitung an nicht aufeinanderfolgenden XML-Segmenten ist vollständig bestanden.
- **Fixed:** Die Zauntopologie wird unabhängig von der Reihenfolge der Segmentelemente in der XML aus räumlich passenden Start-/Endseiten aufgebaut. Der Cache ordnet zusammenhängende Läufe topologisch, behält aber die originalen XML-Indizes für Speichern sowie Segmentbearbeitung; echte grosse Lücken bleiben getrennte editierbare Laufgrenzen und mehrdeutige Verzweigungen gesperrt.
- **Changed:** Einfügen und Löschen unterstützen auch Joints, deren angrenzende Segmente in der XML nicht direkt aufeinanderfolgen. Die Auswahlwiederherstellung verwendet dafür die räumliche Zielposition statt einer angenommenen Listenposition.
- **Changed:** Die reale Abnahme auf Testkarte B T61 ist vollständig bestanden. Partieller Preview- und Toolkit-Tree-Neuaufbau, Auswahl, Gate-Jump, Statusfarben sowie Clear-, Load-, Save-, Boolean- und Segmentaktionen funktionierten wie vorgesehen. Der abschliessende Smoke-Test bestand mit `35 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- **Changed:** `Clear All Previews` aktualisiert nach Speichern oder Verwerfen nur die vorhandenen Tree-Roots und entfernt gezielt deren Zaun-Unterbäume. Ein vollständiger Toolkit-Tree-Neuaufbau entfällt im Erfolgsfall.
- **Changed:** `Load Selected Preview`, `Save Selected Changes` und die optionalen Boolean-Aktionen aktualisieren den betroffenen Tree-Eintrag partiell. Konvertieren und Löschen behalten wegen ihrer tatsächlichen Root-, Parent- und Indexänderungen den strukturellen Neuaufbau.
- **Changed:** Segment-Einfügen und -Löschen ersetzen im Toolkit-Tree nur noch den Unterbaum des betroffenen normalen oder eingebetteten Stallzauns und stellen danach die Fencepoint-Auswahl wieder her.
- **Fixed:** Stall-Roots verwenden wieder die normale grüne Objekt-Statusfarbe. Nur geladene normale Zaun-Roots und Zaun-Unterknoten sind braun; nach `Clear All Previews` werden nicht geladene normale Zäune wie andere ungeladene Objekte gelb.
- **Fixed:** Das Segment-Smoke-Fixture verwendet für einen restaurierten Joint die durch die neue Vorgänger-Semantik tatsächlich entstandene Mittelpunktposition. Der produktive XML-Konfliktschutz bleibt unverändert streng.
- **Changed:** `Jump Fence Points` steuert neben einzelnen Fencepoints nun auch Gates, da beide zur Zaunbearbeitung gehören. Beim Aktivieren gilt der sofortige Kamerasprung ebenfalls für ein bereits ausgewähltes Gate.
- **Changed:** `Insert Segment at Point` teilt an einem inneren Joint das davorliegende Segment. Dadurch lässt sich beispielsweise zwischen `gate_002` und `fencePoint_004_joint` ein Punkt einfügen, indem `fencePoint_004_joint` ausgewählt wird; Startpunkte teilen weiterhin das erste und Endpunkte das letzte Segment.
- **Changed:** Geladene normale Fence-Roots, die Stallzaun-Untergruppe `Fence`, Fencepoints und Gates verwenden im Toolkit-Tree exakt dasselbe helle Braun wie die Buttons der Gruppe `Fence Editing`.
- **Changed:** `Update Fence Preview` baut den Toolkit-Tree bei unveränderter Punktstruktur nicht mehr neu auf. Nach dem gezielten Geometrieaufbau werden nur die ersetzten `gate_###`-Node-Referenzen im bestehenden Tree aktualisiert.
- **Added:** `Jump to` springt beim Aktivieren sofort zur aktuellen Auswahl. Der neue pro Map gespeicherte Schalter `Jump Fence Points` kann Kamerasprünge für Zaunelemente separat deaktivieren, während Placeables und Parent-Gruppen weiterhin automatisch eingerahmt werden.
- **Changed:** `Insert Segment at Point` unterstützt neben inneren Joints auch offene Start- und Endpunkte. Es teilt dort das erste beziehungsweise letzte Segment am Mittelpunkt und selektiert den neu entstandenen Joint.
- **Changed:** Nach dem Einfügen oder Löschen eines Zaunsegments wird nur noch der betroffene Cacheeintrag aus dem verifizierten Transaktionsergebnis aktualisiert und die Geometrie samt Kontrollpunkten dieses normalen oder eingebetteten Stallzauns neu aufgebaut. Alle anderen Vorschauen und deren ungespeicherte Änderungen bleiben erhalten; die Konsole bestätigt den partiellen Neuaufbau mit dem Runtime-Schlüssel des Zauns.
- **Changed:** Die Toolbar bündelt `Update Fence Preview`, `Insert Segment at Point` und `Delete Segment at Point` in der eigenen hellbraunen Gruppe `Fence Editing`.
- **Changed:** Die reale Abnahme auf Testkarte B T60 ist vollständig bestanden. Einfügen und Löschen von Segmenten an inneren Joints sowie offenen Start- und Endpunkten funktionierte bei normalen und eingebetteten Stallzäunen einschliesslich Backups, Preview-Neuaufbau und Auswahlwiederherstellung. Der letzte Joint übernahm beim Löschen eines Endpunkts wie vorgesehen dessen bisherige Aussenposition und wurde zum neuen Endpunkt; der symmetrische Startfall verhielt sich entsprechend. Der abschliessende Smoke-Test bestand mit `35 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- **Added:** `Delete Segment at Point` führt auch die beiden verbundenen Randsegmente an einem editierbaren Start- oder Endpunkt zusammen. Der angrenzende Joint übernimmt die Position des gelöschten äusseren Punkts und wird beim Preview-Neuaufbau zum neuen Start- beziehungsweise Endpunkt; einzelne beziehungsweise isolierte Randsegmente bleiben geschützt.
- **Changed:** Stallzäune verwenden für eindeutige offene Start-, End- und Unterbruchpunkte dieselbe editierbare Punktlogik wie normale Zäune. Die Stallzaun-Sonderbehandlung sperrt weiterhin den internen Preview-Root und eine unabhängige Ganzzaunbewegung, nicht mehr jedoch einzelne eindeutige Segmentenden.
- **Fixed:** Nach der Scenegraph-Neuindexierung behalten normale und Stallzaun-Joints ihre Punktart. Die Segmentaktionen erkennen einen editierbaren Nicht-Gate-Joint zusätzlich über seine beiden aufeinanderfolgenden Segmentseiten und lehnen ihn nicht mehr wegen eines zuvor verlorenen internen `kind`-Werts ab.
- **Added:** An einem selektierten editierbaren Nicht-Gate-Joint kann das angrenzende Segment atomar am Mittelpunkt geteilt oder der Joint durch Zusammenführen zweier gleichartiger Segmente entfernt werden. Beide Aktionen erstellen ein XML-Backup, erhalten unbekannte Segmentattribute und Unterelemente, bauen die Vorschauen neu auf und selektieren den neuen beziehungsweise nächstgelegenen verbleibenden Steuerpunkt.
- **Changed:** Strukturelle Zaunbearbeitungen werden bei ungespeicherten Änderungen, Gates, offenen oder gesperrten Punkten sowie unterschiedlichen Segmentdefinitionen sicher abgelehnt.

## 2026-08-08

- **Changed:** Die realen Abnahmen auf Testkarte B T58 und T59 sind vollständig bestanden. Normale und Stallzaun-Gates, getrennte Läufe, Auswahl, Transformationen, Schutzpfade, atomarer Save, Konfliktschutz und Reload wurden bestätigt; der abschliessende Smoke-Test bestand mit `34 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- **Changed:** Stallzaun-Gates verwenden jetzt dieselbe vollständige bewegliche `gate_###`-Einheit wie normale Gates. Nur der Stallzaun-Root und reine Zaun-Start/-Endpunkte behalten die stallspezifische Bewegungssperre. Ein durch eine räumliche Lücke abgesetztes Gate bleibt eine vollständige Gate-Einheit; andere Stallzaun-Laufgrenzen bleiben gesperrt.
- **Fixed:** Die Topologieerkennung verbindet auf 1 cm tolerierte Segmentübergänge, ohne die millimetergenaue Änderungs- und Speichererkennung zu lockern. Dadurch bleibt das um 1 mm abweichende `GATE4m` von `placeableeff6e01b78f032571f46e517b065e8f6` eine vollständige Gate-Einheit, während die 26,3 bis 69,1 cm grossen Unterbrüche des Schweinestalls auf Testkarte B getrennte Läufe bleiben.
- **Fixed:** Der XML-Konfliktschutz merkt sich bei einem toleriert verbundenen Kontrollpunkt die ursprüngliche Endkoordinate des vorherigen und die ursprüngliche Startkoordinate des folgenden Segments getrennt. Dadurch blockiert ein bereits in der Map vorhandener 1-mm-Unterschied Reload oder Clear nicht mehr fälschlich als externe Koordinatenänderung; echte externe Änderungen bleiben geschützt.
- **Fixed:** Der Smoke-Test erkennt ausdrücklich, wenn `Test.lua` neuer als das bereits im GE geladene `MPTFencePreview`-Modul ist, und fordert dann einen vollständigen Toolkit-Script-Neustart statt irreführend einen verlorenen XML-Ausgangswert zu melden.
- **Fixed:** Das Gate-Tree-Fixture prüft die bestehende Fencepoint-Auswahl, bevor es das simulierte Punktmodell durch ein vollständiges Gate ersetzt. Dadurch scheitert der Smoke-Test nicht mehr an einem bereits absichtlich entfernten Tree-Eintrag.
- **Fixed:** Normale `newFence`-Einträge behandeln jede durch eine räumliche Lücke getrennte Segmentfolge als eigenen Zaunabschnitt mit editierbaren offenen Enden. Dadurch bleiben Gates am Ende eines Teilstücks und vollständig isolierte Gates als starre `gate_###`-Einheit verschiebbar und um Y drehbar; Stallzaun-Grenzen bleiben gesperrt.
- **Fixed:** Der Toolkit-Tree zeigt ein editierbares Gate deckungsgleich zum Scenegraph genau einmal als `gate_###` statt als zwei überlappende Gatepoints. Auswahl und Wiederherstellung werden in beiden Richtungen über die Gate-Segmentnummer synchronisiert.
- **Changed:** Der reale GE-Nachtest bestätigte die Totcode-Bereinigung, gemeinsame Preview-/Preplaced-Indexierung und T56 mit `34 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.
- **Changed:** Preview- und Preplaced-Neuindexierung teilen einen vollständigen Scenegraph-Durchlauf. Ausserdem entfallen ein doppelter Cache-Reload nach `Sync Selected` und wiederholte fehlgeschlagene Modtitel-Auflösungen für denselben Mod.
- **Removed:** Nicht mehr erreichbare Zaun-Transformhelfer sowie die seit dem atomaren Sofortspeichern unbenutzte Pending-ID-Queue mit Map-Save-Hook wurden entfernt. Der weiterhin aktive atomare Preplaced-Reparaturpfad erhielt eine neutrale Bezeichnung.
- **Fixed:** Der statische Referenzcheck trennt Produktionsaufrufe von ausdrücklich freigegebenen Testexporten, erfasst auch exportierte lokale Helfer und meldet korrekte Quelldateizeilen.
- **Added:** Die linke Toolbar zeigt den aktuellen Mapnamen ohne Präfix und fett direkt über `Data`, damit parallel geöffnete Toolkit-Fenster eindeutig unterscheidbar sind.
- **Fixed:** Die Testfixtures legen verschachtelte Mod-Verzeichnisse stufenweise an und vergleichen abwesende optionale Metadaten bei ansonsten identischen Werten. Extern gelöschte optionale Preplaced-Metadaten werden auch dann aus dem Scenegraph entfernt, wenn im Cache noch ein älterer Direktwert vorhanden ist.
- **Changed:** Sämtliche Einstellungen einschliesslich Fensterposition/-grösse, Dialogposition und `Jump to` werden pro Map gespeichert. Fenstergeometrie und Dialogposition bleiben dabei kompakte XML-Attribute. Vor jedem Schreiben wird der aktuelle Profilbestand erneut eingelesen, sodass zwei GE-Instanzen beim Speichern verschiedener Maps nicht mit veralteten Profillisten arbeiten.
- **Fixed:** `Lua/Testing/Test.lua` leitet den gesamten Lauf auf eine kopierte temporäre Einstellungsdatei um. Test-Backuppfade und andere temporäre Werte können dadurch das echte Mapprofil, insbesondere den `backupFolder`, nicht mehr überschreiben.
- **Changed:** Zwei abschliessende GE-Smoke-Läufe bestätigten die vollständigen Mapprofile, kompakten Positionsattribute, isolierten Testsettings und Metadatenkorrekturen mit jeweils `34 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** `xmlFilename` eines echten Preplaced-Scenegraph-Nodes bestimmt die Quellenart neu. Unpräfigiertes `data/...` wird dort als Basegame-Pfad behandelt; `$moddir$...` übernimmt Modname und Mod-Root auch dann, wenn der zugehörige `isPreplaced`-XML-Eintrag selbst keinen Dateinamen enthält. Dadurch laden die drei Basegame-Placeables auf Testkarte A und die sechs Produktionsdefinitionen auf Testkarte C wieder ohne verdoppelte I3D-Unterpfade.
- **Added:** Eigener Toolbar-Abschnitt für `boughtWithFarmlandOverwrite` direkt zwischen `Delete Selected Object` und `canBeDeletedOverwrite`. Checkbox sowie `Add / Update Attribute` und `Delete Attribute` verwalten den optionalen Drei-Zustandswert transaktional an Scenegraph-Node und XML-Eintrag.
- **Changed:** Die Toolbar ist breit genug für die vollständige Bezeichnung `boughtWithFarmlandOverwrite`; die Mindestbreite der Pfadfelder bleibt unverändert geschützt.
- **Fixed:** `Jump to` fokussiert bei einem Zaun- oder Hecken-Preview-Root dessen Anker am ersten Segmentstart statt der Bounding-Box aller Segmente. Dadurch springt die Kamera bei über die ganze Map verteilten Heckenläufen nicht mehr zur weit entfernten Gesamtmitte.
- **Changed:** `boughtWithFarmlandOverwrite` verwendet wie `canBeDeletedOverwrite` einen optionalen Drei-Zustands-Wert. Fehlt das XML-Attribut, wird beim Laden kein Scenegraph-Benutzerattribut und insbesondere kein angenommener Standardwert `true` erzeugt; explizites `false` und `true` bleiben erhalten.
- **Fixed:** Unveränderte Vorschauen auf Testkarte B ohne `boughtWithFarmlandOverwrite` werden beim Reload nicht mehr fälschlich als geänderte Metadatensätze erkannt.
- **Fixed:** Fence-Definitionen dürfen für Pole und Panels direkte numerische I3D-Nodepfade verwenden. Dadurch werden die Hecken-Segmente der Abhängigkeit auf Testkarte B vollständig aufgebaut, statt irreführend als Definitionen ohne Panels protokolliert zu werden.
- **Fixed:** Die Transformvalidierung ignoriert physikalische Quaternion-Abweichungen bis zur halben Einheit der gespeicherten Rotationspräzision. Dadurch erzeugt GE-Rundungsrauschen nahe ±90 Grad keine falschen `TRANSFORM_CHANGED`-Warnungen; sichtbare Änderungen ab der zweistelligen Speicherpräzision bleiben erkennbar.
- **Fixed:** Unpräfigierte `data/...`-I3D-Pfade aus Mod- und Map-XML-Dateien werden gegen den jeweiligen Quell-Root aufgelöst; nur Basegame-Quellen und explizite `$data...`-Pfade verwenden das Spielverzeichnis. Dadurch können die Ziel-Dateien der 41 betroffenen I3D-Referenzen auf Testkarte B geladen werden.
- **Fixed:** Mehrere getrennte `newFence`- oder `husbandryFence`-Läufe innerhalb eines Placeables gelten nicht mehr als gebrochene Segmentkette. Die Validierung meldet weiterhin unlesbare Start- oder Endkoordinaten. Getrennte normale Zaungrenzen sind editierbare offene Enden; reine Stallzaun-Laufgrenzen bleiben gesperrt, während vollständige Gate-Segmente beweglich bleiben.
- **Changed:** Normale Zaun-Einträge und vollständige `[STALL]`-Nodes mit Stallzaun werden bei jedem Aufbau des Toolkit-Trees initial zugeklappt. Dadurch bleiben grosse Maps mit vielen Placeables übersichtlich. Reine Tree-Refreshes können einen Fencepoint wiederherstellen; `Reload XML Data` selektiert nach dem vollständigen Preview-Neuaufbau bewusst nur den zugehörigen Zaun beziehungsweise Stall. Der reale T54-Lauf bestätigte dieses Verhalten.
- **Changed:** Die Einstellungen werden pro Map gespeichert. Die Zuordnung verwendet zuerst den normalisierten vollständigen Map-I3D-Pfad und zusätzlich `modDesc.maps.map#id`, damit das Profil nach einer Pfadänderung erhalten bleibt. Bisherige globale Werte werden bewusst nicht migriert.
- **Added:** Ein isoliertes XML-Roundtrip-Fixture prüft getrennte vollständige Map-Profile, die Wiederherstellung über `map#id` nach einer Pfadänderung und den Scene-Pfad-Fallback ohne Map-ID.
- **Changed:** Die visuelle T52-Sequenz bestätigte vollständige kurze, mehrzeilige, lange sowie pfad- und ID-lastige Dialoge, relative Positionierung und korrektes Weiterschalten nach `OK`, `Confirm`, `Cancel` und `X`. Nach dem abschliessenden GE-Neustart startete auch das Toolkit wieder vollständig ohne neuen Lua-Laufzeitfehler; offen bleibt nur ein zusätzlicher echter langer Toolkit-Fehler- oder Sicherheitsdialog.
- **Fixed:** Ein eigenes `MPTDialog`-Modul ersetzt die uneinheitlich skalierten GE-Standarddialoge des Toolkits. Informations-, Fehler- und Ja/Nein-Dialoge verwenden nun dieselbe Innenbreite und umbrechen auch lange Pfade sowie `uniqueId`s kontrolliert, damit kein Text am Fensterrand abgeschnitten wird. Sie erscheinen standardmässig zentriert über dem aktuellen Toolkit-Fenster; ein manuell veränderter relativer Versatz wird gemeinsam gespeichert, während die Grösse inhaltsabhängig bleibt.
- **Fixed:** Beim Schliessen eines Toolkit-Dialogs über `X` wird das Fenster mit Reentrancy-Schutz explizit geschlossen und dessen Callback erst nach zwei vollständigen GE-Draw-Durchläufen ausgeführt. Dadurch ist das alte Fenster vollständig entfernt, bevor ein Callback den nächsten Dialog einer Sequenz öffnet.
- **Added:** `Lua/Testing/TestMPTDialogs.lua` zeigt sechs kurze, mehrzeilige, lange und pfadlastige Informations- und Bestätigungsdialoge nacheinander zur visuellen GE-Kontrolle an. Der Smoke-Test prüft zusätzlich die verlustfreie Umbruchlogik.
- **Added:** `Validate Data` gleicht echte Preplaced-Scenegraph-Objekte und `isPreplaced`-Einträge der Map-`placeables.xml` bidirektional über die vollständige `uniqueId` ab. Eigene Fehlercodes unterscheiden fehlende Scenegraph-Objekte, fehlende XML-Einträge, fehlende Scenegraph-IDs und doppelte Scenegraph-IDs.
- **Added:** Fehlt zu einem echten Preplaced-Scenegraph-Objekt der XML-Eintrag, kann `Validate Data` ihn mit Backup aus `uniqueId` und den unterstützten Benutzerattributen rekonstruieren. `No` löscht stattdessen das verwaiste Scenegraph-Objekt. Fehlt umgekehrt das Scenegraph-Objekt, wird nur das gesicherte Löschen des nicht rekonstruierbaren XML-Eintrags angeboten.
- **Changed:** `Import Savegame` lädt den Map-Cache vor der Analyse neu und sperrt den Import bei einer Preplaced-Asynchronität. Der Abgleich wird unmittelbar vor dem Schreiben wiederholt; die vorhandenen Prüfungen auf fehlende und doppelte XML-`uniqueId`s bleiben vorgeschaltet.
- **Changed:** `Validate Data` lädt den XML-Cache vor jedem Scan automatisch neu. Externe Änderungen werden dadurch ohne vorgängigen Klick auf `Reload XML Data` erkannt; vorhandene Preview-Nodes werden dabei nicht neu aufgebaut oder gelöscht.
- **Added:** Die Smoke-Fixtures prüfen alle vier blockierenden Preplaced-Synchronisationsfälle, einen korrekt zugeordneten Eintrag, die XML-Rekonstruktion mit Metadaten und Backup, beide sicheren Löschrichtungen und den automatischen Cache-Refresh vor dem Scan.
- **Changed:** Die realen T50- und T51-Abnahmen bestätigten sämtliche Preplaced-Befunde, beide Reparaturrichtungen, Import-Sperren und die Erkennung externer XML-Änderungen ohne manuellen Reload. Der abschliessende Smoke-Test bestand mit `32 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im zugehörigen Logabschnitt traten keine Lua-Laufzeitfehler auf.

## 2026-08-07

- **Changed:** Der reale GE-Nachtest bestätigt den gezielten Stallzaun-Reload, die korrekte Map-Klassifikation des importierten `nl1622_2000`-Silos, den unveränderten Import echter externer Mods sowie den Dependency-Abgleich. Der Smoke-Test bestand mit `31 bestanden, 0 fehlgeschlagen, 0 übersprungen`; im relevanten GE-Log traten keine neuen Lua-Laufzeitfehler auf.
- **Fixed:** Nach der Konvertierung eines Stalls wird dessen erhaltener `husbandryFence` gezielt unter dem neuen Preplaced-Stall nachgeladen, ohne weitere Stallzäune anzufassen.
- **Fixed:** Der Savegame-Import erkennt `$moddir$`-Placeables als Map-Inhalt, wenn der relative Quelldateipfad im aktuellen Map-Mod-Root existiert. Solche Einträge verlieren `modName`, erhalten einen map-relativen `filename`-Wert und behalten ihren vollständigen XML-Unterbaum; echte externe Mods bleiben unverändert.
- **Changed:** Basegame- und Map-Ställe mit `husbandryFence` dürfen zu Preplaced-Placeables konvertiert werden; der Stallzaun bleibt als unveränderte XML-Konfiguration erhalten. Mod-Ställe, normale Zäune und Reisfelder bleiben ausgeschlossen.
- **Changed:** Die T48-GE-Prüfungen einschliesslich der nachgeholten Map-Placeable-Konvertierung mit map-relativem `xmlFilename` wurden ohne Fehler bestätigt. Offen bleibt nur der später ergänzte Map-Stall-Fall mangels geeignetem Testobjekt.
- **Added:** `Convert Placeable` wandelt ein ausgewähltes einfaches Basegame- oder Map-Placeable nach Bestätigung in ein echtes referenziertes Preplaced-Objekt unter `preplacedPlaceables` um. Der aktuelle Preview-Transform beziehungsweise der XML-Transform, die vorhandene `uniqueId` und unterstützte Metadaten bleiben erhalten.
- **Changed:** Die Konvertierung ändert innerhalb der gemeinsamen atomaren Backup-, Konflikt-, Rollback- und Nachverifikationslogik nur die erforderlichen Attribute des betroffenen XML-Eintrags. Vorhandene Sub-Elemente und unbekannte Attribute bleiben unverändert erhalten.
- **Changed:** `Delete Selected Object` ist orange hervorgehoben und durch einen zusätzlichen Abstand von den vorherigen Aktionen getrennt.
- **Added:** Smoke-Fixtures prüfen die Konvertierbarkeit, die atomare XML-Umwandlung, den Erhalt vorhandener Sub-Elemente und unbeteiligter Einträge sowie die Löschbutton-Darstellung.

## 2026-08-06

- **Changed:** `Clear All Previews` löscht ohne ungespeicherte Änderungen direkt. Bei Änderungen fragt genau ein Dialog, ob vor dem Löschen gespeichert werden soll; `Yes` speichert und löscht, `No` verwirft und löscht. Ein optionaler Completion-Callback erhält nach dem tatsächlichen Abschluss das Ergebnis.
- **Changed:** Die UI bezeichnet `modExtractFolder` als `Extracted Mod Folder`, verwendet `Select Mod Folder` und zeigt nach der Auswahl einen tatsächlichen Mod-Unterordner als Beispiel in Status und Konsole.
- **Docs:** Die nicht benötigte Empfehlung für eine zusätzliche Dependency-Bestätigung wurde entfernt; der bestehende konservative, gesicherte Abgleich bleibt unverändert.
- **Changed:** Die reale T46-Abnahme bestätigte die Skalierungs- und Laufzeitoptimierungen auf der Testkarte ohne wahrnehmbare Regression; Öffnen, Reload, Validate und Clear wirkten subjektiv eher schneller. Der Smoke-Test endete mit geladenen Vorschauen bei `29 bestanden, 0 fehlgeschlagen, 1` erwartetem Skip und nach dem Clear bei `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Reload meldete `50 geladen, 44 vorhanden, 0 fehlgeschlagen`, Clear entfernte `50` temporäre Vorschauen, und im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.
- **Changed:** Preview-Indexierung und Runtime-Key-Neuzuordnung verwenden pro Refresh denselben Scenegraph-Fundbestand; Validierung und Clear vermeiden ebenfalls redundante vollständige Preview-Traversierungen.
- **Changed:** Preplaced-Scenegraph-Zuordnung verwendet Indizes für `uniqueId` und normalisierte XML-Dateinamen statt einer vollständigen Kandidatensuche pro XML-Eintrag. Vorhandene Stallzaun-Vorschauen werden direkt über den Runtime-Key-Index gefunden.
- **Changed:** Cache-Reloads prüfen jedes Mod-Verzeichnis nur einmal, merken auch fehlende Mod-Titel negativ und verwenden bereits aufgelöste Placeable-Definitionen im selben Ladezyklus erneut. Der initiale Preview-Load vermeidet einen unmittelbar vorausgehenden doppelten Index-Refresh.
- **Changed:** Die per Frame gezeichnete Umrandung eines verschobenen Zauns transformiert Segmentkoordinaten direkt numerisch und vermeidet temporäre Segmenttabellen sowie Formatierungs- und erneute Parse-Schritte.
- **Added:** Das Cache-Fixture prüft, dass mehrere Einträge desselben Mods nur eine Verzeichnisabfrage auslösen und trotzdem einzeln als fehlend markiert werden.
- **Changed:** Zwei reale GE-Smoke-Läufe bestätigten die Fehlerkorrekturen: mit geladenen Vorschauen `29 bestanden, 0 fehlgeschlagen, 1` erwartungsgemäss übersprungen und nach dem Clear `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`. Der rootlose eingebettete Clear-Pfad entfernte genau eine temporäre Vorschau, und im relevanten Logabschnitt traten keine neuen Lua-Laufzeitfehler auf.
- **Fixed:** `Clear All Previews` erreicht eingebettete Stallzaun-Vorschauen auch dann, wenn kein globaler temporärer Preview-Root existiert; der echte Stall-Parent bleibt erhalten.
- **Fixed:** Der XML-Handle aus `getPreplacedConfigEntries()` wird nach dem Einlesen zuverlässig geschlossen.
- **Fixed:** Cache-Issues und daraus abgeleitete Statusbefunde werden pro Fehlercode und XML-Runtime-Eintrag nur einmal ausgegeben; doppelte IDs bleiben pro betroffenem Eintrag sichtbar.
- **Added:** Smoke-Fixtures prüfen den rootlosen Clear-Aufrufer, den Preplaced-Konfigurationsscan und die exakten Anzahlen für `MISSING_UNIQUE_ID`, `DUPLICATE_UNIQUE_ID` und `MISSING_MOD`.
- **Changed:** Der Testlauf nach Entfernung der unveröffentlichten Legacy-Root-Kompatibilität wurde vom Benutzer erfolgreich bestätigt; eine konkrete Testanzahl wurde nicht gemeldet.
- **Removed:** Die unveröffentlichte Kompatibilitätslogik für den alten Scenegraph-Root `ModPlaceables` wurde aus Preview-Traversierung, Validierung, Tests und aktueller Dokumentation entfernt.

## 2026-08-05

- **Changed:** Der abschliessende T43-Nachtest bestätigte nach der Fixture-Korrektur alle `30` Smoke-Tests ohne Fehler oder übersprungene Tests. Zusammen mit den zuvor erfolgreichen manuellen Stallzaun-, Gate-, Reset- und Selected-Save-Prüfungen ist T43 vollständig abgenommen.
- **Fixed:** Der ausgewählte Stall-Speichertest verwendet die vom Testläufer aufgelöste Toolkit-Klasse statt des im lokalen GE-Skript-Namespace nicht verfügbaren globalen Namens. Damit prüft das Fixture den Auswahlfilter ohne `attempt to index nil with 'filterUnsavedPreviewChanges'`.
- **Fixed:** X-/Z-Neigungen kompletter `gate_###`-Nodes und des Stallobjekts werden vor Update, Unsaved-Prüfung oder Speichern automatisch auf `0 / Y / 0` normalisiert; Position und physisch ermittelte Y-Rotation bleiben erhalten.
- **Changed:** `Save Selected Changes` speichert beim ausgewählten Stallobjekt dessen Transform und Metadaten zusammen mit allen zugehörigen Stallzaun-Verschiebungen in derselben atomaren XML-Transaktion. Die Auswahlbegrenzung verhindert dabei das Mitspeichern anderer veränderter Placeables oder Zäune.
- **Fixed:** Über `Import Savegame` neu übernommene Tierhaltungen mit `husbandryFence` verwenden nun ihr geladenes temporäres Placeable als Parent der Stallzaun-Vorschau; ein echtes Preplaced-Scenegraph-Match ist dafür nicht mehr erforderlich.
- **Fixed:** Die reine Segmentketten-Validierung akzeptiert die in realen Spielständen beobachtete Rundungsabweichung von bis zu knapp einem Zentimeter. Die millimetergenaue Erkennung tatsächlicher Punktänderungen bleibt unverändert, und getrennte Koordinaten werden beim Gesamttransform nicht zusammengezogen.
- **Fixed:** Preview-Indexierung und Runtime-Key-Neuzuordnung traversieren auch temporäre Placeable-Vorschauen weiter, damit darin eingebettete Stallzaun-Vorschauen über ihren eigenen Runtime-Key gefunden, nach XML-Indexverschiebungen neu zugeordnet, gespeichert und entfernt werden können.
- **Changed:** Stallzaun-Vorschauen werden als ausgeschlossene temporäre Unterhierarchie direkt am zugehörigen Stallobjekt erstellt. Verschieben und Y-Drehen des Stallobjekts transformiert dadurch Stall und Zaun gemeinsam; die resultierenden Weltkoordinaten aller Start-, End- und Verbindungspunkte werden über den bestehenden atomaren Fence-Speicherpfad übernommen.
- **Fixed:** Der interne Stallzaun-Preview-Root sowie gesperrte Start-, End-, Gate- und Unterbruchpunkte bleiben einzeln geschützt. Zulässig ist nur der geerbte Gesamttransform des Stallobjekts; direkte Root-Manipulationen werden auf den gespeicherten lokalen Transform zurückgesetzt.
- **Changed:** Normale Gates besitzen einen auswählbaren starren `gate_###`-Transform mit Geometrie und beiden Kontrollpunkten. Das komplette Gate kann verschoben oder um die Y-Achse gedreht werden, während Skalierung, Neigung und Breitenänderungen weiterhin abgelehnt werden.
- **Fixed:** Vorschau-Indexierung, gezieltes Löschen und `Clear Preview Nodes` berücksichtigen nun auch temporäre Hilfsvorschauen ausserhalb des globalen Toolkit-Roots.

## 2026-08-04

- **Changed:** Normale `newFence`-Vorschauen können als Ganzes verschoben und um die Y-Achse gedreht werden. Einzelpunkt- und Ganzzaun-Speicherung verwenden denselben direkten Pfad: aktuelle Weltpositionen der erlaubten Steuerpunkt-Nodes werden ohne erneute Transformberechnung den angrenzenden XML-Segmentseiten zugeordnet.
- **Fixed:** Das Speichern baut die Vorschaugeometrie nicht mehr neu auf und verändert weder Position noch Rotation des `mptPreview_*`-Roots oder seiner Steuerpunkt-Nodes; eine reine Root-Transformation wird zudem nicht als Einzelbewegung aller `*_joint`-Punkte behandelt.
- **Fixed:** Die Gate-Sicherheitsprüfung akzeptiert bei einer Ganzzaun-Drehung unterschiedliche Endpunkt-Verschiebevektoren, sofern die tatsächliche Gate-Breite unverändert bleibt; einzeln bearbeitete Gates benötigen weiterhin denselben Versatz an beiden Endpunkten.
- **Fixed:** Verschobene oder rotierte gesperrte Start-, End-, Gate- und Unterbruchpunkte eines Stallzauns werden beim Aktualisieren der Vorschau und vor dem Speichern automatisch auf ihren gültigen Modelltransform zurückgesetzt.
- **Fixed:** `Update Fence Preview` baut die Geometrie nun auch ohne verschobenen Steuerpunkt neu auf; nach erfolgreichem Fencepoint-Speichern wird die sichtbare Geometrie ebenfalls aus dem gespeicherten Modell aktualisiert.
- **Fixed:** Ganzzaun-Drehungen werden aus der tatsächlichen Vorwärts- und Aufwärtsrichtung des Preview-Roots statt aus der mehrdeutigen GE-Eulerdarstellung gelesen. Äquivalente `-180 / Y / -180`-Darstellungen spiegeln deshalb weder die blaue Umrandung noch blockieren sie Gates; nach der Übernahme wird der Root als `0 / Y / 0` kanonisiert.
- **Fixed:** Jeder Fencepoint speichert seine lokale Sollposition direkt am Node. Dadurch werden unveränderte Punkte nach Reload, Speichern oder vor dem Löschen nicht mehr durch eine erneute Welt-/Lokalberechnung als verschoben erkannt.
- **Fixed:** Der Fence-Smoke-Test vergleicht den physisch ermittelten Y-Drehversatz mit derselben millimetergenauen Toleranz wie die Laufzeitlogik statt mit einer ungeeigneten `1e-6`-Grenze.
- **Fixed:** Unzulässige X-/Z-Rotationen normaler Zaunroots werden vor Update, Speichern, Clear, Delete und Reload automatisch auf `0 / Y / 0` zurückgesetzt; Position und gültige Y-Rotation bleiben erhalten und statt eines Aktionsfehlers wird höchstens eine Konsolenwarnung ausgegeben.
- **Fixed:** Position, Rotation und Skalierung eines versehentlich transformierten Stallzaun-Preview-Roots werden gemeinsam auf den zuletzt gültigen Vorschauzustand zurückgesetzt, bevor gesperrte Kontrollpunkte und ungespeicherte Änderungen ausgewertet werden.
- **Fixed:** `Reload XML Data` erkennt ungespeicherte Preview-Änderungen vor dem Löschen der Vorschauen und bietet Speichern oder eine separate Verwerfbestätigung an.
- **Changed:** Der dritte reale T42-Teillauf bestätigte fast alle normalen Zaunpfade; offen blieben der Stallzaun-Root-Reset, der stille Reload-Verlust und ein Smoke-Test mit `29 bestanden, 1 fehlgeschlagen, 0 übersprungen`. Der Test erwartete noch die inzwischen unerwünschte Ablehnung einer X-Neigung.
- **Fixed:** Physisch geneigte Start-, Joint-, Gate- und Endpunkt-Nodes werden vor Update, Speichern und Unsaved-Prüfungen auf ihre gespeicherte erwartete Rotation zurückgesetzt; die Punktposition bleibt dabei unverändert.
- **Changed:** `Save Selected Changes` speichert ausgewählte Fencepoint- und Ganzzaun-Änderungen direkt mit Backup, Status- und Konsolenausgabe, ohne eine zusätzliche Ja/Nein-Speicherbestätigung.
- **Fixed:** Das synthetische Fence-Sicherheitstest-Fixture löst beim Geometrie-Refresh keine zufällig gleichlautende Runtime-ID aus der echten Karte mehr auf. Dadurch entfällt die rote, trotz bestandenem Test erzeugte Meldung für die nicht existente `$data/placeables/wholeFence.xml`.
- **Changed:** Zwei aktuelle reale Smoke-Testläufe bestanden mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`; vor der Fixture-Korrektur enthielt das Log weiterhin die unnötige rote `wholeFence.xml`-Auflösungsmeldung.
- **Changed:** Der finale T42-Nachtest bestätigte alle normalen und Stallzaun-Transformpfade, den Joint-X-/Z-Reset und den direkten Fence-Save. Der abschliessende Smoke-Test bestand sauber mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`; die rote `wholeFence.xml`-Fixture-Meldung trat nicht mehr auf.

## 2026-08-03

- **Changed:** Stallzaun-Vorschauen verwenden denselben lokalen Root- und `fenceGeometry`-Aufbau wie normale Zäune; nur ihre bestehenden Bearbeitungs- und Ganzzaun-Verschiebungssperren bleiben unterschiedlich.
- **Changed:** Der GE-Nachtest bestätigte den einheitlichen Stallzaun-Preview-Aufbau, die weiterhin wirksamen Bearbeitungssperren und den Smoke-Test mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** `fencePoint_*_joint`- und `fencePoint_*_start`-Transforms übernehmen die korrekte lokale Pole-Ausrichtung und aktualisieren sie nach dem Verschieben erneut, ohne die sichtbare Pole-Rotation doppelt anzuwenden.
- **Fixed:** Normale `mptPreview_*`-Zaunroots übernehmen Position und Rotation des ersten Segments; `fenceGeometry` verwendet echte lokale Koordinaten und bleibt deshalb bei `0 0 0` statt die Root-Position mit negativen Werten zu kompensieren.
- **Changed:** Der GE-Nachtest bestätigte die Rotation der `fencePoint_*_joint`-Transforms ohne neue Fehler.
- **Changed:** Die manuelle GE-Prüfung bestätigte zusätzlich Startpunkt- und Preview-Root-Rotation sowie die lokale `fenceGeometry`-Position `0 0 0`; das synthetische Fencepoint-Test-Fixture bildet die dafür erforderliche Parent-Hierarchie nun korrekt ab.
- **Changed:** Zwei Wiederholungsläufe des vollständigen GE-Smoke-Tests bestanden nach der Fixture-Korrektur mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

## 2026-08-02

- **Changed:** T39 bestätigte das Entfernen extern gelöschter optionaler Attribute beim XML-Reload, den Erhalt ungespeicherter Preview-Transforms beim gezielten Löschen sowie die anschliessende Nachbarauswahl im Toolkit-Tree; der Smoke-Test bestand mit `30 bestanden, 0 fehlgeschlagen, 0 übersprungen` ohne neue Lua-Laufzeitfehler.
- **Added:** Eigener Toolbar-Abschnitt für `canBeDeletedOverwrite` mit Wert-Checkbox sowie Aktionen zum Hinzufügen/Aktualisieren und zum Entfernen an Scenegraph-Node und XML-Eintrag.
- **Changed:** `canBeDeletedOverwrite` ist für sämtliche Placeables ein optionaler Drei-Zustandswert; explizites `false` bleibt erhalten, ein fehlendes XML-Attribut wird nicht automatisch als Benutzerattribut angelegt und vorhandene Scenegraph-Wertänderungen werden weiterhin synchronisiert.
- **Fixed:** Beim Start und bei `Reload XML Data` übernimmt ein eindeutig zugeordnetes Preplaced-Placeable den vollständigen optionalen `canBeDeletedOverwrite`-Zustand aus der XML; extern entfernte Attribute bleiben nicht mehr im Scenegraph zurück.
- **Fixed:** `Delete Selected Object` entfernt nur noch die betroffene Vorschau und zugehörige Hilfsvorschauen. Andere temporäre Nodes behalten ungespeicherte Transforms; ihre durch die XML-Löschung verschobenen Runtime-Schlüssel werden über `uniqueId` neu zugeordnet.
- **Changed:** Nach erfolgreichem Löschen wählt der Toolkit-Tree bevorzugt den nächsten sichtbaren Nachbareintrag aus; beim letzten Eintrag wird der vorherige gewählt.
- **Fixed:** Eindeutig zugeordnete Preplaced-Nodes übernehmen fehlende offizielle Attribute zuerst aus ihrem XML-Eintrag, bevor nur noch nicht zugeordnete `Placeable.onCreate`-Roots Standardwerte erhalten; dadurch wird insbesondere `boughtWithFarmlandOverwrite="true"` korrekt geladen.
- **Fixed:** Die Nachverifikation vollständiger Metadatenspeicherungen behandelt ein explizites `canBeDeletedOverwrite="false"` nicht mehr als fehlenden Wert, sodass das Speichern vor `Clear Preview Nodes` nicht mehr fälschlich abbricht und zurückrollt.
- **Changed:** Der GE-Nachtest bestätigte die vollständige Preplaced-Attributergänzung, beide Metadaten-Speicherpfade, die vollständige `customImage`-Elementlöschung und die korrigierte Zaunauswahl.
- **Fixed:** `customImageFilename` wird auch bei echten Preplaced-Placeables über den zentralen Metadatenpfad in `Save Selected Changes` und `Save All Changes` gespeichert; ein leerer Wert entfernt den vollständigen `<customImage/>`-Knoten und die Nachverifikation prüft dessen Abwesenheit, während Preplaced-Transforms unangetastet bleiben.
- **Fixed:** Beim Aufheben der GE-Auswahl wird der interne Placeable- und Fencepoint-Auswahlzustand geleert, sodass ein zuvor ausgewählter Zaun nicht blau markiert bleibt.
- **Changed:** Beim Laden ergänzt das Toolkit an Preplaced-Roots immer den vollständigen offiziellen GIANTS-Attributsatz, auch ohne passenden Eintrag in `placeables.xml`; fehlende Bezüge erhalten editierbare Standardwerte und vorhandene Werte bleiben unverändert.
- **Changed:** Der GE-Nachtest bestätigte den `vehicles.xml`-Abgleich und die konservative Dependency-Bereinigung; der vollständige Smoke-Test bestand mit `29 bestanden, 0 fehlgeschlagen, 0 übersprungen`.
- **Fixed:** Der Dependency-Abgleich berücksichtigt zusätzlich die benachbarte `vehicles.xml`, bewahrt sonstige unbekannte bestehende Abhängigkeiten und entfernt nur noch explizit identifizierte, nicht mehr benötigte reine Placeable-Dependencies sowie Duplikate und die eigene Map-Mod-Dependency.

## 2026-08-01

- **Added:** PowerShell-Packskript mit strikter Release-Dateiliste und Nachverifikation für das veröffentlichungsfähige Prefab-ZIP ergänzt.
- **Added:** Veröffentlichungsfähige `prefabDesc.xml` mit deutscher und englischer Benutzerbeschreibung sowie eigenem Prefab-Icon ergänzt.
- **Added:** Eigenes, für 16 × 16 Pixel optimiertes Toolbar-Icon erzeugt und direkt in den Metadaten des Hauptskripts hinterlegt.
- **Docs:** Fehlende Kurzbeschreibung in den Metadaten des Hauptskripts ergänzt.
- **Added:** Automatisierten statischen Referenzcheck für öffentliche Toolkit-Funktionen mit expliziter Allowlist für dynamische UI-Callbacks und GE-Hooks ergänzt.
- **Docs:** Feature-Transfer-Analyse und Implementationsplan eindeutig als historische Grundlagen gekennzeichnet; Statusbericht und Testcheckliste bleiben die einzigen Quellen für den aktuellen Funktions- und Teststatus.

## 2026-07-31

- **Changed:** Der GE-Nachtest bestätigte die drei kleinen Lade- und UX-Anpassungen vollständig; zwei Smoke-Testläufe bestanden mit `28 bestanden, 0 fehlgeschlagen, 0 übersprungen` und ohne neue Lua-Laufzeitfehler.
- **Changed:** Reine Erfolgs- und Ergebnisfenster durch Statuszeile und Konsolenausgabe ersetzt; Sicherheitsbestätigungen, die Preplaced-Parent-Bestätigung und echte Fehlerdialoge bleiben erhalten.
- **Changed:** Beim Hinzufügen eines Preplaced-Placeables wird bei Auswahl eines bestehenden Preplaced-Nodes oder eines seiner Kinder automatisch dessen Parent selektiert und im Bestätigungsdialog ausgewiesen.
- **Fixed:** Geladene Placeables und bestehende Preplaced-Objekte blenden die Hilfs-Nodes `aiSpline`, `pipeEffect` und `pipeEffectSmoke` rekursiv aus.
- **Changed:** `Save All Changes` schreibt Placeable-Transforms, Metadaten und Fencepoints in einer einzigen XML-Transaktion mit genau einem Backup, einem Schreib-Handle, einem Save und vollständiger Nachverifikation.
- **Added:** Das neue Modul `MPTXmlTransaction.lua` zentralisiert Snapshots, Backups, Konfliktprüfungen, XML-Schreibvorgänge, Restore und Nachverifikation für Creator, Savegame-Import, Delete sowie die übrigen Placeables-Schreibpfade.
- **Fixed:** Fehlgeschlagene Schreib- oder Nachverifikationsschritte stellen die ursprüngliche `placeables.xml` automatisch aus dem Transaktionsbackup wieder her; Fencepoints gelten erst nach erfolgreicher Abschlussprüfung als gespeichert.
- **Changed:** Gemeinsame Leerwertprüfung und Toolkit-Zustandsinitialisierung zusammengeführt; der Smoke-Test prüft zusätzlich atomare Mehrfachänderungen, einen einzelnen Save und den automatischen Rollback.
- **Changed:** Der GE-Nachtest bestätigte eine atomare Real-Map-Transaktion mit zwei Placeable-Transforms, einem Fencepoint und genau einem Backup. Der vollständige Smoke-Test bestand mit `27 bestanden, 0 fehlgeschlagen, 0 übersprungen`; ein unveränderter Folgesave schrieb nichts erneut.

## 2026-07-30

- **Docs:** Den vollständig bestandenen Real-Map-Regressionstest mit `deletedNodes`, Backups, Fehlerisolation, Clear, Map-Save, GE-Neustart, Abschlussvalidierung und sauberem XML-Diff dokumentiert.
- **Removed:** Vier nachweislich unreferenzierte Altmethoden aus Transform-Sync, Preview-Suche und optionalen XML-Helfern entfernt.
- **Docs:** README an aktuelle Installation, Settings-Datei, Speicherschaltflächen und Validierungsbezeichnung angepasst; veraltete offene Nachtest-Hinweise korrigiert und Optimierungsvorschläge dokumentiert.
- **Changed:** Die Codebereinigung mit erfolgreichem `Save All Changes` und dem GE-Smoke-Testresultat `26 bestanden, 0 fehlgeschlagen, 0 übersprungen` abgenommen.
- **Fixed:** Das GE-Smoke-Testskript entfernt seine Dateien, Unterordner und direkt im GE-AppData-Verzeichnis angelegten `mpt*`-Testordner nach dem Lauf vollständig.
- **Changed:** Den spezifischeren Modulordner `MPTModules` anstelle von `Modules` eingeführt und alle Loader- sowie Dokumentationspfade angepasst.

## 2026-07-29

- **Fixed:** Debug-OBBs ignorieren `dynamicallyLoadedPart`-Dekorationen und umfassen nur die eigentliche Placeable-Geometrie; Namenslabels verwenden kontrastreiche weisse Schrift und einen gleichmässig schwarzen Overlay-Hintergrund mit 80 Prozent Deckkraft sowie zusätzlichem unteren Innenabstand. Eine mip-kompilierte DDS verhindert die PNG-Raw-/Mip-Warnungen im GE-Log.
- **Fixed:** `Jump to` besitzt eine klar sichtbare hellblaue Hintergrundfläche; die UI-Auswahllogik behandelt einen im synthetischen Smoke-Test nicht vorhandenen Preview-Index sicher.
- **Fixed:** Debug Draw verwendet bei Zäunen die bestehende terrainadaptive cyan-blaue Segmentumrandung, unterdrückt ungeeignete Positionslinien für Zäune und RiceFields, zeichnet echte Preplaced-Stallgebäude mit OBB und beschriftet Boxen mit dem sichtbaren Placeable-Namen.
- **Fixed:** Debug Draw übernimmt alle drei XML-Positionswerte explizit und übergibt den nativen GE-Zeichenfunktionen keine unvollständigen Koordinaten mehr.
- **Added:** Optionales Debug-Rendering zeigt OBB, Placeable-Namen, Auswahlhervorhebung und die Abweichung zwischen XML- und aktueller Position für geladene Toolkit-Gebäude.
- **Added:** Die persistierte Checkbox `Jump to` rahmt bei einer Toolkit-Auswahl optional das gewählte Objekt mit der GE-Kamera ein, ohne die Auswahlsteuerung zu verändern.
- **Fixed:** Erfolgreiches Hinzufügen, Importieren und Löschen erzeugt neben der Statuszeile nur noch eine detaillierte Konsolenausgabe.
- **Fixed:** Schreibende Smoke-Tests verwenden eigene temporäre Backup-Ordner und lösen keine Aufbewahrungsbereinigung im konfigurierten Benutzerordner mehr aus.
- **Changed:** `Update Dependencies` ergänzt fehlende und entfernt ungenutzte, doppelte sowie die eigene Map-Mod-Dependency.
- **Changed:** Nach dem Löschen eines Mod-Placeables werden die Dependencies abgeglichen und nicht mehr benötigte Mod-Einträge entfernt.

## 2026-07-28

- **Added:** `Delete Selected Object` entfernt das ausgewählte Placeable nach Bestätigung, Backup, Konfliktprüfung und vollständiger Nachverifikation aus der Map-XML. Bei Preplaced-Placeables wird zusätzlich der reale Scenegraph-Node gelöscht.
- **Fixed:** Die Backup-Aufbewahrung dedupliziert Dateipfade, sortiert Zeitstempel und numerische Suffixe und löscht exakt nur die über zehn hinausgehenden ältesten Backups; das neue Backup bleibt immer geschützt.
- **Changed:** Nach einem erfolgreichen Savegame-Import werden fehlende Mod-Abhängigkeiten in der `modDesc.xml` aktualisiert. Der Bestätigungsdialog unterscheidet aktuelle Map-, Map-only-, Savegame- und Import-Einträge.
- **Fixed:** `age`, `price` und `farmId` werden beim Savegame-Import auch aus verschachtelten Sub-Tags wie `productionPoint.storage` entfernt.

## 2026-07-27

- **Added:** Die Toolbar-Aktion `Import Savegame` ergänzt nach Bestätigung und Backup alle anhand ihrer `uniqueId` fehlenden Placeables aus einer Savegame-`placeables.xml`. XML-Teilbäume werden rekursiv kopiert und bestehende sowie importierte Einträge danach verifiziert.
- **Changed:** Der Savegame-Dateidialog führt einen eigenen zuletzt verwendeten Pfad; `Browse XML` bleibt separat erhalten. Fehlende oder doppelte `uniqueId`s blockieren den Import vor jedem Schreibzugriff. `age`, `price` und `farmId` werden nicht übernommen; importierte Einträge erhalten `boughtWithFarmlandOverwrite="true"`.
- **Fixed:** Referenzierte und importierte Preplaced-Placeables können nicht mehr unter temporären Toolkit-Nodes, bestehenden Preplaced-Nodes oder deren untergeordneten Nodes erstellt werden.

## 2026-07-26

- **Fixed:** Die Ausrichtung statischer `dynamicallyLoadedParts` wird relativ zum Ziel-`linkNode` übernommen. XML-Rotationen werden wie GIANTS-`VECTOR_ROT` von Grad nach Radiant umgerechnet, sodass beispielsweise `rotation="0 90 0"` nicht mehr als `5156.62` Grad im Scenegraph erscheint.
- **Changed:** Neu aufgebaute temporäre Preview-Attribute werden für eine lesbare alphabetische GE-Anzeige in `mpt01_*` für editierbare XML-Metadaten, `mpt02_*` für Identität und Zuordnung sowie `mpt99_*` für Herkunft gruppiert.
- **Changed:** Echte Preplaced-Nodes behalten alle von GIANTS verwendeten Benutzerattributnamen ohne Toolkit-Präfix.
- **Changed:** XML-relevante Benutzerattribute temporärer Mod-Placeables werden zentral und typisiert angelegt sowie bei `Save Selected Changes`, `Save All Changes`, Clear und Close mit dem passenden `placeables.xml`-Eintrag abgeglichen; Identitäts- und Herkunftsattribute bleiben davon ausgeschlossen.
- **Fixed:** Neue Mod-Placeables schreiben `boughtWithFarmlandOverwrite="true"` sofort in ihren XML-Eintrag. Boolean-Werte `false`, leere optionale Strings und `farmId=-1` werden beim Speichern aus der XML entfernt, während die editierbaren Benutzerattribute im Scenegraph erhalten bleiben.
- **Fixed:** Temporäre Mod-Placeables erhalten das editierbare Scenegraph-Benutzerattribut `boughtWithFarmlandOverwrite` auch ohne vorhandenen XML-Wert mit dem Standardwert `true`; ein ausdrücklich gespeichertes `false` bleibt erhalten.
- **Fixed:** Transformänderungen um genau einen gespeicherten Tausendstel-Schritt, beispielsweise `71.803` auf `71.802`, werden anhand des dreistelligen Speicherformats erkannt; Rotationen verwenden entsprechend eine halbe Tausendstelgrad-Schwelle.
- **Changed:** Bei jedem Placeable-Transform-Sync werden die gültigen Positionen und Rotationen aller XML-Einträge in derselben gesicherten Speicheroperation auf ein einheitliches Format mit drei Dezimalstellen normalisiert; die fachliche Änderungszählung umfasst weiterhin nur tatsächlich geänderte Transforms und ein identischer Folgesync bleibt unverändert.
- **Changed:** Echte UI-Aktionsfehler verwenden eine zentrale Ausgabe, die Statuszeile und `printError` gemeinsam und ohne zusätzliche normale Konsolenzeile aktualisiert; Creator-, Unique-ID-, Reload-, Auswahl-, Preview-, Sync-, Clear- und Fence-Fehlerpfade wurden darauf vereinheitlicht.
- **Added:** `RiceField`-Einträge werden aus ihren Weltkoordinaten gelesen und als schreibgeschützte Vorschau mit sichtbarer Pumpen-I3D am Mittelpunkt und in Ausrichtung der ersten Feldkante positioniert; die ausgewählte Feldkontur wird auf `worldHeight` dargestellt.
- **Changed:** `RiceField`-Vorschauen sind von Transformvalidierung und generischer Scenegraph-zu-XML-Synchronisation ausgeschlossen, da ihre Feldpunkte nicht relativ zum Placeable-Transform gespeichert sind.
- **Removed:** Den redundanten `fenceSelection`-Hilfsnode entfernt; der Toolkit-Tree wählt den am ersten Segmentstart liegenden Fence-Wrapper direkt aus.
- **Changed:** Fence-Preview-Wrapper liegen am `start`-Punkt des ersten Segments; Geometrie und Fencepoints verwenden intern relative Koordinaten, während die absoluten XML-Koordinaten unverändert bleiben.
- **Added:** Normale `newFence`-Zäune können über ihren Preview-Wrapper vollständig verschoben werden; alle Segmentpunkte werden über den bestehenden konfliktgeprüften Backup-Workflow in `placeables.xml` gespeichert. Stallzäune sowie Rotation und Skalierung des Wrappers bleiben ausgeschlossen.
- **Added:** Zusammenhängende `newFence`- und Stallzaun-Segmente werden auf übereinstimmende innere `end`-/`start`-Koordinaten geprüft und bei Abweichungen als konkrete Validierungsfehler markiert.
- **Added:** Der Wert aus `<customImage filename="..." />` wird als GIANTS-kompatibles String-Benutzerattribut `customImageFilename` an temporäre Vorschauen, Zaunvorschauen und bestehende Preplaced-Placeables übernommen.
- **Added:** Statische I3D-Dateien aus `dynamicallyLoadedParts` werden als nicht speicherbare Visualisierungsgruppen am jeweiligen Placeable geladen; Effekt-I3Ds werden gefiltert und fehlerhafte Parts blockieren die übrigen Einträge nicht.
- **Fixed:** Das Abbrechen des Dateidialogs für `Add Placeable (Reference)` und `Add Placeable (Import)` öffnet keine leere Fehlermeldung mehr.
- **Fixed:** Die drei `Add Placeable`-Dateidialoge speichern und verwenden ihr zuletzt gewähltes Verzeichnis statt des vollständigen XML-Dateinamens; bereits gespeicherte XML-Pfade werden beim Laden bereinigt.

## 2026-07-25

- **Added:** `Save All Changes` speichert verschobene Fencepoints aus mehreren normalen Zäunen und Stallzäunen gemeinsam, unabhängig von der aktuellen Auswahl.
- **Changed:** Verschobene Fencepoints werden beim Speichern automatisch in die Vorschau übernommen; `Update Fence Preview` bleibt als optionaler visueller Zwischenschritt erhalten.
- **Fixed:** `Clear All Previews` erkennt ungespeicherte Transforms und Fencepoints, bietet alle Änderungen direkt zum Speichern an und verlangt vor dem Verwerfen eine zweite Bestätigung.
- **Fixed:** Beim Schliessen bietet das Toolkit erkannte Transform- und Fencepoint-Änderungen zum direkten Speichern an; der anschliessende Cache-Refresh greift nicht auf das geschlossene Fenster zu und eine Warnung erscheint nur beim Ablehnen der Speicherabfrage.
- **Fixed:** `Reload XML Data` läuft nach externen XML-Änderungen mit pausierter Auswahl, verwirft keine alten Node-Referenzen im Toolkit und stellt eine weiterhin gültige Auswahl erst nach dem vollständigen Preview-Aufbau wieder her.
- **Changed:** Speichern vor `Clear All Previews` schreibt nur tatsächlich erkannte Transformänderungen statt pauschal alle geladenen Vorschauen.
- **Changed:** Nach bewusstem Löschen des temporären Preview-Roots erzeugen dessen nicht geladene Einträge keine einzelnen `MISSING_PREVIEW`-Warnungen; echte Preplaced-Nodes werden neu indexiert.
- **Changed:** `TRANSFORM_CHANGED` nennt Auslöser, XML-/Scenegraph-Werte sowie Positions- und Winkeldifferenz; Quaternion-Rundungsrauschen unter `0.1°` wird ignoriert.
- **Fixed:** Bereits vorhandene Fence-Previews registrieren beim erneuten Öffnen des Toolkits ihren cyan-blauen Draw-Listener wieder.
- **Fixed:** Transformvalidierung vergleicht Rotationen als Quaternionen, damit äquivalente Euler-Darstellungen wie `270°` und `-90°` keine falsche `TRANSFORM_CHANGED`-Warnung erzeugen.
- **Fixed:** Scenegraph → Toolkit behält für Fencepoints die originale UITree-Pointer-ID, statt einen ungültigen String an `setSelectedItem()` zu übergeben.
- **Fixed:** Scenegraph-Auswahl wird über einen änderungsbasierten Selection-Monitor synchronisiert, da der native `ON_SELECTION_CHANGED`-Hook bei manueller GE-Auswahl nicht ausgelöst wird.
- **Added:** Auswahl von Placeables, untergeordneter Geometrie, Fencepoints und Preplaced-Parent-Gruppen wird vom Scenegraph zurück in den Toolkit-Tree synchronisiert.
- **Changed:** Echte Preplaced-Placeables werden im Toolkit-Tree nach ihrer direkten Scenegraph-Transformgroup gruppiert; die Parent-Zeile ist ebenfalls mit dem Scenegraph gekoppelt.
- **Changed:** Temporäre `mptPreview_*`-Nodes verwenden den kompakten Placeable-Namen aus dem Toolkit statt I3D- oder Runtime-Namen.
- **Fixed:** Der Toolkit-Tree stellt nach jedem Refresh den zuletzt ausgewählten Placeable- oder Fencepoint-Node über Runtime-Schlüssel und Punktindex wieder her.
- **Fixed:** `Save Selected Changes` lässt Position und Rotation echter Preplaced-Placeables unverändert, synchronisiert aber weiterhin `boughtWithFarmlandOverwrite` aus dem Scenegraph in den bestehenden XML-Eintrag.
- **Changed:** Erfolgsfenster von `Save Selected Changes` entfernt; Status und Konsole nennen stattdessen die tatsächlich gespeicherten Metadaten beziehungsweise Transformwerte.
- **Added:** Konfigurierbaren `Backup folder` als dritte Pfadangabe im Toolkit-Fenster ergänzt; ohne eigene Auswahl wird das Verzeichnis der aktiven Map-`placeables.xml` verwendet.
- **Changed:** Alle schreibenden Placeables-Workflows verwenden das zentrale Backup-Handling; pro gewähltem Backup-Ordner bleiben höchstens zehn `placeables_bak_*.xml` erhalten.
- **Fixed:** `Browse XML` leitet aus dem sichtbaren Feld `Map placeables XML` ein gültiges Startverzeichnis ab und speichert `lastPlaceableConfig` als Verzeichnis.
- **Fixed:** Fehler beim Hinzufügen werden genau einmal mit `printError` in die GE-Konsole geschrieben und danach ohne zweite schwarze Konsolenzeile im Status und Dialog angezeigt.
- **Changed:** Der Toolkit-Tree behält die Reihenfolge der Einträge aus `placeables.xml` bei.
- **Changed:** Die Dateidialoge verwenden getrennte Startpfade: Mod zuletzt/Extract-Ordner/Map, Preplaced zuletzt/Map/Game-`data` und Browse XML zuletzt/Verzeichnis der angezeigten `placeables.xml`/Map.
- **Changed:** Erfolgreiches Hinzufügen wird ohne zusätzliches Erfolgs-Popup in Statuszeile und Konsole gemeldet; die doppelte Bestätigung nach der Mod-XML-Auswahl entfällt, während Parent- und Fehlerdialoge erhalten bleiben.
- **Fixed:** Bei neuen Preplaced-Placeables wird `boughtWithFarmlandOverwrite="true"` zusätzlich zum Scenegraph-Attribut in den neuen `placeables.xml`-Eintrag geschrieben.
- **Fixed:** Referenzierte und importierte Preplaced-Placeables werden wie Mod-Placeables sofort mit vorherigem Backup in `placeables.xml` gespeichert.
- **Fixed:** Neu hinzugefügte Placeables werden nach dem Cache- und Tree-Refresh automatisch im Toolkit-Tree und Scenegraph ausgewählt.
- **Changed:** `boughtWithFarmlandOverwrite` wird bei neuen Preplaced-Placeables standardmässig auf `true` gesetzt.
- **Added:** Drei getrennte Aktionen für neue Mod-Placeables sowie referenzierte und importierte Preplaced-Placeables ergänzt.
- **Added:** Sicherheitsabfrage für den ausgewählten Scenegraph-Parent vor der Erstellung eines Preplaced-Placeables ergänzt.
- **Changed:** Der Mod-Placeable-Dialog startet mit der zuletzt ausgewählten XML oder dem Verzeichnis der entpackten Mods und ergänzt den neuen XML-Eintrag mit vorherigem Backup.
- **Removed:** Redundanten Toolbar-Button `Select Map XML` entfernt; die XML-Auswahl bleibt über `Browse XML` verfügbar.
- **Added:** Changelog für das ModPlaceableToolkit eingeführt.
- **Changed:** Toolbar als linke Seitenleiste mit vertikalen Aktionsgruppen und unten angeordneten Hilfsaktionen umgesetzt.
- **Fixed:** Fenstergeometrie für das neue Seitenleisten-Layout kalibriert, sodass gespeicherte Breite und Höhe beim erneuten Öffnen erhalten bleiben.
