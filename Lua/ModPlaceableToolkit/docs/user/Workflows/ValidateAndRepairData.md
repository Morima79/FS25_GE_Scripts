# Daten validieren und reparieren

[English](../en/Workflows/ValidateAndRepairData.md)

Dieser Workflow prüft die `placeables.xml`, die geladenen Vorschauen und die Zuordnung echter Preplaced-Objekte. Die Validierung selbst ist schreibgeschützt; Reparaturen werden separat angeboten.

[Zur Workflow-Übersicht](../Workflows.md)

## Validierung ausführen

1. Wähle **Validate Data**.
2. Sind Preview-Änderungen ungespeichert, bestätige zuerst deren atomare Speicherung. Mit **No** wird die Validierung abgebrochen und die Vorschau bleibt unverändert.
3. Warte, bis die aktuelle `placeables.xml` neu in den Cache eingelesen und geprüft wurde.
4. Prüfe Statuszeile, Dialoge und GE-Konsole.
5. Entscheide bei jeder angebotenen Reparatur einzeln.

Vorhandene Preview-Nodes werden für den Scan nicht gelöscht oder neu aufgebaut. Externe XML-Änderungen werden deshalb auch ohne vorheriges **Reload XML Data** berücksichtigt.

## Gelände prüfen und unter einem Objekt einebnen

**Daten prüfen** vergleicht gespeicherte Segmente mit dem aktuellen GE-Gelände. Die Konsole nennt Objekt, Segmentnummer und Messwert.

| Meldung | Bedeutung |
|---|---|
| `FENCE_SLOPE` | Warnung bei Überschreitung von `maxSlopeAngle` (Standard 45°). Bei Toren gilt zusätzlich die kleinere Grenze aus `maxVerticalAngle`. |
| `GATE_HEIGHT` | Höhenunterschied vom ersten zum zweiten Pfosten. Über 5 cm erscheint eine Warnung, über 20 cm ein Fehler. |
| `GATE_TERRAIN` | Fehler bei mehr als 5 cm Bodenüberstand zwischen den Pfosten gegenüber der Höhe am Toranfang. |
| `GATE_SWING` | Warnung bei mehr als 5 cm Bodenüberstand im geschätzten Schwenkbereich. |

Die Schwellen sind Prüfhilfen des Toolkits. Ein Tor kann auch bei gleichen Pfostenhöhen am Hang anstossen. Bei Drehflügeln prüft das Toolkit vorsorglich beide Seiten. Öffnungsrichtung, Bodenfreiheit und Kollisionen mit anderen Objekten bitte im Spiel kontrollieren.

1. Sichere die Karte. Wähle im Scenegraph genau einen Torknoten oder den Hauptknoten eines Placeables mit definierten `levelAreas`.
2. Wähle **Erweitert → Gelände unter Objekt einebnen**. Prüfe Zielhöhe, Anzahl der Höhenpunkte und grösste Änderung. Der Übergang kann benachbarte Flächen verändern.
3. Bestätige die Änderung. Beim Tor gilt die Bodenhöhe am ersten Pfosten. Bei anderen Objekten gilt die Höhe des Hauptknotens. Ohne auflösbare Flächen bleibt das Gelände unverändert.
4. Kontrolliere das Ergebnis. **Einebnung zurücknehmen** gilt nur für die letzte Änderung in dieser Toolkit-Sitzung. Nach zwischenzeitlichen Änderungen an den betroffenen Höhenpunkten bricht die Rücknahme ab.
5. Lade die Vorschauen neu und prüfe die Daten nochmals. Entferne die Vorschauen vor dem Speichern der Karte im GE. Das Speichern der Objekt-XML allein sichert keine Geländehöhen.

## Preplaced-Inkonsistenzen

