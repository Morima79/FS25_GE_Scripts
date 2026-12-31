# Benutzeroberfläche des ModPlaceableToolkits

[English](en/UserInterface.md)

Das Hauptfenster des **ModPlaceableToolkits** fasst Konfiguration, Auswahl, Bearbeitung und Statusanzeige in einer gemeinsamen Arbeitsansicht zusammen. Der Placeable-Baum bleibt beim Wechsel zwischen den Aktionsreitern sichtbar, sodass die aktuelle Auswahl nicht für jeden Arbeitsschritt neu gesucht werden muss.

Die Abbildungen zeigen die englische Oberfläche im GIANTS Editor 10.0.14. Die Objektbezeichnungen stammen aus den jeweiligen Spiel- und Moddaten.

Dieses Kapitel beschreibt die Bedienelemente und ihre Bedeutung. Ausführliche Arbeitsabläufe und Sicherheitsprüfungen werden in [Workflows.md](Workflows.md) behandelt.

## Sprache des Editors

Beim Öffnen verwendet das Toolkit die GE-Sprache für die Oberfläche, Dialoge, Katalogbeschriftungen und Meldungen. Nach einem Sprachwechsel muss das Toolkit neu gestartet werden. Namen von Spiel- und Modobjekten stammen weiterhin aus den jeweiligen Quelldaten. Die englischen Bezeichnungen dieser Anleitung entsprechen auf Deutsch unter anderem «Objekte» (Placeables), «Zaun» (Fence), «Erweitert» (Advanced) und «Objektdetails» (Placeable details). «Nicht gesetzt» entfernt einen Schalter beim Speichern. «Nein (false)» setzt ihn ausdrücklich auf false. XML-Feldnamen, IDs und Pfade bleiben unverändert. Die Dateien `l10n/l10n_de.xml` und `l10n/l10n_en.xml` gehören neben den Modulordner ins Toolkit-Verzeichnis.

## Aufbau des Hauptfensters

Das Fenster ist in drei Bereiche gegliedert:

1. **Linke Seitenleiste:** dauerhaft verfügbare Daten- und Speicheraktionen sowie die Reiter **Placeables**, **Fence** und **Advanced**.
2. **Rechter Arbeitsbereich:** Pfadeinstellungen, Quellenfilter und Placeable-Baum mit Detailansicht.
3. **Statuszeile:** Zusammenfassung des geladenen Bestands sowie Rückmeldungen zu ausgeführten Aktionen.

Der Name der aktuell geöffneten Map wird oben links fett angezeigt. Dies hilft insbesondere, wenn mehrere GIANTS-Editor-Instanzen oder Toolkit-Fenster gleichzeitig geöffnet sind.

Das Toolkit speichert Fensterposition, Fenstergrösse, aktiven Aktionsreiter und Detailansicht je Map. Beim nächsten Start für dieselbe Map stellt das Toolkit diese Einstellungen wieder her.

![Hauptfenster des ModPlaceableToolkits mit aktivem Reiter Placeables.](images/01ToolkitOverview.jpg)

*Hauptfenster des ModPlaceableToolkits mit aktivem Reiter Placeables.*

## Pfadeinstellungen

Oben im rechten Arbeitsbereich stehen drei Pfadzeilen zur Verfügung.

