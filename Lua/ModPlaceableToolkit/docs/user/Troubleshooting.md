# Fehlerbehebung für das ModPlaceableToolkit

[English](en/Troubleshooting.md)

Dieses Kapitel hilft bei typischen Problemen mit dem **ModPlaceableToolkit**. Die Abschnitte beginnen jeweils beim sichtbaren Symptom und führen zu den wahrscheinlichsten Ursachen und nächsten Schritten.

Für die normalen Arbeitsschritte siehe die [Workflow-Übersicht](Workflows.md). Die Bedeutung der Bedienelemente ist unter [Benutzeroberfläche](UserInterface.md) beschrieben.

## Empfohlene Diagnose-Reihenfolge

Gehe bei einem unbekannten Problem in dieser Reihenfolge vor:

1. Notiere die zuletzt ausgeführte Aktion und den vollständigen Text in der Statuszeile.
2. Prüfe die GE-Konsole auf Meldungen mit dem Präfix `[MPT]`.
3. Kontrolliere die drei Pfade **Map placeables XML**, **Mods Folder** und **Backup folder**.
4. Führe **Validate Data** aus. Der Scan ist zunächst schreibgeschützt; angebotene Reparaturen benötigen eine separate Bestätigung.
5. Verwende **Reload XML Data** nur, wenn ungespeicherte Änderungen zuvor gespeichert oder bewusst verworfen wurden.
6. Prüfe die betroffenen XML-Dateien und die Map-I3D mit Git.

Wiederhole eine fehlgeschlagene schreibende Aktion nicht mehrfach, ohne die Ursache zu prüfen. Sich wiederholende Versuche können zusätzliche Backups erzeugen und die spätere Analyse erschweren.

![Fehlende I3D-Datei beim Hinzufügen eines Mods. Der Dialog nennt die geprüften Pfade.](images/11MissingI3D.jpg)

*Fehlende I3D-Datei beim Hinzufügen eines Mods. Der Dialog nennt die geprüften Pfade.*

## Status im Placeable-Baum

| Status | Bedeutung | Nächster Schritt |
|---|---|---|
| **READY** | Eintrag und Vorschau beziehungsweise echtes Preplaced-Objekt sind verfügbar. | Bei gesperrten Objektdetails die Auswahl und die eindeutige Zuordnung prüfen. |
| **AMBIGUOUS** | Mehrere Knoten tragen dieselbe ID. Die Metadaten sind gesperrt. | **Daten prüfen** ausführen und die gemeldeten Knoten vergleichen. |
| **NOT LOADED** | Der XML-Eintrag ist vorhanden, die Vorschau fehlt. | Pfade und Quelldateien prüfen, danach **Retry Selected Preview**. |
| **MISSING ID** | Der Eintrag besitzt keine `uniqueId`. | **Add Missing Unique IDs** verwenden und danach neu validieren. |
| **ERROR** | Beispielsweise doppelte ID, fehlender Mod, fehlende XML-Datei oder ungültige Zaunsegmente. | **Validate Data** und die zugehörigen `[MPT]`-Meldungen prüfen. |

Ein gelber oder roter Eintrag wird nicht automatisch aus der Liste entfernt. Dadurch bleibt die fehlerhafte XML-Zeile auffindbar.

## Toolkit startet nicht oder lädt nicht vollständig

### Das Toolkit-Fenster erscheint nicht

Prüfe:

- Wurde der vollständige Ordner `ModPlaceableToolkit` einschliesslich `MPTModules` installiert?
- Wurde `ModPlaceableToolkit.lua` über das Script-Menü gestartet?
- Meldet die GE-Konsole einen Lua-Fehler oder ein nicht gefundenes Modul?
- Passt die Toolkit-Version zur verwendeten Version des GIANTS Editors?

Einzelne Module dürfen nicht aus `MPTModules` verschoben oder getrennt installiert werden.

