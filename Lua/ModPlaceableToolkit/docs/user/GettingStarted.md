# Erste Schritte mit dem ModPlaceableToolkit

Das **ModPlaceableToolkit** erweitert das GIANTS Placeable Toolkit für den **GIANTS Editor (FS25)**. Es unterstützt Dich dabei, Placeables einer Map zu laden, zu positionieren, zu prüfen und kontrolliert mit der `placeables.xml` zu synchronisieren.

Dieses Kapitel beschreibt den grundlegenden Einstieg. Weiterführende Funktionen wie Preplaced-Placeables, Zaunbearbeitung, Savegame-Import, Validierung und Debug-Funktionen werden in separaten Dokumenten beschrieben.

## Voraussetzungen

Für die Verwendung benötigst Du:

- Farming Simulator 25,
- eine passende Version des GIANTS Editors,
- eine Map, die Du im GIANTS Editor bearbeiten kannst,
- eine gültige `modDesc.xml` für die Map,
- für Mod-Placeables einen gemeinsamen Ordner mit entpackten Mods.

Empfohlen wird zusätzlich eine Versionsverwaltung mit Git oder mindestens eine regelmässige Sicherung der Map-Dateien.

> Das Toolkit erstellt vor schreibenden Änderungen an der `placeables.xml` automatisch ein Backup. Eine Versionsverwaltung ersetzt dies trotzdem nicht.

## Installation

Kopiere den vollständigen Ordner `ModPlaceableToolkit` in den Script-Ordner des GIANTS Editors.

Die Verzeichnisstruktur muss erhalten bleiben:

```text
ModPlaceableToolkit/
├─ ModPlaceableToolkit.lua
└─ MPTModules/
   └─ ...
```

`ModPlaceableToolkit.lua` lädt die benötigten Module aus `MPTModules`. Einzelne Dateien sollten deshalb nicht getrennt installiert oder verschoben werden.

## Toolkit öffnen

1. Öffne Deine Map im GIANTS Editor.
2. Starte `ModPlaceableToolkit.lua` über das Script-Menü des Editors.
3. Das Toolkit ermittelt die zur Map gehörenden Konfigurationsdateien.
4. Die Placeables und die zugehörigen Vorschauen werden automatisch geladen.
5. Nach Abschluss des Ladevorgangs steht das Toolkit-Fenster für die Bearbeitung bereit.

Der initiale Ladevorgang kann abhängig von der Anzahl und Art der Placeables eine gewisse Zeit benötigen. Währenddessen zeigt das Toolkit ein Fortschrittsfenster an.

Du musst vorhandene Placeables nach dem Start normalerweise nicht manuell einlesen oder einzeln laden.

Beim ersten Start für eine Map müssen gegebenenfalls noch einzelne Pfade eingerichtet werden. Diese Einstellungen werden mapbezogen gespeichert und beim erneuten Öffnen der Map wiederhergestellt.

## Grundlegende Map-Konfiguration

Im Normalfall ermittelt das Toolkit die wichtigsten Map-Dateien automatisch. Manuell konfiguriert werden vor allem Verzeichnisse, die ausserhalb der Map liegen oder nicht eindeutig aus der Map-Konfiguration hervorgehen.

Besonders relevant sind:

- **modDesc.xml** der aktuellen Map,
- die daraus ermittelte **Placeables XML**,
- **Extracted Mod Folder**,
- **Backup Folder**.

### modDesc.xml und Placeables XML

Das Toolkit verwendet die `modDesc.xml` der aktuell geöffneten Map, um die Map-Konfiguration auszulesen. Darüber wird normalerweise auch die zugehörige `placeables.xml` ermittelt und automatisch übernommen.

Ein typischer Aufbau kann beispielsweise so aussehen:

```text
FS25_MyMap/
├─ map/
│  └─ map.i3d
├─ config/
│  └─ placeables.xml
└─ modDesc.xml
```

Die tatsächliche Verzeichnisstruktur kann je nach Map abweichen. Entscheidend ist die Konfiguration in der `modDesc.xml`.

Eine manuelle Auswahl der **Placeables XML** ist daher im normalen Arbeitsablauf nicht erforderlich. Der entsprechende Auswahl-Button dient als Fallback, beispielsweise wenn:

- die `placeables.xml` nicht aus der `modDesc.xml` ermittelt werden kann,
- die Map-Konfiguration unvollständig oder ungewöhnlich aufgebaut ist,
- bewusst eine andere Placeable-Konfiguration geladen werden soll.

> Verwende als manuellen Fallback **nicht** die `placeables.xml` eines Savegames. Der Savegame-Import ist ein eigener Workflow.