| Situation | Mögliche Aktion |
|---|---|
| Scenegraph-Objekt vorhanden, XML-Eintrag fehlt | XML-Eintrag nach Backup aus `uniqueId` und unterstützten Benutzerattributen rekonstruieren oder das Scenegraph-Objekt löschen. |
| `isPreplaced`-XML-Eintrag vorhanden, Scenegraph-Objekt fehlt | XML-Eintrag nach Backup löschen. Das Objekt kann nicht rekonstruiert werden, weil Geometrie und Transform nicht in der XML stehen. |
| Scenegraph-`uniqueId` fehlt | Manuell korrigieren; keine sichere automatische Zuordnung möglich. |
| Zwei eigenständige Objekte verwenden dieselbe `uniqueId` | Vergleiche die gemeldeten Knoten und korrigiere die Zuordnung von Hand. |
| Ein älteres Modell wiederholt die ID seiner Hauptgruppe | Bei eindeutig erkanntem Aufbau bietet **Daten prüfen** die Reparatur **Doppelte Modell-ID entfernen?** an. |

**Im Dialog zur Modell-ID** entfernt **Ja** nur die zusätzliche ID am Modell. **Nein** bricht ab. Die Hauptgruppe und die XML-Datei bleiben erhalten. Prüfe die Daten erneut, speichere die Karte im GE und öffne sie wieder. Fehlt das Angebot, prüfe die Knoten manuell. Solange die Zuordnung mehrdeutig ist, bleiben Löschen und Metadatenänderungen am betroffenen Objekt sowie der Savegame-Import gesperrt.

Wenn ein Scenegraph-Objekt gelöscht wird, musst Du die Map speichern, damit die Löschung dauerhaft wird.

![Getrennte Validierung und bestätigungspflichtige Reparatur eines Preplaced-Eintrags.](../images/06PreplacedRepair.jpg)

**Im abgebildeten Dialog zum fehlenden XML-Eintrag erstellt «Yes» den XML-Eintrag. «No» löscht den Scenegraph-Knoten mit allen Kindern.**

## Fehlende IDs ergänzen

Verwende **Add Missing Unique IDs**, wenn normale XML-Einträge keine `uniqueId` besitzen.

1. Öffne den Reiter **Advanced**.
2. Wähle **Add Missing Unique IDs**.
3. Prüfe die Anzahl im Bestätigungsdialog.
4. Bestätige die gesicherte Ergänzung.
5. Speichere die Map und erstelle vor einem Savegame-Import einen neuen Spielstand.

Doppelte oder mehrdeutige IDs werden nicht durch das blosse Ergänzen fehlender IDs behoben.

## Panellücken prüfen

**Daten prüfen** untersucht normale Zäune und Stallzäune anhand ihrer Zaunvariante. Suche im GE-Log nach `FENCE_PANEL_GAP`. Die Meldung nennt Objekt, Segmentnummer, Länge und Abweichung. Eine nicht auflösbare Zaunbeschreibung wird als `FENCE_PANEL_UNRESOLVED` gemeldet.

Beim ersten Panel toleriert LS25 bis zu 10 mm unter der tatsächlichen Mindestlänge der Variante. Das Toolkit zeigt dann ein vollständiges Panel und schlägt keine Korrektur vor. Bei weiteren Panels gilt die volle Mindestlänge. Schon ein Bruchteil eines Millimeters kann dort entscheiden, ob LS25 das Panel erzeugt.

Prüfe die vorgeschlagenen Punkte vor dem Bestätigen. **Nein** lässt die XML unverändert. **Ja** erstellt eine Sicherung, schreibt die Korrekturen gemeinsam und aktualisiert geladene Vorschauen. Tore und feste Stallanker werden dafür nicht verschoben. Prüfe nach einer Reparatur erneut, besonders wenn zuvor IDs, Preplaced-Objekte oder Stallanker zu korrigieren waren. Bleibt eine Lücke bestehen, bearbeite den Zaunpunkt manuell.

## Stallzaun-Anker korrigieren

