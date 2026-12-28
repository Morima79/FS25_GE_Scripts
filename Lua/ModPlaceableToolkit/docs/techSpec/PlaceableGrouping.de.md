# T96 – Placeables im Objektbaum gruppieren

**Stand 28.12.2026 · Lesepfad und Baum in GE 10.0.14 umgesetzt und geprüft.** Die Anzeige ist pro Karte optional. Die lesende Darstellung ist in GE und FS25 abgenommen. Der [Gruppeneditor aus T97](PlaceableGroupEditing.de.md) ist separat abgenommen.

## Ziel und Grenzen

Auf grossen Karten sollen zusammenhängende Abschnitte der `placeables.xml` im Baum auf- und zugeklappt werden können. Die Datei legt die Reihenfolge fest. Eine Gruppe ist eine Ansicht auf Einträge und erzeugt keinen Scenegraph-Knoten. Das Aufklappen, Filtern und Auswählen darf weder in der Karte noch in der XML Änderungen auslösen.

Die [Aufgabenliste](Tasks.md#t96--placeable-gruppierung) enthält die nächsten Schritte. Die [technische Spezifikation](TechnicalSpecification.md) beschreibt das heutige Verhalten.

## Versuch und Ergebnis

Der Versuch lief auf isolierten Dateien. Die Ausgangsdatei enthielt vier Placeables in der Reihenfolge `a b c d`, einen normalen Kommentar vor `a`, Gruppenmarken vor `b` und `d`, einen verschachtelten Kommentar in `b` und einen Schlusskommentar. Nach jedem Schreibversuch wurden die Dateien erneut geladen und die Reihenfolge mit einem unabhängigen XML-Parser kontrolliert.

| Versuch | Beobachtung | Konsequenz |
|---|---|---|
| Direkte Kinder über `getXMLNumOfChildren` und `getXMLElementName` lesen | Vier Elemente namens `placeable`, keine Kommentare | Der bisherige Elementdurchlauf allein genügt nicht. |
| `saveXMLFileToMemory` und `loadXMLFileFromMemory` | Die Ausgabe enthielt Gruppenmarken, Umlaute und verschachtelte Kommentare. Erneute Serialisierung war im Versuch identisch. | Die normalisierte GE-Ausgabe kann als zweite Sicht auf denselben offenen XML-Handle dienen. |
| Attribut ändern, über `saveXMLFile` und `XMLFile:save()` speichern | Kommentare und Bezug zu den Elementen blieben erhalten. GE änderte unter anderem Leerraum und Einrückung. | Erhalt des Inhalts prüfen. Bytegleichheit mit der ursprünglich formatierten Datei ist nicht belegt. |
| `addXMLComment` auf `placeables` bzw. `placeables.placeable(2)` | Der Kommentar erschien am Ende der Wurzel bzw. **in** `c`. | Damit lässt sich keine Marke direkt **vor** dem bestehenden Element `c` setzen. |
| Neues Element `e` anhängen | Ohne Abschluss folgte es auf die noch aktive Gruppe von `d`. Eine vor dem Anhängen gesetzte Abschlussmarke trennte es ab. | Offene Gruppen am Dateiende sind für das Anhängen unsicher. |
| Erstes oder einziges Mitglied löschen | Nach Entfernen von `b` blieb `c` in der Gruppe. Nach Entfernen von `d` blieb deren Marke stehen. | Leere Abschnitte müssen ohne automatische Bereinigung lesbar sein. |
| Nur den Namen «Hof Süd» in «Hof West» ändern | `MPTXmlTransaction.readPlaceablesState` lieferte denselben Snapshot. `openVerifiedXml` akzeptierte die umbenannte Datei. | Vor Gruppenänderungen den Kommentarzustand separat mitprüfen. |
| Marke vor `c` in einer Kopie der GE-Ausgabe einfügen | Die Teilung gelang. Der bisherige Element-Snapshot blieb gleich. Teilung, leere Gruppe und Anhängen nach Abschluss überstanden jeweils das Schreiben in eine neue Testdatei, Laden, Speichern und Wiederladen. | Ein gesondert geprüfter Schreibweg ist denkbar. T97 dokumentiert den anschliessend implementierten Schreibweg und die FS25-Gegenprobe. |

### Reproduzierbare Probe

Nach dem Laden der Toolkit-Module [PlaceableGroupingProbe.lua](PlaceableGroupingProbe.lua) in der GE-Konsole per `source` mit absolutem Skriptpfad laden. Die Probe verwendet den produktiven Leser und ausschliesslich XML im Speicher. Bei Erfolg erscheint `[T96] PASS`. Sie prüft Teilung, erneutes Laden, Anhängen, eine leere Gruppe und den fehlenden Abschluss.

Die ergänzenden Datei- und Konfliktversuche aus der Tabelle liefen separat. Zur Wiederholung ausschliesslich Wegwerfkopien verwenden. Für die Konfliktprobe den Snapshot vor der Umbenennung erfassen und gegen die umbenannte Kopie prüfen. Für den Dateiversuch die normalisierte Zeichenfolge in eine neue Testdatei schreiben, mit `XMLFile.load` öffnen, speichern, schliessen und erneut vergleichen. Das ist kein freigegebener Schreibweg für die Karten-XML.

## Format

```xml
<placeables version="2">
    <!-- g:Hof Süd -->
    <placeable uniqueId="b" filename="b.xml"/>
    <!-- g:West -->
    <placeable uniqueId="c" filename="c.xml"/>
    <!-- g: -->
    <placeable uniqueId="d" filename="d.xml"/>
</placeables>
```

Das Beispiel zeigt nur die Struktur. Die Dateinamen sind Platzhalter.

- Nur direkte Kommentare unter `placeables` mit dem Präfix `g:` zählen. Eine neue Marke beendet den vorigen Abschnitt. `<!-- g: -->` beendet die Gruppierung. Vor der ersten und nach der Abschlussmarke bleiben Einträge ungruppiert.
- Namen sind einzeilig und werden aussen getrimmt. Namen sind Benutzerdaten und werden nicht übersetzt. Gleichnamige Abschnitte bleiben getrennt. Keine Verschachtelung und keine Sortierung nach Namen.
- Eine fehlende Abschlussmarke, nicht unterstützte XML-Konstrukte oder widersprüchliche Elementzahlen führen für die ganze Datei zur bisherigen Ansicht mit Hinweis. Leere Gruppen bleiben in der Datei und werden im Baum ausgeblendet.
- Die Anzeige ist standardmässig ausgeschaltet, da fremde Karten das Präfix bereits anders verwenden könnten.

## Umsetzung in Etappen

### 1. Lesepfad

`MPTPlaceablesCache.load` ruft `MPTPlaceableGroups.read` für den Karten-Cache einmal vor dem Schliessen des Handles auf. Der Leser wertet die GE-Serialisierung aus und prüft die Anzahl der direkten Placeables gegen den Cache. Erst danach gibt er die Zuordnungen nach nullbasiertem XML-Index frei. Filter und Auswahl verwenden diese Tabelle. Auch bei ausgeschalteter Anzeige wird beim Laden geprüft, ob Gruppen verfügbar sind.

Bei 10 000 synthetischen Einträgen kostete der Leser einschliesslich Serialisierung in drei Durchläufen 18–21 ms mit 200 Abschnitten und 5–6 ms ohne Marken. Die Differenz des Lua-Speichers im ersten Durchlauf betrug rund 1210 bzw. 897 KiB. Die Speicherbereinigung beeinflusst die Differenzen. Das sind weder Spitzenwerte noch Zeiten für den gesamten Kartenaufbau.

### 2. Baum und GE-Prüfung

`MPTUI` prüft gemeinsame Scenegraph-Eltern vor dem Filtern. Liegen Geschwister in verschiedenen Abschnitten oder teils ausserhalb, bleibt der bisherige Baum für die ganze Datei erhalten. Der Hinweis verweist über die GE-Konsole auf den Grund. Andernfalls erscheint jeder Elternknoten einmal unter seinem Abschnitt. Name und laufendes Vorkommen identifizieren die Aufklappzustände innerhalb der Sitzung. Bei Umbenennung oder neu eingefügten gleichnamigen Abschnitten kann die Zuordnung wechseln.

- GE 10.0.14, Deutsch und Englisch, jeweils 86 Tests bestanden. Dazu gehören ungültige Markierungen, doppelte und fehlende IDs, gemeinsame und aufgeteilte Scenegraph-Eltern mit Testknoten sowie die Auswahl von Zaununterelementen. Die separate XML-Probe bestand ebenfalls.
- Isolierte Karte bei 100 % mit fünf Objekten und drei Abschnitten. Zwei Abschnitte «Hof Süd» blieben getrennt. «Zäune» zeigte ein Objekt in einem Abschnitt. Der Schalter blieb nach Neustart gesetzt. Externe Auswahl eines ausgefilterten Brunnens wechselte auf «Alle». Der Entwurf am ersten Brunnen blieb erhalten. Die Prüfsumme der Karten-XML blieb gleich.
- [Abnahme mit echten Preplaced-Objekten und FS25-Gegenprobe](ManualTestChecklist.md#t96--lesende-gruppendarstellung) bestanden. FS25 übernimmt die Gruppenkommentare nicht in die Spielstand-XML. Die Zuordnung bleibt in der Karten-XML erhalten.

### 3. Schreibfreigabe separat entscheiden

Die [Machbarkeitsprüfung für T97](PlaceableGroupEditing.de.md) dokumentiert die Schreibversuche und die Grenzen der GE-Serialisierung.

Die folgenden Anforderungen aus T96 wurden in der [Integrationsprüfung von T97](PlaceableGroupEditing.de.md#integrationsprüfung) überprüft.

- Nur die beabsichtigten Markierungen ändern. Reihenfolge, fremde Kommentare, unbekannte Attribute, Unterelemente und Nutzdaten erhalten. XML-Indizes und technische Identitäten bleiben stabil. Die Zuordnung räumlich getrennter Einträge zu einer gemeinsamen Gruppe ist mit dem Abschnittsmodell nicht vorgesehen.
- In `MPTXmlTransaction.execute` die vorhandenen Schritte für Backup, erneute Prüfung, Schreiben, Verifikation und Wiederherstellung weiterverwenden. Den bisherigen Elementvergleich um einen unabhängigen Vergleich von Kommentarinhalt und Position ergänzen. Bei externer Umbenennung oder Verschiebung vor dem Schreiben abbrechen. Einen Verifikationsfehler mit Wiederherstellung nachstellen.
- Alle Pfade prüfen, die Elemente anfügen, entfernen oder neu aufbauen. Dazu gehören `MPTPlaceableCreator`, `MPTSavegameImporter`, `MPTFenceGateEditor` und die Sammeltransaktionen einschliesslich Zaun-Merge. Beim Zusammenführen über Gruppengrenzen muss vorab feststehen, welcher Eintrag erhalten bleibt.
- Falls ein verlustfreier Schreibweg nicht nachweisbar ist, bleibt die Gruppierung lesend. Eine separate Zuordnungsdatei wäre eine eigene Entscheidung mit zusätzlichen Regeln für fehlende und doppelte IDs.