### Extracted Mod Folder

Für Mod-Placeables benötigt das Toolkit Zugriff auf die entpackten Mod-Dateien.

Wähle als **Extracted Mod Folder** den gemeinsamen Root-Ordner, der die einzelnen entpackten Mods enthält.

Beispiel:

```text
D:/FS25/ExtractedMods/
├─ FS25_MachineBarn/
│  └─ ...
├─ FS25_FarmBuildings/
│  └─ ...
└─ FS25_OtherMod/
   └─ ...
```

Die Einstellung muss also auf

```text
D:/FS25/ExtractedMods/
```

zeigen und **nicht** direkt auf

```text
D:/FS25/ExtractedMods/FS25_MachineBarn/
```

Innerhalb eines Mod-Ordners können die eigentlichen Placeable-XML-Dateien beliebig tiefer liegen, beispielsweise:

```text
D:/FS25/ExtractedMods/FS25_MachineBarn/placeables/machineBarn.xml
```

### Backup Folder

Vor dem Schreiben in die `placeables.xml` erstellt das Toolkit automatisch ein Backup.

Mit **Backup Folder** kannst Du festlegen, wo diese Sicherungen gespeichert werden.

Ist kein eigener Backup-Ordner konfiguriert, verwendet das Toolkit das Verzeichnis der aktiven `placeables.xml`.

Die Backup-Dateien folgen diesem Schema:

```text
placeables_bak_<timestamp>.xml
```

Pro Backup-Ordner werden die neuesten Toolkit-Backups aufbewahrt; ältere Toolkit-Backups werden automatisch bereinigt.

## Automatischer Startvorgang

Nach dem Öffnen des Toolkits läuft der normale Einstieg weitgehend automatisch ab:

1. Die aktuelle Map und ihre `modDesc.xml` werden erkannt.
2. Die zugehörige `placeables.xml` wird ermittelt.
3. Die vorhandenen Placeable-Einträge werden eingelesen und klassifiziert.
4. Die benötigten Vorschauen werden geladen beziehungsweise vorhandene echte Preplaced-Objekte erkannt.
5. Das Toolkit baut seine Arbeitsansicht auf.

Während dieses Vorgangs zeigt ein Fortschrittsfenster den aktuellen Ladefortschritt an.

Temporär geladene Vorschauen werden unter folgendem Root im Scenegraph verwaltet:

```text
ModPlaceableToolkit_Temporary
```

Mod-Vorschauen werden darunter nach Mod gruppiert, beispielsweise:

```text
ModPlaceableToolkit_Temporary
└─ Mods
   └─ FS25_MachineBarn
      └─ mptPreview_machineBarn
```

Diese Vorschauen dienen der Bearbeitung und gehören nicht dauerhaft zur Map.

## Ein Placeable positionieren

Nach Abschluss des automatischen Ladevorgangs kannst Du direkt mit der Bearbeitung beginnen:

1. Wähle das gewünschte Placeable im Toolkit oder den zugehörigen Preview-Node im Scenegraph aus.
2. Verschiebe oder rotiere das Objekt mit den normalen Werkzeugen des GIANTS Editors.
3. Kontrolliere die Position in der 3D-Ansicht.

Bei normalen Placeable-Vorschauen werden Position und Rotation beim Speichern mit dem zugeordneten Eintrag der `placeables.xml` abgeglichen.

> Echte Preplaced-Placeables werden anders behandelt. Ihr Scenegraph-Transform gehört zur Map-I3D und wird nicht wie ein normaler Preview-Transform in die `placeables.xml` zurückgeschrieben.

## Änderungen speichern

Für das Speichern stehen zwei grundlegende Varianten zur Verfügung.

### Save Selected Changes

Verwende **Save Selected Changes**, wenn Du gezielt den aktuell ausgewählten Eintrag speichern möchtest.

Das Toolkit:

1. ermittelt den zugehörigen Eintrag in der `placeables.xml`,
2. prüft die unterstützten Änderungen,
3. erstellt bei Bedarf ein Backup,
4. schreibt die freigegebenen Änderungen in die XML-Datei.

Wenn keine relevante Änderung erkannt wurde, wird die XML nicht unnötig geändert.

### Save All Changes

Verwende **Save All Changes**, wenn mehrere Placeables oder Fencepoints bearbeitet wurden.

Das Toolkit sucht nach allen erkannten Änderungen und speichert sie gemeinsam. Dadurch musst Du nicht jeden Eintrag einzeln auswählen und speichern.

Auch hier wird vor dem eigentlichen Schreibvorgang ein Backup erstellt.