### Das Fortschrittsfenster bleibt lange sichtbar

Beim Start lädt das Toolkit Placeable-Vorschauen, dynamische Teile und Stallzäune schrittweise im GE-Hauptthread. Bei vielen oder grossen Placeables kann dies deutlich dauern.

Solange sich Fortschritt oder Konsolenausgaben verändern, ist dies kein Fehler. Bleibt derselbe Eintrag dauerhaft stehen:

1. Notiere die zuletzt angezeigte Ladephase.
2. Prüfe die letzten `[MPT]`-Meldungen.
3. Kontrolliere die Quelldatei des zuletzt genannten Placeables.
4. Beende den Editor erst, wenn keine Reaktion mehr erkennbar ist.

### Falsche Map-Einstellungen oder unerwartete Fensterposition

Toolkit-Einstellungen werden mapbezogen gespeichert. Kontrolliere deshalb zuerst den fett angezeigten Mapnamen.

Ist das Fenster erreichbar, setzt **Reset Window Size** seine Position und Grösse auf die Standardwerte zurück. Ein Reiterwechsel oder eine Scenegraph-Auswahl ändert den aktiven Reiter nicht automatisch; dies ist beabsichtigt.

## `placeables.xml` wird nicht gefunden oder ist falsch

Normalerweise ermittelt das Toolkit die Map-`placeables.xml` über die `modDesc.xml`.

Wenn **Map placeables XML** leer oder falsch ist:

1. Prüfe den entsprechenden Map-Eintrag in der `modDesc.xml`.
2. Prüfe, ob die referenzierte Datei tatsächlich existiert.
3. Wähle über **XML wählen** die `placeables.xml` der Karte. Das Toolkit lädt sie beim Wechsel neu.
4. Für eine [externe Arbeitskopie](GettingStarted.md#externe-arbeitskopie-öffnen) ohne eigene `modDesc.xml` bestätige den Pfad im Dialog. Gehört die Datei zu einer anderen Karte, öffne zuerst die zugehörige Karte.

> Verwende nicht die `placeables.xml` eines Savegames als aktive Map-Datei. Dafür gibt es **Import Savegame**.

Wird eine andere XML nur in das Textfeld geschrieben, lädt das Toolkit sie nicht automatisch neu.

## Mod oder Placeable-Datei wird nicht gefunden

### `MISSING_MOD` oder „Mod folder or ZIP is missing“

Der **Mods Folder** muss auf den gemeinsamen Root-Ordner zeigen, nicht direkt auf einen einzelnen Mod.

Richtig:

```text
D:/FS25/Mods/
├─ FS25_ModA/
└─ FS25_ModB.zip
```

Falsch:

```text
D:/FS25/Mods/FS25_ModA/
```

Der Ordnername oder der ZIP-Name ohne `.zip` muss zum in der XML verwendeten Modnamen passen.

### XML oder I3D fehlt trotz vorhandenem Mod

Das Toolkit löst absolute Pfade, `$moddir$`, `$mapdir$`, `$data`/`$dataS` sowie relative Referenzen auf. `parentFile`-Ketten werden rekursiv verfolgt.

Prüfe in der GE-Konsole die protokollierten Pfadkandidaten. Häufige Ursachen sind:

- unvollständig entpackter Mod,
- abweichender Mod-Ordnername,
- falsche Gross-/Kleinschreibung oder Verzeichnisstruktur,
- ungültiger `filename`- oder `parentFile`-Wert,
- Map-Datei, die fälschlich als Basegame- oder Mod-Pfad eingetragen wurde.

Korrigiere zuerst die Quelle oder den XML-Pfad. Wähle danach den Eintrag und verwende **Retry Selected Preview**. Ein vollständiges **Reload XML Data** ist erst nötig, wenn sich die Map-XML selbst geändert hat.

### `NOT LOADED` bleibt nach Retry bestehen

**Retry Selected Preview** kann nur erfolgreich sein, wenn die referenzierte XML und die daraus ermittelte I3D geladen werden können.

1. Prüfe die konkrete Fehlermeldung in Statuszeile und Konsole.
2. Prüfe alle genannten Pfadkandidaten.
3. Öffne die Placeable-XML und kontrolliere die I3D-Referenz.
4. Prüfe bei `parentFile`, ob eine Schleife oder eine fehlende Parent-Datei vorliegt.
5. Wiederhole Retry erst nach der Korrektur.

## Änderungen werden nicht gespeichert

### **Save Selected Changes** meldet keine XML-Änderung

Dies kann korrekt sein:

- Position und Rotation stimmen bereits mit der XML überein.
- Es ist ein echtes Preplaced-Placeable ausgewählt. Dessen Transform gehört zur Map-I3D.
- Es wurde nur eine nicht unterstützte Scenegraph-Eigenschaft verändert.
- Eine optionale Metadatenangabe entspricht bereits dem gespeicherten Wert.

Speichere bei einem echten Preplaced-Objekt die Map im GIANTS Editor. Das Toolkit schreibt dessen Position und Rotation absichtlich nicht in die `placeables.xml`.

### **Update Fence Preview** ändert die XML nicht

Das ist beabsichtigt. Die Aktion übernimmt verschobene Punkte in das interne Vorschaumodell und baut die Geometrie neu auf. Verwende anschliessend **Save Selected Changes** oder **Save All Changes**, um die Fencepoints in die XML zu schreiben.

### Nach erneutem Öffnen ist ein Preplaced-Transform oder eine Löschung zurückgesetzt

Der Scenegraph wurde nicht in der Map-I3D gespeichert. Dies betrifft insbesondere:

- verschobene echte Preplaced-Objekte,
- neu hinzugefügte oder konvertierte Preplaced-Objekte,
- gelöschte Preplaced-Objekte.

Speichere nach solchen Änderungen immer die Map im GIANTS Editor.

## `placeables.xml` oder Backup kann nicht geschrieben werden

### Datei ist gesperrt oder nicht beschreibbar

1. Brich weitere Schreibversuche ab.
2. Prüfe, ob die XML in einem anderen Programm exklusiv geöffnet ist.
3. Prüfe Dateiattribute und Schreibrechte von Map- und Backup-Ordner.
4. Kontrolliere, ob die Datei von Synchronisierungs-, Virenschutz- oder Backupsoftware blockiert wird.
5. Erstelle vor manuellen Eingriffen eine zusätzliche Kopie des aktuellen Stands.

### „Backup failed“ oder „Could not copy source XML“

Schreibende Aktionen werden abgebrochen, wenn kein Backup erstellt werden kann.

Prüfe:

- Existiert der konfigurierte **Backup folder**?
- Ist der Ordner beschreibbar?
- Ist ausreichend Speicherplatz vorhanden?
- Ist ein ungültiges oder nicht mehr verfügbares Laufwerk eingetragen?

Ist kein eigener Backup-Ordner erforderlich, stelle einen gültigen Ordner ein. Ohne explizite Einstellung verwendet das Toolkit das Verzeichnis der aktiven `placeables.xml`.

### „Map placeables XML changed while the backup was created“

Die Datei wurde zwischen Prüfung und Schreibvorgang extern verändert. Das Toolkit bricht ab, um fremde Änderungen nicht zu überschreiben.

1. Schliesse oder pausiere das Programm, das die XML parallel verändert.
2. Prüfe den aktuellen Git-Diff.
3. Führe **Reload XML Data** aus.
4. Wiederhole die beabsichtigte Änderung auf Basis des neuen Stands.

### Wiederherstellung aus einem Toolkit-Backup

Toolkit-Backups heissen:

```text
placeables_bak_<Zeitstempel>.xml
```

Für eine manuelle Wiederherstellung:

1. Schliesse das Toolkit beziehungsweise den GIANTS Editor.
2. Sichere die aktuell beschädigte oder unklare XML separat.
3. Wähle das zeitlich passende Backup anhand von Zeitstempel und Git-Diff.
4. Kopiere es als aktive Map-`placeables.xml` zurück.
5. Öffne die Map erneut und führe **Validate Data** aus.

Pro Backup-Ordner bewahrt das Toolkit die zehn neuesten eigenen Backups auf.

## `uniqueId`-Fehler

### `MISSING ID` oder `MISSING_UNIQUE_ID`

1. Öffne den Reiter **Advanced**.
2. Wähle **Add Missing Unique IDs**.
3. Prüfe die gemeldete Anzahl und bestätige die Änderung.
4. Speichere die Map.
5. Führe **Validate Data** erneut aus.

Soll danach ein Savegame importiert werden, erstelle zuerst einen neuen Spielstand. Der alte Spielstand enthält die neu generierten IDs nicht.

### `DUPLICATE_UNIQUE_ID`

Mindestens zwei XML-Einträge verwenden denselben vollständigen Wert. **Add Missing Unique IDs** behebt keine Duplikate.

Vergleiche die betroffenen Einträge und korrigiere die falsche ID kontrolliert. Beachte dabei, dass eine `uniqueId` die Zuordnung zu Savegame und Preplaced-Scenegraph bestimmt. Eine unüberlegte Neugenerierung kann diese Verbindung trennen.

### `DUPLICATE_UNIQUE_ID_IDENTITY`

Mehrere generierte IDs besitzen denselben abschliessenden 32-stelligen Identitätshash, obwohl ihre sichtbaren Präfixe abweichen. Sie gelten für Konvertierung und Savegame-Import als mehrdeutig.

Prüfe, welcher Eintrag tatsächlich dieselbe ursprüngliche Identität repräsentiert. Entferne oder korrigiere keine ID, bevor der zugehörige XML- und Scenegraph-Bestand eindeutig geklärt ist.

## Preplaced-Scenegraph und XML sind nicht synchron

**Validate Data** unterscheidet folgende Fälle:

| Meldung | Bedeutung | Korrektur |
|---|---|---|
| `PREPLACED_XML_WITHOUT_SCENE` | `isPreplaced`-XML-Eintrag ohne Scenegraph-Objekt | Das Toolkit kann nur das gesicherte Löschen des XML-Eintrags anbieten. Geometrie und Transform stehen nicht in der XML und können daraus nicht rekonstruiert werden. |
| `PREPLACED_SCENE_WITHOUT_XML` | Scenegraph-Objekt ohne passenden XML-Eintrag | XML-Eintrag aus ID und unterstützten Attributen rekonstruieren oder das Scenegraph-Objekt löschen. |
| `PREPLACED_SCENE_MISSING_UNIQUE_ID` | Echtes Preplaced-Objekt ohne ID | Manuell korrigieren; eine sichere automatische Zuordnung ist nicht möglich. |
| `DUPLICATE_PREPLACED_SCENE_UNIQUE_ID` | Mehrere Scenegraph-Objekte verwenden dieselbe ID | Manuell auflösen; die Identität ist mehrdeutig. |

Reparaturen sind nicht Bestandteil des schreibgeschützten Scans. Sie werden einzeln angeboten und müssen separat bestätigt werden.

Wird ein Scenegraph-Objekt gelöscht, speichere danach die Map. Führe anschliessend **Reload XML Data** und erneut **Validate Data** aus.

![Bestätigungspflichtige Reparatur einer Preplaced-Inkonsistenz.](images/06PreplacedRepair.jpg)

**Im abgebildeten Dialog erstellt «Yes» den XML-Eintrag. «No» löscht den Scenegraph-Knoten mit allen Kindern.**

`AMBIGUOUS_PREPLACED_NODE` nennt die betroffenen Knoten mit Namen und Knotennummer. Siehe [doppelte Modell-ID reparieren](Workflows/AddPreplacedPlaceable.md#speichern-und-kontrollieren). Beim Dialog **Doppelte Modell-ID entfernen?** bricht **Nein** die Reparatur ab. Zwei eigenständige Placeables mit derselben ID musst du manuell korrigieren.

## Savegame-Import schlägt fehl

### Savegame oder Map enthält Einträge ohne `uniqueId`

- Fehlen IDs in der Map, verwende **Add Missing Unique IDs**, speichere die Map und erstelle einen neuen Spielstand.
- Fehlen IDs im Savegame, kann der Import die Einträge nicht sicher zuordnen. Verwende einen geeigneten neuen Spielstand.

### Doppelte oder mehrdeutige IDs

Der Import bricht bei doppelten vollständigen IDs oder doppelten generierten Identitätshashes ab. Behebe die Identitätsfehler zuerst und validiere beide Bestände erneut.

### Keine Überschneidung zwischen Map und Savegame

Der Bestätigungsdialog warnt, wenn keine Savegame-ID bereits in der Map vorkommt. Dies kann bedeuten, dass:

- der falsche Spielstand ausgewählt wurde,
- der Spielstand mit einer älteren Map-Version erstellt wurde,
- IDs nachträglich geändert oder neu erzeugt wurden.

Importiere nicht, bevor die Herkunft des Savegames eindeutig geklärt ist.

### Preplaced-Synchronisierung blockiert den Import

Führe **Validate Data** aus und behebe zuerst alle Abweichungen zwischen echten Preplaced-Objekten und `isPreplaced`-XML-Einträgen. Der Import prüft die Synchronisierung unmittelbar vor dem Schreiben nochmals.

### Ein zweiter Import ändert nichts

Das ist korrekt, wenn alle Savegame-Placeables bereits vorhanden sind. Der Import ist idempotent und erstellt in diesem Fall kein neues Backup und keine unnötige Dependency-Aktualisierung.

Weitere Details stehen unter [Placeables aus einem Savegame importieren](Workflows/ImportSavegamePlaceables.md).

## Probleme bei der Zaunbearbeitung

### Ein Transform wird automatisch zurückgesetzt

Das Toolkit schützt die Zaunstruktur. Zurückgesetzt werden unter anderem:

- Skalierungen,
- X-/Z-Neigungen,
- veränderte Gate-Breiten,
- verzogene Gate-Anschlüsse,
- unzulässige Ganzzaunbewegungen bei ungültiger Segmentkette,
- gesperrte Stallzaun-Transforms.

Zulässige Translationen und Y-Rotationen bleiben erhalten, wenn nur ein anderer Transformanteil ungültig war.

### Ein Fencepoint wird als `[LOCKED]` angezeigt

Dies ist inzwischen ein seltener Schutzfall für eine nicht regulär auflösbare Konstellation. Der Punkt kann nicht direkt als normaler Bearbeitungspunkt verwendet werden.

Prüfe die benachbarten Segmente und Gates sowie die `[MPT]`-Meldungen. Erzeuge keinen `[LOCKED]`-Zustand absichtlich. Wenn die Zaunstruktur fachlich korrekt erscheint, dokumentiere die betroffene XML-Segmentfolge für eine genauere Analyse.

### Zwei Endpunkte rasten nicht zusammen

Automatisches Einrasten benötigt:

- einen im aktuellen Vorgang bewegten Randpunkt,
- höchstens 0,5 m horizontalen Abstand,
- genau eine eindeutige `end → start`-Verbindung,
- keine mehrdeutige Verzweigung,
- einen unterstützten normalen Zaun beziehungsweise ein zulässiges Gate derselben Serie.

`start → start`, `end → end`, unabhängige Einzel-Gates und bereits vorhandene kleine Lücken ohne bewegten Randpunkt werden nicht automatisch verbunden.

### Gate kann nicht eingefügt werden

Prüfe:

- Ist ein geeigneter Fencepoint ausgewählt?
- Ist das angrenzende Segment mindestens so lang wie die feste Gate-Breite?
- Gehört das Gate zum aktuellen Fence-Design oder kann es als separates Fence-Placeable angelegt werden?
- Bei einem Stallzaun: Gehört das Gate zur Fence-Definition dieses Stalls?
- Wurde die Scenegraph-Auswahl während des nicht-modalen Gate-Dialogs verändert?

Eine geänderte Auswahl während des Dialogs führt aus Sicherheitsgründen zum Abbruch.

### Strukturelle Aktion ist nicht verfügbar

Die Aktionen erwarten unterschiedliche Auswahltypen:

- **Insert Segment at Point:** bearbeitbarer Zaunpunkt oder Tor mit einem benachbarten teilbaren normalen Panel,
- **Insert Gate at Point:** geeigneter Fencepoint,
- **Reverse Fence Section:** eindeutig gerichteter normaler Zaunabschnitt,
- **Open/Close Fence at Point:** unterstützter Joint eines normalen Zauns,
- **Delete Segment at Point:** Fencepoint, Gate oder vollständiger Zaunabschnitt.

Stallzäune und Gate-Joints sind für einzelne Strukturaktionen absichtlich geschützt.

Weitere Details stehen unter [Zäune bearbeiten](Workflows/EditFences.md).

## Dependencies stimmen nicht

Wähle im Reiter **Advanced** die Aktion **Update Dependencies**.

Das Toolkit wertet externe Mods aus `placeables.xml` und der benachbarten `vehicles.xml` aus. Es ergänzt fehlende Dependencies, entfernt Duplikate und die eigene Map-Mod-ID, lässt unbekannte bestehende Einträge jedoch konservativ bestehen.

Wird eine Dependency nicht entfernt, kann sie noch von einem anderen Placeable oder Fahrzeug benötigt werden. Prüfe beide XML-Dateien, bevor Du den Eintrag manuell löschst.

## Temporäre Vorschauen bleiben vor dem Release sichtbar

1. Speichere beabsichtigte Änderungen mit **Save All Changes**.
2. Wähle **Clear All Previews**.
3. Entscheide bei der Rückfrage bewusst zwischen Speichern und Verwerfen.
4. Prüfe den Scenegraph auf `ModPlaceableToolkit_Temporary` und verbleibende `mptPreview_*`-Nodes.
5. Führe **Validate Data** aus.

Echte `preplaced_*`-Objekte werden nicht durch **Clear All Previews** entfernt.

Siehe auch [Map für die Veröffentlichung vorbereiten](Workflows/PrepareMapRelease.md).

## Informationen für eine Fehleranalyse sammeln

Wenn das Problem reproduzierbar bleibt, werden folgende Angaben benötigt:

- Version des GIANTS Editors,
- verwendeter Toolkit-Stand oder Commit,
- betroffene Map und Typ des Placeables,
- genaue Aktion unmittelbar vor dem Fehler,
- vollständiger Text aus Statuszeile oder Dialog,
- zusammenhängende `[MPT]`-Meldungen aus der GE-Konsole,
- relevanter XML-Eintrag mit `uniqueId`, `filename` und betroffenen Sub-Tags,
- Git-Diff der unerwarteten Änderung,
- Information, ob die Map-I3D nach dem Vorgang gespeichert wurde.

Entferne vor dem Weitergeben persönliche Verzeichnispfade oder andere nicht benötigte private Angaben. Verändere jedoch keine `uniqueId`, Segmentindizes oder fachlich relevanten Dateinamen innerhalb des Diagnoseausschnitts.

## Weiterführende Kapitel

- [Erste Schritte](GettingStarted.md)
- [Benutzeroberfläche](UserInterface.md)
- [Workflow-Übersicht](Workflows.md)