| Feld | Schaltfläche | Bedeutung |
|---|---|---|
| **Map placeables XML** | **Browse XML** | Zeigt die aktuell verwendete `placeables.xml`. Die Datei wird normalerweise automatisch über die `modDesc.xml` der Map ermittelt. Mit **XML wählen** kannst Du auch eine [externe Arbeitskopie](GettingStarted.md#externe-arbeitskopie-öffnen) für die aktuelle Sitzung öffnen. |
| **Mods Folder** | **Select Mod Folder** | Gemeinsamer Root-Ordner der Mod-ZIPs und entpackten Mods, aus denen Mod-Placeables und Mod-Zäune geladen werden können. |
| **Backup folder** | **Backup Folder** | Zielordner für automatische XML-Backups. Ist kein eigener Ordner festgelegt, verwendet das Toolkit das Verzeichnis der aktiven `placeables.xml`. |

Änderst Du die angezeigte Placeables-XML manuell, werden die Daten nicht allein durch das Bearbeiten des Textfelds neu geladen. Verwende anschliessend **Reload XML Data**.

> Wähle über **Browse XML** keine Savegame-`placeables.xml` als Arbeitsdatei aus. Dafür ist die separate Aktion **Import Savegame** vorgesehen.

## Placeable-Details

Wähle im Baum oder Scenegraph ein geladenes Hauptobjekt mit eindeutiger ID. In der Detailansicht kannst du die beiden optionalen Schalter, `farmId`, `displayName`, `nameL10nKey` und das Bild bearbeiten. Über [Advanced → Detail view](#detail-view) wählst du, wo das Formular erscheint. Bei Gruppen, Mehrfachauswahl, Unterpunkten und unklarer Zuordnung bleibt das Formular gesperrt.

![Objektdetails der Pumpe mit einem ausdrücklich gesetzten Nein und einem nicht gesetzten Schalter](images/19PlaceableDetails.jpg)

An der Wurzel eines Zauns oder Reisfelds kannst du nur `boughtWithFarmlandOverwrite` und `canBeDeletedOverwrite` bearbeiten. «Save metadata» lässt die Geometrie unverändert. Mit «Save Selected Changes» an der Zaunwurzel kannst du den Entwurf zusammen mit verschobenen Zaunpunkten speichern. Vor einer Zusammenführung zweier Zäune speicherst du die Metadaten separat. «Not set» entfernt das Attribut beim Speichern. «No (false)» setzt es ausdrücklich auf false, «Yes (true)» auf true.

Die Detailspalte bleibt 360 Pixel breit. Wenn du das Hauptfenster verbreiterst, bekommt der Baum den zusätzlichen Platz.

Bei offenen Entwürfen bietet **Unsaved placeable details** drei direkte Aktionen an.

- **Save all changes** speichert die offenen Änderungen einschliesslich Vorschauänderungen. Vor einer Konvertierung oder Löschung speichert **Save metadata** nur den Entwurf des betroffenen Objekts.
- **Discard detail drafts** verwirft die Detailentwürfe. Die Einzelfassung **Discard detail draft** betrifft nur das ausgewählte Objekt. Für andere Vorschauänderungen kann eine weitere Rückfrage folgen.
- **Cancel** oder das X bricht die angeforderte Aktion ab und behält die Entwürfe.

Ein Klick genügt. Die frühere Bestätigung mit **Continue** entfällt.

- Ein Stern am Feld zeigt beim Laden der Details eine Abweichung zwischen XML und Scenegraph. Prüfe vor dem Speichern die User Attributes. Fehlt am Preplaced ein in der XML gesetzter Schalter, stellt **Reload XML Data** die Schalter aus der XML wieder her. Sichere vorher gewünschte Änderungen.
- Bei einem Bild nur in der I3D kann die erste Karriere das Standardbild zeigen. Prüfe den Pfad und sichere ihn mit **Save Selected Changes** auch in der XML. Dabei werden weitere Änderungen der Auswahl mitgespeichert. Für ein neues Bild verwende **Browse image** und **Save metadata**.
- Ein nicht gesetzter Schalter entfernt den XML-Wert. Ein ausdrückliches Nein speichert `false`. Bei `farmId` bleibt die Null erhalten, `-1` entfernt den Wert.
- **Browse image** erlaubt DDS und PNG im Map-Mod oder im eindeutig zugeordneten, als Abhängigkeit eingetragenen Quell-Mod. Die Referenz beginnt mit `$mapdir$/` oder `$moddir$ModName/`. Abbrechen behält den bisherigen Entwurf. **Remove image** markiert das Element zum Entfernen. Zusätzliche unbekannte Inhalte verhindern das Löschen.
- Der Auswahlwechsel behält Entwürfe. **Reset** verwirft nur den aktuellen Entwurf. **Save metadata** speichert nur dessen Felder. Verschiebungen bleiben offen. **Save Selected Changes** und **Save All Changes** berücksichtigen passende Entwürfe gemeinsam mit weiteren Änderungen.
- Bei einem Preplaced bleiben Farm-ID, Name und Übersetzungsschlüssel in der XML. Speichere nach Änderungen an Schaltern oder Bild auch die I3D, nachdem du die temporären Vorschauen entfernt hast. Meldet das Toolkit nach erfolgreichem XML-Schreiben einen ausstehenden Abgleich, wiederhole die Synchronisierung vor dem Weiterarbeiten.

## Quellenfilter

Wähle im Dropdown **Quellen** über dem Placeable-Baum die gewünschte Quelle. Der Baum behält die Reihenfolge aus der `placeables.xml` bei. Wenn der ausgewählte Mod nach dem Neuladen fehlt, springt die Auswahl auf **Alle** zurück.

Folgende Filter sind verfügbar:

| Filter | Anzeige |
|---|---|
| **Alle** | Alle eingelesenen Placeables |
| **Grundspiel** | Placeables aus dem Basisspiel |
| **Karte** | Placeables aus der aktuellen Map |
| **Zäune** | Normale Zäune und Placeables mit Stallzaun |
| **Modname** | Placeables des jeweiligen externen Mods |

Wird im Scenegraph ein Objekt ausgewählt, das durch den aktuellen Filter ausgeblendet ist, wechselt das Toolkit für die Synchronisierung automatisch auf **Alle**.

Die Überschrift des Placeable-Baums zeigt die Anzahl der sichtbaren Einträge und die Gesamtzahl an:

```text
Placeables (sichtbar / gesamt)
```

## XML-Gruppen

Enthält die Karten-XML markierte Abschnitte, erscheint neben **Quellen** die Option **XML-Gruppen**. Sie ist anfangs ausgeschaltet. Das Toolkit merkt sich die Einstellung pro Karte. Klappe die Gruppen über das Plus oder Minus im Baum auf und zu. Der Quellenfilter blendet leere Gruppen aus. Der Zähler berücksichtigt nur Objekte.

Nach einem Neuaufbau des Baums lädt das Toolkit die Einträge geschlossener Gruppen erst beim ersten Aufklappen. Wählst du ein enthaltenes Objekt im Scenegraph aus, öffnet sich seine Gruppe automatisch. Der Quellenfilter bleibt aktiv.

Ein einzeiliger Kommentar wie `<!-- g:Hof Süd -->` direkt unter `<placeables>` beginnt einen Abschnitt. Die nächste Marke beginnt einen neuen Abschnitt, auch bei gleichem Namen. Schliesse den letzten Abschnitt mit `<!-- g: -->` ab. Nachfolgende Objekte bleiben ausserhalb der Gruppen. [XML-Beispiel](../techSpec/PlaceableGrouping.de.md#format)

Preplaced-Objekte folgen der XML-Reihenfolge. Auch Objekte mit demselben Scenegraph-Elternknoten können in unterschiedlichen XML-Gruppen stehen. Die Hierarchie im GE bleibt unverändert. Bei fehlendem Abschluss erscheint **Gruppen inaktiv**. Die GE-Konsole nennt den Grund. Die bisherige Baumansicht bleibt verfügbar. Die Gruppen gehören zur Karten-XML. FS25 übernimmt die Gruppenkommentare beim Speichern nicht in die `placeables.xml` des Spielstands.

### Gruppen bearbeiten

1. Speichere oder verwirf offene Objekt-, Zaun- und Metadatenänderungen. Wähle eine Gruppe oder ein Objekt im Baum und klicke neben dem Quellenfilter auf **Gruppen…**. Alternativ öffne **Erweitert → Gruppen bearbeiten**. Das geht auch ohne vorhandene Gruppen und bei ausgeschalteter Gruppenansicht.
2. Wähle die gewünschte Aktion.
   - **Erstellen** – Gib einen Namen ein. Markiere in der Liste den ersten freien Eintrag und klicke auf **Als Anfang**. Markiere den letzten Eintrag und klicke auf **Als Ende**. Du kannst auch die beiden Dropdowns verwenden.
   - **Umbenennen** oder **Auflösen** – Wähle den Abschnitt anhand der XML-Indizes.
   - **Teilen** – Der gewählte Eintrag wird das erste Mitglied der neuen Gruppe.
   - **Grenzen verschieben** – Vermeide Überschneidungen, indem Du zuerst die Nachbargruppe anpasst.
3. Klicke auf **Änderungen prüfen**. Die Liste enthält alle Quellen in XML-Reihenfolge, auch ausgefilterte Objekte. Die Nummer vor einem Gruppennamen kennzeichnet deren Anfang. Ein Stern markiert Änderungen. Beim Auflösen bleiben die Objekte erhalten.
4. Kontrolliere die Zuordnungen und wähle **Speichern** oder **Abbrechen**. Jede weitere Eingabe erfordert eine neue Prüfung. Nach dem Speichern aktualisiert sich der Baum. Schalte für die gruppierte Darstellung bei Bedarf **XML-Gruppen** ein.

![Vorschau der Umbenennung von Water supply in Farm pumps für einen Eintrag](images/17GroupPreview.jpg)

Ziehe den Fensterrand auf, um mehr Zeilen oder längere Namen zu sehen. Das Toolkit merkt sich Grösse und Position des Gruppendialogs pro Karte, auch beim Abbrechen. Gleichnamige Objekte unterscheidest Du am XML-Index vor dem Namen.

Neue Objekte werden hinter der Abschlussmarke angefügt. Löschst Du das letzte Mitglied einer Gruppe, bleiben die Marken als leerer Abschnitt erhalten. Verbindest Du Zäune aus verschiedenen Abschnitten, zeigt eine Rückfrage vor dem Speichern, welcher XML-Eintrag entfällt und welcher Zaun die Segmente übernimmt. Die Gruppenzuordnung des verbleibenden Zauns gilt weiter. «Nein» bricht den gesamten Speichervorgang ab.

Vermeide gleichzeitige Bearbeitungen der Datei. Bei ungültigen Abschnittsgrenzen sind Schreibvorgänge auf der Karten-XML gesperrt. Prüfe die Marken und lade die korrigierte Datei neu. Kann GE sie nicht bytegleich wiedergeben, bleiben die Gruppen schreibgeschützt. Bei einem veralteten Entwurf die Vorschau mit dem aktuellen Stand vergleichen, abbrechen und die XML neu laden.

### Placeables und Kommentare umsortieren

1. Schalte bei Bedarf **Kommentare** neben der Objektanzahl ein. Das Toolkit merkt sich diese Einstellung pro Karte. Freie XML-Kommentare bleiben auch bei einem Quellenfilter sichtbar.
2. Wähle ein Objekt oder einen Kommentar und öffne **Gruppen… → Aktion → Reihenfolge**. Bei einem Kommentar ist die Aktion bereits ausgewählt. Die Liste enthält alle Quellen und freien Kommentare, auch wenn sie im Baum ausgeblendet sind. Die Felder **Vorher → Nachher** zeigen den vollständigen Text der gewählten Kommentarzeile.
3. Mit **Nach oben**, **Nach unten**, **An den Anfang** und **Ans Ende** verschiebst Du eine Zeile innerhalb ihres Abschnitts. Für einen Wechsel wählst Du den **Zielabschnitt** und klickst auf **Verschieben**. Die Zeile landet am Ende des Abschnitts. Die Zahl in eckigen Klammern unterscheidet gleichnamige Gruppen und freie Bereiche. Auch leere Abschnitte sind erreichbar.
4. Prüfe die markierten Zeilen. Die Positionsnummern zählen Kommentare mit und unterscheiden sich deshalb von den XML-Indizes der Placeables. Freie Kommentare lassen sich einzeln bewegen. Kommentare innerhalb eines Objekts und alle Zaunsegmente bleiben Teil des Objekts.
5. Führe weitere Schritte aus oder klicke auf **Zurücksetzen**. **Abbrechen** verwirft den Entwurf. **Speichern** übernimmt die Änderungen gemeinsam mit einer Sicherung. Ändern sich Objektindizes, baut das Toolkit die Vorschauen neu auf. Bei einer Fehlermeldung zum Neuaufbau lade die XML erneut, bevor Du weiterarbeitest.

### Kommentare bearbeiten

Öffne **Gruppen… → Aktion → Reihenfolge**. Du kannst frei stehende Kommentare direkt unter `<placeables>` bearbeiten. Kommentare innerhalb eines Objekts gehören zum Objekt. Für Gruppenmarken verwende die [Gruppenbearbeitung](#gruppen-bearbeiten).

![Aktion Order mit geöffnetem Dialog Edit comment für den Kommentar zu den Gerätehallen](images/18EditComment.jpg)

- **Davor einfügen** und **Danach einfügen** setzen einen neuen Kommentar in denselben Abschnitt wie die markierte Zeile.
- **Ans Zielende** fügt den Kommentar am Ende des gewählten **Zielabschnitts** ein. Das funktioniert auch ohne markierte Zeile, in leeren Abschnitten und bei leerer Liste.
- **Bearbeiten** öffnet den vollständigen Text. Gib ihn ohne `<!--` und `-->` ein. Leerzeichen und Zeilenumbrüche gehören zum Text. Leere Texte, reiner Leerraum, das Präfix `g:`, doppelte Bindestriche, ein Bindestrich am Ende und ungültige XML-Zeichen sind gesperrt.
- **Löschen** zeigt Abschnitt und Text zur Bestätigung. Die Zeile bleibt als **Gelöscht** sichtbar. Mit **Wiederherstellen** nimmst Du die Löschung zurück.

**In Vorschau übernehmen** ändert nur den Entwurf. Du kannst neue Kommentare sofort verschieben. **Speichern** schreibt alle Änderungen mit einer gemeinsamen Sicherung. Wenn GE die XML nicht unverändert wiedergeben kann, bleibt die Datei geschützt. Prüfe bei mehrzeiligem Text die Zeilenumbrüche. **Zurücksetzen** verwirft alle Schritte im Dialog.

## Placeable-Baum

Jeder Root-Eintrag enthält den XML-Index, den Typ, den Status, den Anzeigenamen und den XML-Pfad.

Beispiel:

```text
[012] [PLACEABLE] READY | machineBarn | $moddir$FS25_MachineBarn/placeables/machineBarn.xml
```

Mögliche Typen sind:

- **PLACEABLE**
- **PREPLACED**
- **FENCE**
- **STALL**
- **RICE FIELD**

Echte Preplaced-Placeables werden unter dem Namen ihrer direkten Transformgroup im Scenegraph gruppiert. Bei normalen Zäunen und Placeables mit Stallzaun enthält der Baum zusätzlich die Zaunabschnitte, Fencepoints und Gates. Diese Unterbäume sind nach dem Laden zunächst zugeklappt.

Zaunelemente werden unter anderem wie folgt dargestellt:

```text
Zaunabs. 001
Zaunabs. 002 (geschlossen)
fencePoint_001
fencePoint_002
gate_003
```

In seltenen, nicht regulär auflösbaren Konstellationen kann ein Fencepoint zusätzlich mit `[LOCKED]` gekennzeichnet sein. Ein solcher Punkt kann nicht direkt verschoben oder als normaler Bearbeitungspunkt verwendet werden.

### Status und Farben

| Status | Bedeutung |
|---|---|
| **READY** | Eintrag wurde erkannt und die Vorschau beziehungsweise das echte Preplaced-Objekt ist verfügbar. |
| **AMBIGUOUS** | Mehrere Knoten tragen dieselbe ID. Die Metadaten sind gesperrt. |
| **NOT LOADED** | Der XML-Eintrag ist vorhanden, die Vorschau ist jedoch nicht geladen, etwa nach **Clear All Previews**. |
| **MISSING ID** | Dem Eintrag fehlt eine `uniqueId`. Bestimmte sichere Zuordnungs- und Schreiboperationen sind dadurch eingeschränkt. |
| **ERROR** | Der Eintrag weist beispielsweise eine doppelte ID, eine fehlende Mod-/XML-Datei oder ungültige Zaunsegmente auf. |

Die Hintergrundfarben unterstützen die schnelle Orientierung:

- Grün kennzeichnet regulär geladene Einträge.
- Gelb kennzeichnet Warnungen wie **NOT LOADED** oder **MISSING ID**.
- Rot kennzeichnet Fehler.
- Hellbraun kennzeichnet Zaunaktionen und Zaunelemente.
- Blau kennzeichnet Auswahl- und Navigationsfunktionen.

Bei einem geladenen normalen Zaun ist bereits der Root-Eintrag hellbraun. Bei einem Stall bleibt der Placeable-Root grün; dessen Zaun-Untergruppe und Zaunelemente sind hellbraun.

Das [Beispiel im Reiter Fence](#reiter-fence) zeigt einen aufgeklappten Zaunabschnitt mit ausgewähltem Tor und den Koordinaten beider Torenden.

## Auswahl und Scenegraph-Synchronisierung

Die Auswahl ist bidirektional mit dem Scenegraph des GIANTS Editors verbunden.

- Wählst Du im Toolkit ein Placeable, eine Preplaced-Gruppe, einen Zaunabschnitt, einen Fencepoint oder ein Gate, wird der zugehörige Scenegraph-Node ausgewählt.
- Wählst Du einen zugeordneten Node im Scenegraph, sucht und markiert das Toolkit den entsprechenden Eintrag.
- Benötigte Elternknoten im Toolkit-Baum werden dabei automatisch geöffnet.
- Nach gezielten Aktualisierungen versucht das Toolkit, die aktuelle Auswahl beizubehalten.
- Neu hinzugefügte Placeables oder Gates werden nach erfolgreichem Aufbau automatisch ausgewählt.

Ein Reiterwechsel ändert die Auswahl nicht und schaltet auch nicht automatisch auf einen zur Auswahl passenden Reiter um.

### Jump to

Die Checkbox **Jump to** steuert die automatische Kameranavigation.

Ist sie aktiviert, rahmt der GIANTS Editor das ausgewählte Placeable beziehungsweise die ausgewählte Preplaced-Gruppe ein. Beim Aktivieren wird die aktuelle Auswahl sofort angesprungen.

### Jump Fence Points

Die Checkbox **Jump Fence Points** erweitert die Kameranavigation auf:

- Zaunabschnitte,
- Fencepoints,
- Gates.

Sie wirkt nur zusammen mit **Jump to**. Die Auswahl und Scenegraph-Synchronisierung funktionieren unabhängig von beiden Checkboxen.

![Markierter Endpunkt im Toolkit-Baum und in der 3D-Ansicht.](images/05FencePointSelection.jpg)

*Markierter Endpunkt im Toolkit-Baum und in der 3D-Ansicht.*

## Dauerhaft verfügbare Aktionen

Die Gruppen **Data** und **Save** bleiben unabhängig vom aktiven Reiter sichtbar.

### Data

| Aktion | Funktion |
|---|---|
| **Reload XML Data** | Liest die aktive `placeables.xml` neu ein und baut die erforderlichen Vorschauen sowie den Toolkit-Baum neu auf. Ungespeicherte Änderungen werden vorher geprüft. |
| **Validate Data** | Fragt bei ungespeicherten Preview-Änderungen zuerst nach dem Speichern. Danach lädt es die XML-Daten für die Prüfung neu und führt zunächst einen nur lesenden Konsistenzscan aus. Mögliche Reparaturen werden getrennt angeboten und benötigen eine eigene Bestätigung. |
| **Clear All Previews** | Entfernt alle temporären Toolkit-Vorschauen. Echte Preplaced-Objekte bleiben erhalten. Bei ungespeicherten Änderungen fragt das Toolkit, ob diese zuvor gespeichert werden sollen. |

### Save

| Aktion | Funktion |
|---|---|
| **Save Selected Changes** | Speichert die unterstützten Änderungen des aktuell ausgewählten Placeables, Stallzauns, Zaunabschnitts oder Fencepoints. |
| **Save All Changes** | Sucht alle erkannten Placeable-, Metadaten- und Zaunänderungen und speichert sie gemeinsam. |

Vor schreibenden XML-Änderungen wird automatisch ein Backup erstellt. Wenn keine relevante Änderung vorliegt, wird die XML nicht unnötig geschrieben.

## Reiter Placeables

Der Reiter **Placeables** enthält Aktionen zum Hinzufügen, Importieren, Konvertieren und Löschen vollständiger Placeables.

### Add Placeable

| Aktion | Funktion |
|---|---|
| **Add Mod Placeable** | Wählt eine Mod-ZIP oder eine XML im **Mods Folder**. Externe ZIPs werden vor dem Laden automatisch dorthin kopiert. |
| **Add Placeable (Reference)** | Fügt einen referenzierten Preplaced-Eintrag hinzu, dessen Quelldateien ausserhalb der Map verbleiben. |
| **Add Placeable (Import)** | Importiert ein Placeable in die Map und legt den zugehörigen Preplaced-Eintrag an. |
| **Import Savegame** | Übernimmt noch nicht vorhandene Placeables aus der `placeables.xml` eines Savegames. Dies ist der richtige Weg für im Spiel gewählte Placeable-Konfigurationen. |

Beim direkten Hinzufügen über die ersten drei Aktionen steht keine Konfigurationsauswahl wie im Spiel zur Verfügung.

### Selected Placeable

| Aktion | Funktion |
|---|---|
| **Retry Selected Preview** | Versucht, die Vorschau des ausgewählten, nicht geladenen Eintrags erneut aufzubauen. |
| **Convert Placeable** | Konvertiert das ausgewählte geeignete Placeable in ein echtes Preplaced-Objekt der Map. |
| **Delete Selected Object** | Löscht das vollständig ausgewählte Placeable nach einer Sicherheitsbestätigung. Bei echten Preplaced-Objekten wird zusätzlich der zugehörige Scenegraph-Node gelöscht. |

**Delete Selected Object** ist als Warnaktion farblich abgesetzt. Nach dem Löschen eines echten Preplaced-Objekts musst Du die Map im GIANTS Editor speichern, damit die Scenegraph-Änderung bestehen bleibt.

## Reiter Fence

Der Reiter **Fence** enthält alle strukturellen Zaunaktionen. Die meisten Aktionen beziehen sich auf den aktuell ausgewählten Zaun, Zaunabschnitt oder Fencepoint.

| Aktion | Funktion |
|---|---|
| **Auto-adjust panel length** | Passt einzelne Zaunpunkte an zulässige Panellängen an. Standardmässig pro Karte aktiv. |
| **Insert New Fence** | Lädt den Basegame-, Map- und Mod-Zaunkatalog mit Fortschrittsanzeige und fügt danach einen neuen Zaun mit einem ersten Abschnitt in der Panel-Länge der gewählten Fence-XML ein. Der neue Endpunkt wird ausgewählt. |
| **Insert New Fence Section** | Fügt dem ausgewählten normalen Zaun einen neuen, unabhängigen Abschnitt in der Panel-Länge seiner Fence-XML hinzu und wählt dessen Endpunkt aus. |
| **Insert Segment at Point** | Fügt am ausgewählten bearbeitbaren Fencepoint ein Segment ein. Bei einem ausgewählten Gate wird ein angrenzendes normales Panel geteilt, niemals das Gate selbst. |
| **Insert Gate at Point** | Lädt den kompatiblen Gate-Katalog mit Fortschrittsanzeige und ersetzt beziehungsweise ergänzt danach den Bereich am ausgewählten Fencepoint durch das gewählte Gate. |
| **Update Fence Preview** | Übernimmt verschobene Fencepoints beziehungsweise eine Ganzzaun-Verschiebung in das interne Vorschaumodell und baut die betroffene Vorschau neu auf. Die XML bleibt dabei unverändert. |
| **Reverse Fence Section** | Kehrt die Richtung des ausgewählten Zaunabschnitts um. |
| **Open/Close Fence at Point** | Öffnet einen geschlossenen Zaunabschnitt am ausgewählten Punkt oder schliesst eine zuvor geöffnete Stelle wieder. |
| **Delete Segment at Point** | Löscht das Segment am ausgewählten Punkt beziehungsweise das eindeutig ausgewählte Zaunelement. |

**Delete Segment at Point** ist als Warnaktion farblich abgesetzt. Schreibt eine Strukturaktion in die XML-Datei, erstellt das Toolkit zuerst ein Backup. `Open/Close Fence at Point` ändert eine temporäre Öffnung zunächst nur in der Vorschau. Der Ablauf steht unter [Zäune bearbeiten](Workflows/EditFences.md).

![Aktionen für die strukturelle Bearbeitung eines ausgewählten Zauns.](images/03FenceTab.jpg)

*Aktionen für die strukturelle Bearbeitung eines ausgewählten Zauns.*

## Reiter Advanced

### Detail view

Für ein eigenes Detailfenster bei voller Baumbreite wähle **Separate window** und klicke unter dem Baum auf **Placeable details...**. Du kannst das Fenster auf einen zweiten Monitor ziehen. Die Einstellung gilt sofort und bleibt für diese Map gespeichert. Offene Entwürfe bleiben beim Umschalten erhalten.

| Einstellung | Verhalten |
| --- | --- |
| **Automatic** (Standard) | Ab 1080 Pixeln Fensterbreite steht das Formular rechts. Darunter erscheint die Schaltfläche für das separate Fenster. Das gilt auch beim Verändern der Breite. |
| **Integrated** | Das Formular bleibt rechts neben dem Baum. |
| **Separate window** | Die Schaltfläche bleibt unabhängig von der Breite verfügbar. |

Zum Verkleinern ziehst du den Fensterrand nach innen. **Reset Window Size** ist dafür nicht nötig.

### Tools

| Aktion | Funktion |
|---|---|
| **Level ground under object** | Ebnet nach Bestätigung das Gelände unter einem Tor oder den definierten Flächen eines Placeables ein. |
| **Undo terrain leveling** | Nimmt die letzte Einebnung der Sitzung zurück, sofern die betroffenen Höhen unverändert sind. |
| **Edit groups** | [XML-Gruppen bearbeiten](#gruppen-bearbeiten) und Zuordnungen vor dem Speichern prüfen. |
| **Update Dependencies** | Gleicht die benötigten Mod-Abhängigkeiten aus `placeables.xml` und der benachbarten `vehicles.xml` mit der `modDesc.xml` ab. |
| **Add Missing Unique IDs** | Ergänzt nach Bestätigung fehlende `uniqueId`-Attribute und erstellt zuvor ein Backup. |
| **Debug Draw: Off/On** | Schaltet die grafische Diagnose für geladene Placeables und Zäune in der 3D-Ansicht um. |
| **Reset Window Size** | Setzt Position und Grösse des Toolkit-Fensters auf die Standardwerte zurück. |

![Detailansicht, Geländewerkzeuge, Gruppenbearbeitung und Diagnose im Reiter Advanced.](images/02AdvancedTab.jpg)

*Detailansicht, Geländewerkzeuge, Gruppenbearbeitung und Diagnose im Reiter Advanced.*

## Statuszeile und Meldungen

Die Statuszeile am unteren Fensterrand zeigt im Grundzustand eine Zusammenfassung:

```text
Status: <Einträge> entries | <Vorschauen> previews | <Fehler> errors | <Warnungen> warnings
```

Nach einer Aktion zeigt sie stattdessen deren Ergebnis oder eine Fehlermeldung. Zusätzliche technische Details werden in der Konsole des GIANTS Editors mit dem Präfix `[MPT]` protokolliert.

Reine Erfolgs- und Ergebnismeldungen erscheinen normalerweise nur in Statuszeile und Konsole. Dialoge bleiben für Sicherheitsbestätigungen, Auswahlentscheidungen und echte Fehler reserviert.

## Weiterführende Kapitel

- [Erste Schritte](GettingStarted.md)
- [Arbeitsabläufe](Workflows.md)
- [Fehlerbehebung](Troubleshooting.md)