## Neues Mod-Placeable hinzufügen

Ein typischer nächster Schritt ist das Hinzufügen eines Placeables aus einem entpackten Mod.

1. Stelle sicher, dass der Mod unterhalb des konfigurierten **Extracted Mod Folder** entpackt vorliegt.
2. Wähle im Toolkit **Add Mod Placeable**.
3. Wähle die gewünschte Placeable-XML des Mods aus.
4. Das Toolkit legt den neuen Eintrag in der Map-`placeables.xml` an und lädt eine temporäre Vorschau in den Scenegraph.
5. Positioniere und rotiere die Vorschau im GIANTS Editor.
6. Speichere spätere Änderungen mit **Save Selected Changes** oder **Save All Changes**.

> **Wichtig:** Beim direkten Hinzufügen eines Placeables über das Toolkit gibt es keine Konfigurationsauswahl wie beim Platzieren im Spiel. Das Placeable wird auf Basis seiner XML-Grundkonfiguration hinzugefügt. Wenn eine im Spiel gewählte Konfiguration übernommen werden soll, verwende stattdessen den **Savegame-Import-Workflow**. Dabei kann ein bereits im Spiel platziertes und konfiguriertes Placeable aus einem Savegame übernommen werden.

Beispielstruktur:

```text
ExtractedMods/
└─ FS25_MachineBarn/
   └─ placeables/
      └─ machineBarn.xml
```

Das Toolkit verwendet die XML-Datei des Placeables, um die zugehörige I3D-Datei zu ermitteln und als Vorschau zu laden.

## Änderungen kontrollieren

Nach einem Schreibvorgang solltest Du insbesondere bei grösseren Änderungen kontrollieren:

- ob die gewünschte Position und Rotation in der `placeables.xml` gespeichert wurden,
- ob keine unbeabsichtigten Einträge verändert wurden,
- ob das Backup erfolgreich angelegt wurde,
- ob der GIANTS Editor beziehungsweise das Toolkit Fehler oder Warnungen gemeldet hat.

Bei Verwendung von Git empfiehlt sich zusätzlich ein Diff der geänderten `placeables.xml`.

Das Toolkit versucht bestehende XML-Inhalte möglichst gezielt zu ändern. Unbekannte Attribute und vorhandene Sub-Elemente sollen bei normalen Aktualisierungen erhalten bleiben. Durch den GIANTS-XML-Writer können sich jedoch Formatierung, Leerzeilen oder die Darstellung der Datei ändern.

## Temporäre Vorschauen entfernen

Temporäre Preview-Nodes werden nur für die Arbeit im GIANTS Editor benötigt.

Mit **Clear All Previews** kannst Du die vom Toolkit erzeugten temporären Vorschauen wieder entfernen.

Echte Preplaced-Placeables werden dadurch nicht entfernt.

Vor der Veröffentlichung einer Map empfiehlt es sich, temporäre Vorschauen zu entfernen und die Map-Dateien anschliessend nochmals zu kontrollieren.

## Typischer Kurzablauf

Für die meisten einfachen Arbeiten reicht folgender Ablauf:

1. Map im GIANTS Editor öffnen.
2. ModPlaceableToolkit starten.
3. Automatischen Ladevorgang im Fortschrittsfenster abwarten.
4. Falls erforderlich **Extracted Mod Folder** oder **Backup Folder** prüfen.
5. Gewünschtes Placeable auswählen oder ein neues Mod-Placeable hinzufügen.
6. Placeable im Scenegraph positionieren.
7. **Save Selected Changes** oder **Save All Changes** ausführen.
8. Ergebnis und Backup kontrollieren.
9. Temporäre Vorschauen bei Bedarf mit **Clear All Previews** entfernen.
10. Map speichern und Änderungen in Git prüfen.

Die **Placeables XML** muss dabei normalerweise nicht manuell ausgewählt werden. Der entsprechende Button ist nur für Ausnahmefälle vorgesehen.

Sollen Konfigurationen eines im Spiel platzierten Placeables übernommen werden, verwende nicht **Add Mod Placeable**, sondern den **Savegame-Import-Workflow**.

## Nächste Schritte

Nach diesem Einstieg sind insbesondere folgende Themen relevant:

- Benutzeroberfläche und Bedienelemente,
- Arbeiten mit Preplaced-Placeables,
- Placeables konvertieren,
- Zäune und Stallzäune bearbeiten,
- Savegame-Placeables importieren,
- Validierung und Dependency-Prüfung,
- Fehlerdiagnose und Debug-Funktionen.

Diese Themen werden in den weiterführenden Kapiteln der Benutzerdokumentation beschrieben.