Für einen Stall mit `husbandryFence` vergleicht **Validate Data** den ersten XML-Startpunkt und den letzten XML-Endpunkt mit den äusseren, in der Stall-XML konfigurierten Gebäudeankern. Abweichungen werden getrennt als `HUSBANDRY_FENCE_START_MISMATCH` und `HUSBANDRY_FENCE_END_MISMATCH` gemeldet.

Ohne Vorschau lädt das Toolkit das Stallmodell kurz für die Messung. Bei mehr als 50 cm horizontaler Abweichung an einem der beiden Endpunkte oder einer Unterbrechung im anpassbaren Zaun bleibt der gesamte Stall von der automatischen Ankerkorrektur ausgeschlossen. Prüfe die gemeldeten Punkte manuell. Horizontale Abstände über 10 mm zwischen aufeinanderfolgenden Segmenten im anpassbaren Schlussabschnitt erscheinen mit beiden Segmentnummern im Log. Reine Start- und Endstücke haben eine eigene Meldung.

Bei Panellängen unter 1 mm Differenz zeigt das Log die Änderung in Millimetern. Auf den drei Standardkarten ohne eigene Modbeschreibung entfällt der Abgleich mit der modDesc.xml.

Vor der Bestätigung zeigt der Dialog jeden betroffenen Stall einmal mit Nummer und Name aus der Objektliste. Bei langen Listen verweist er für die übrigen Ställe auf das GE-Log. Dort steht pro Endpunkt der horizontale Abstand in Zentimetern. X und Z zeigen die Korrekturrichtung zum Gebäudeanker. Reine Höhenunterschiede am Stallanker erzeugen keine Warnung.

**Alles speichern** übernimmt die Geländehöhe für normale Zäune und Stallzäune, auch nach einer reinen Geländeänderung. Werden dabei zwei Zäune zusammengeführt, werden die Höhen der übrigen Zäune im selben Speichervorgang berücksichtigt. **Auswahl speichern** berücksichtigt beim gesamten Zaun oder Stall nur das gewählte Objekt. Bei Teiländerungen werden die gespeicherten Punkte angepasst. Ändert sich bei offenem Korrekturdialog das Modell, die Objektposition, die Rotation oder der Segmentverlauf in der XML, bricht die Korrektur ab. Lade die XML neu und wiederhole **Daten prüfen**. Der Höhenabgleich lässt X und Z unverändert. Ohne gültige Geländeprobe bleibt der bisherige Y-Wert erhalten. Die Karte selbst wird dabei nicht eingeebnet.

Bestätigst Du die Korrektur, erstellt das Toolkit ein Backup und ändert ausschliesslich die abweichenden äusseren Segmentseiten. Danach wird nur die betroffene Stallzaunvorschau neu aufgebaut. Sind noch Preview-Änderungen ungespeichert, bricht die Korrektur ab: Speichere sie zuerst oder verwirf sie mit **Reload XML Data** und starte **Validate Data** erneut.

## Dependencies aktualisieren

Mit **Update Dependencies** gleicht das Toolkit die in `placeables.xml` und der benachbarten `vehicles.xml` verwendeten externen Mods mit der `modDesc.xml` ab.

Es ergänzt fehlende Abhängigkeiten und entfernt Duplikate sowie die eigene Map-Mod-ID. Unbekannte bestehende Einträge bleiben konservativ erhalten. Eine Dependency wird nach dem Löschen eines Mod-Placeables nur entfernt, wenn weder ein anderes Placeable noch ein Fahrzeug sie benötigt.

## Nach einer Reparatur

1. Speichere die Map, falls der Scenegraph geändert wurde.
2. Führe **Reload XML Data** aus.
3. Starte **Validate Data** erneut.
4. Prüfe, ob die ursprüngliche Meldung verschwunden ist und keine neue Inkonsistenz entstanden ist.
5. Kontrolliere XML, `modDesc.xml` und Map-I3D mit Git.
