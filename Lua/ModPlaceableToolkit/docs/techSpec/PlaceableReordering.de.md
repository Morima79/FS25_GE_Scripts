# T98 – Placeables und Kommentar-Knoten umsortieren

**28.12.2026 · In GE 10.0.14 und FS25 1.26.0.0 abgenommen.** Der [Gruppeneditor aus T97](PlaceableGroupEditing.de.md) verändert Abschnittsgrenzen. T98 verschiebt im Entwurf jeweils ein vollständiges Placeable oder einen freien Kommentar innerhalb eines Abschnitts oder zwischen Gruppen. Die übrigen Objekte behalten ihre relative Reihenfolge und ihre Gruppenzugehörigkeit. Position, Rotation und Scenegraph-Hierarchie bleiben unverändert.

## Bedienung

Der [Gruppendialog](../user/UserInterface.md#placeables-und-kommentare-umsortieren) bietet die Aktion «Reihenfolge». Die Vorschau bleibt die einzige Liste. Sie zeigt alle Quellen in XML-Reihenfolge mit bisheriger und neuer Zeilenposition, Objektname oder Kommentarvorschau und Abschnitt. Ein ausgewähltes Placeable im Baum bestimmt die Startzeile. Bei einem Zaun ist das ganze Placeable die Einheit. Mehrfachauswahl, Unterelemente als eigene Zeilen und das Verschieben ganzer Gruppen sind für den ersten Schritt ausgeklammert.

| Bedienelement | Wirkung auf die markierte Zeile |
|---|---|
| Nach oben / Nach unten | Mit der vorigen oder nächsten beweglichen Zeile im selben zusammenhängenden Abschnitt tauschen. An der Grenze ist die jeweilige Taste deaktiviert. |
| An den Anfang / Ans Ende | An die erste oder letzte Stelle desselben Abschnitts setzen. Ohne Gruppen gilt die gesamte Liste. |
| Zielgruppe + Verschieben | Am Ende des gewählten Abschnitts einfügen. Anschliessend mit den Pfeilen fein positionieren. Den eigenen Abschnitt als Ziel sperren. |
| Zurücksetzen / Abbrechen | Ausgangsfolge wiederherstellen bzw. den Entwurf verwerfen. |
| Übernehmen | Alle Schritte nach gemeinsamer Vorschau mit einem Backup speichern. Bei unveränderter Reihenfolge deaktiviert. |

Ziele aus den Marken ableiten, damit auch leere Gruppen erreichbar sind. Gleiche Namen mit laufender Nummer und Bereich unterscheiden. «Ohne Gruppe» bezeichnet einen konkreten freien Abschnitt vor der ersten Marke oder nach einer Endmarke, auch wenn er noch leer ist. Mehrere freie Abschnitte getrennt anbieten. Keine Marken automatisch erzeugen oder löschen. Eine leer gewordene Gruppe bleibt als Ziel erhalten.

Beispiel mit zwei Gruppen namens Hof und einem freien Bereich, wobei die Buchstaben Objekte bezeichnen.

| Schritt | Hof (1) | West | Hof (2) | Ohne Gruppe |
|---|---|---|---|---|
| Ausgangslage | A, B | C | D | E |
| A nach unten | B, A | C | D | E |
| A nach Hof (2) | B | C | D, A | E |
| A nach oben | B | C | A, D | E |

Nach jedem Schritt die bewegte Zeile sichtbar und markiert halten. Geänderte Zeilen mit bisheriger und neuer Position sowie Abschnitt ausweisen. Bei einem Wechsel zur Bearbeitung der Grenzen einen offenen Entwurf zuerst übernehmen oder bewusst verwerfen. T97-Bereichsfelder dürfen keine veralteten Indizes verwenden.

## Kommentar-Knoten

Als eigenständige Zeile zählt jeder normale XML-Kommentar direkt unter `<placeables>`. Das gilt auch vor dem ersten und nach dem letzten Objekt, bei mehreren Kommentaren hintereinander und auf Karten ohne Gruppen. Die bestehende Erkennung für `<!-- g:Name -->` und `<!-- g: -->` hat Vorrang. Diese Marken steuern den Abschnitt. Kommentare innerhalb eines Placeables reisen mit dessen XML-Block. Kommentare ausserhalb der Wurzel bleiben unberührt.

**Objektbaum.** «Kommentare» ist pro Karte unabhängig von «XML-Gruppen» wählbar und zunächst ausgeschaltet. Eine Zeile mit dem Präfix «Kommentar» und einer gekürzten einzeiligen Vorschau anzeigen. Der vollständige Text bleibt im Modell erhalten und ist bei Auswahl lesbar. Die Auswahl öffnet keine Objektdetails, erzeugt keinen Scenegraph-Knoten und erlaubt keine Placeable-Aktionen. Beim Ausblenden einer ausgewählten Kommentarzeile die Auswahl aufheben.

Kommentare haben keine Quelle. Bei eingeschalteter Anzeige bleiben sie auch unter einem Quellenfilter sichtbar, einschliesslich Abschnitten mit ausschliesslich Kommentaren. Bei ausgeblendeten Gruppen stehen sie auf der obersten Ebene. Die Zusammenfassung nach Scenegraph-Eltern kann die Reihenfolge im Baum verdecken. Kommentare bleiben auf Abschnittsebene und werden keinem Elternobjekt zugeschrieben. Für das Verschieben gilt die vollständige XML-Folge im Dialog.

**Gruppendialog.** Im Modus «Reihenfolge» alle Kommentarzeilen unabhängig von der Baumoption darstellen. Eine im Baum gewählte Kommentarzeile im Dialog vorauswählen. Pfeile, Anfang, Ende und Zielgruppe bewegen genau eine Zeile. Ein Kommentar ist keinem benachbarten Placeable fest zugeordnet. Die Bereichsauswahl aus T97 zählt weiterhin nur Placeables. [T99](PlaceableCommentEditing.de.md) ergänzt die Bearbeitung von Kommentartexten.

| Schritt | Hof | West | Placeable-Indizes |
|---|---|---|---|
| Ausgangslage | A, «Hinweis», B | C | A = 0, B = 1, C = 2 |
| «Hinweis» nach oben | «Hinweis», A, B | C | unverändert |
| «Hinweis» nach West | A, B | C, «Hinweis» | unverändert |
| C nach unten | A, B | «Hinweis», C | unverändert |

**Gemeinsames Modell.** Auch Dateien ohne `g:` durchlaufen den Scanner. Der Scanner liefert eine geordnete Folge aus Marken, vollständigen Placeables und freien Kommentaren mit ihren Textgrenzen. Marken bleiben fest. Den Abschnitt aus der jeweils aktiven Marke ableiten, auch wenn mehrere Marken und Kommentare denselben Placeable-Index teilen. Eine Gruppierung allein nach der Anzahl vorangehender Placeables würde diese Fälle verwechseln.

Die Vorschau verwendet für jeden beweglichen Eintrag den Typ und seine ursprüngliche laufende Nummer innerhalb dieses Typs. Damit bleiben gleiche Kommentartexte unterscheidbar. Die XML-Indizes der Placeables ergeben sich ausschliesslich aus deren Teilfolge. Bei reinen Kommentarverschiebungen müssen alle Placeable-Snapshots, Indizes und Gruppenzugehörigkeiten unverändert bleiben. Nach erfolgreichem Speichern die Kommentar-Auswahl anhand der geprüften Zielposition wiederherstellen. Bei bytegleichem Ergebnis entfällt das Schreiben.

## Machbarkeitsprüfung

Die [GE-Probe](PlaceableReorderProbe.lua) ist ein isolierter Versuch für die vier Leerzeichen des GE-Formats. Sie wird vom Toolkit nicht geladen. In GE 10.0.14 mit geladenen Toolkit-Modulen die Datei über `source` laden. Nur Kopien und ein vorhandenes separates Arbeitsverzeichnis verwenden. Jeder Aufruf liefert den Pfad einer neuen `candidate.xml`. Die folgenden Variablen stehen für Verzeichnis und Dateipfade.

```lua
local first = probePlaceableReorder(work, mapCopy, count - 1, 0)
local back = probePlaceableReorder(work, first, 0)

local within = probePlaceableReorder(work, fixture, 1, 0)
local cross = probePlaceableReorder(work, within, 1, nil, 4)
local empty = probePlaceableReorder(work, cross, 1, nil, 4)
local outside = probePlaceableReorder(work, cross, 3)
```

Objektindizes beginnen bei 0. Das Ziel liegt unmittelbar vor dem angegebenen Objekt oder der ab 1 gezählten Marke, sonst vor dem schliessenden Wurzel-Tag. Das Dateiende ist nur bei geschlossener Gruppe ein freies Ziel. Die Probe prüft den erneuten GE-Import, die Folge der Blöcke und Marken sowie die XML-Snapshots je Eintrag. Sie verwendet die GE-Serialisierung. Ob diese dem Original entspricht, muss separat byteweise geprüft werden.

- Vier Kartenkopien ohne Gruppen mit 70, 44, 162 und 112 Einträgen. Auf zwei Kopien fehlten 32 bzw. 11 IDs. Jeweils das letzte Objekt vor das erste und wieder zurück versetzt. Alle vier Zwischenstände entsprachen unabhängig berechneten Byteverschiebungen. Alle vier Rückläufe waren bytegleich mit dem jeweiligen Original.
- Normalisierte Lernkarte gemäss Beispiel. A ist ein Zaun mit drei Segmenten einschliesslich Tor und internem Kommentar, B bis E sind Brunnen. Ein fremder Kommentar steht vor West. Die vier Marken sind Hof Süd, West, Hof Süd und die Endmarke. Nach dem Gruppenwechsel getrennt C nach Hof Süd (2) und A in den freien Bereich verschoben. Alle vier Ergebnisse entsprachen den erwarteten Bytes. Der interne Kommentar wanderte mit, der fremde blieb zwischen den Abschnitten.
- Im laufenden GE den Zaun mit eindeutiger ID ausgewählt und über `reloadFromUI` die Datei `cross` geladen. Fünf Vorschauen entfernt, fünf fehlerfrei aufgebaut. Baum und Toolkit wechselten von `placeable:0` zu `placeable:3`. Der Vorschauknoten trug weiterhin die Zaun-ID und der erste Brunnen belegte Index 0.

Die zwölf Dateiversuche belegen die Verschiebung auf diesen Kopien. Sie prüfen weder das gezielte Verschieben von Kommentaren noch einen produktiven Schreibvorgang noch die Auswahl bei fehlenden IDs oder die Ladereihenfolge im Spiel.

### Kommentarversuche im GE

Am 28.12.2026 in GE 10.0.14 mit der [gemeinsamen Probe](PlaceableReorderProbe.lua) geprüft. Sie liest die Bereiche über `MPTPlaceableGroups.read`. Nur für den Versuch wird der Block einschliesslich GE-Einrückung und Zeilenende in eine neue Datei kopiert. Ein Kommentar wird über seine ab 1 gezählte Nummer angesprochen. Das optionale Ziel ist der Schlüssel des Knotens, vor dem eingefügt wird. Die Schlüssel beziehen sich immer auf die aktuelle Quelldatei.

```lua
local moved = probeCommentReorder(work, mapCopy, 1)
local inGroup = probeCommentReorder(work, fixtureWithComments, 1, "marker:3")
local beforeFirst = probeCommentReorder(work, fixtureWithComments, 6, "placeable:0")
```

- Vier Kartenkopien mit zusammen 388 Placeables und 56 direkten Kommentaren ohne Gruppenmarken. Jeweils den ersten Kommentar ans Ende und an seinen alten Platz zurück verschoben. Die vier Rückläufe waren bytegleich mit den Originalen. Auch die acht Placeable-Versuche auf diesen Karten bestanden mit dem gemeinsamen Scanner.
- Erweiterte Lernkarte mit fünf Placeables, fünf Marken und sieben freien Kommentaren. Die Kommentare stehen der Reihe nach vor der ersten Gruppe, vor dem Zaun, zweimal hinter dem ersten Brunnen, in einem Abschnitt ohne Placeable, vor der Endmarke und am Dateiende. Der zweite und vierte Text sind gleich, der sechste ist mehrzeilig mit Umlaut und `&`. Ein weiterer Kommentar liegt im Zaun.
- Sechs Varianten auf dieser Karte. Den vierten Kommentar vor den zweiten, den ersten in den Abschnitt ohne Placeable, den mehrzeiligen vor den Zaun, den zweiten ans Ende und den letzten an den Anfang versetzt. Im gemischten Fall zuerst den ersten Brunnen vor den Zaun und danach den dritten Kommentar vor das Placeable mit Index 3 gesetzt.
- Alle 14 Kommentarergebnisse stimmten byteweise mit unabhängig über Expat ermittelten Verschiebungen überein. Die Probe prüfte beim erneuten GE-Import zusätzlich die Blockfolge, die XML-Snapshots und die unveränderten Abschnittsgrenzen. Vier Cache-Ladevorgänge bestätigten die Zuordnung von Kommentaren, Placeable-Schlüsseln und Gruppen beim Dateiwechsel. GE-Tests insgesamt 89 bestanden, 0 fehlgeschlagen, 0 übersprungen.

Die Probe schreibt ausschliesslich neue Kandidaten. Die nachfolgenden Tests verwenden den gemeinsamen Schreibweg.

## Sortiermodell und Schreibweg

### Schnittstelle für den Dialog

`MPTPlaceableGroups.beginEdit(toolkit, "order")` öffnet einen Entwurf auf der geprüften Kartendatei. Ohne Modus bleibt der T97-Gruppeneditor aktiv. Beide Wege verwenden dieselbe Dateiprüfung, temporäre Datei, Backup- und Wiederherstellungslogik.

| Aufruf | Ergebnis |
|---|---|
| `draft:preview()` | Kopien der Zeilen, Abschnitte, Zuordnung alter zu neuer Placeable-Index und Änderungsstatus |
| `draft:move(key, action)` | Neue Vorschau nach `up`, `down`, `first` oder `last` im aktuellen Abschnitt |
| `draft:move(key, "section", ordinal)` | Einfügen am Ende des Zielabschnitts, auch wenn er leer ist |
| `draft:reset()` | Ursprüngliche Folge ohne Dateiänderung |
| `draft:save()` | Erfolg und Ergebnis oder Fehlergrund. Einen erfolgreichen Entwurf schliessen. |

Die Zeilenpositionen zählen ab 1 und schliessen freie Kommentare ein. Placeable-Indizes zählen ab 0. Abschnitt 0 liegt vor der ersten Marke, jeder weitere beginnt an der entsprechenden Marke, auch an einer Endmarke. Die Zeile behält ihren ursprünglichen `key` über mehrere Schritte. `targetKey` bezeichnet den Schlüssel nach erneutem Einlesen. Zur Darstellung dienen `originalPosition`, `position`, `originalSection`, `section`, `originalIndex`, `index` und `text`. Ein ungültiger Schritt liefert keinen neuen Entwurf und lässt die bisherige Folge stehen.

### Schutz und Wiederherstellung

- Das Modell akzeptiert ausschliesslich einzelne Verschiebungen seiner privaten Knoten. Es ersetzt in den vorhandenen XML-Bereichen jeweils den vollständigen Block. Zusätzlicher Inhalt zwischen erkannten Knoten sperrt das Umsortieren. Gleiche Namen, IDs und Texte dienen nie als Schlüssel.
- Jeder Schritt prüft die Zielreihenfolge und die Zuordnung gemeinsamer Scenegraph-Eltern mit den neuen Indizes. Die Änderung bleibt bis zum Speichern im Speicher. Bytegleiche Folgen erzeugen weder Backup noch Schreibzugriff auf die Karte.
- Vor dem Schreiben müssen Ladezustand, ausstehende Änderungen, Cache, Dateipfad und ursprüngliche Datei passen. Die gemeinsame Transaktion überprüft den Kandidaten vor dem Backup und die geschriebene Datei danach. Für T98 gelten die geplante Blockfolge und die ursprünglichen XML-Snapshots je Objekt. Für T97 gilt weiterhin der gesamte bisherige Snapshot. Normale Schreibvorgänge behalten ihre Grenzprüfung.
- Nach dem Backup werden Sicherung, Kandidat und Quelle erneut geprüft. Eine bekannte fehlerhafte Übernahme wird aus der geprüften Sicherung zurückgesetzt. Unbekannte fremde Dateistände werden nie durch eine automatische Rücksicherung ersetzt.
- Bei unveränderten Placeable-Indizes werden nur die geprüften Gruppen und Knoten aktualisiert. Bei geänderten Indizes lädt das Toolkit Cache und Vorschauen neu und stellt die Auswahl über die Schlüsselzuordnung wieder her. Eine doppelte ID darf den Laufzeitschlüssel eines anderen Vorschauknotens nicht ersetzen.
- Ein gescheiterter Neuaufbau nach einer erfolgreichen Speicherung liefert `true` mit `reloadError`. Der Dialog muss diesen Hinweis anzeigen. Weitere XML-Transaktionen sind bis zum erfolgreichen Neuladen gesperrt. Die Änderung darf nicht erneut angewendet werden.

### Prüfung des Schreibwegs

Vier isolierte Kartenkopien mit insgesamt 388 Placeables. Pro Datei das letzte Objekt an den Anfang und zurück verschoben, danach den ersten Kommentar ans Ende gesetzt. Die zwölf Übernahmen erzeugten je ein Backup. Ein unabhängiger Vergleich über Expat bestätigte die erwarteten Bytes und die Rückläufe. Diese Läufe verwendeten den Cache ohne Vorschauaufbau.

In der geladenen Lernkarte den Zaun aus dem ersten in den zweiten gleichnamigen Abschnitt verschoben und im selben Entwurf den mehrzeiligen Kommentar an den Anfang eines anderen Abschnitts gesetzt. Die Datei entsprach der unabhängigen Byteprüfung. Die Auswahl wechselte von Index 0 auf 3 und blieb am Zaun. Eine zweite Kopie zeigte eine falsche Zuordnung bei doppelter ID. Nach Korrektur blieben die ausgewählten Brunnen ohne ID von 1 auf 4 und mit doppelter ID von 1 auf 0 anhand ihrer Position identifizierbar.

## Abschlussprüfung

In der [GE-Abnahme](ManualTestChecklist.md#t98--reihenfolge-und-gruppenwechsel) blieb die Auswahl in UIList beim Sprung ans Ende ausserhalb des sichtbaren Bereichs. Beide Vorschauen verwenden deshalb einen flachen UITree mit gemeinsamer Zeilenzuordnung. Die Überschrift zählt nicht als Eintrag.

Für den Spielvergleich dienten zwei Kopien der Lernkarte mit der ursprünglichen und der im GE umsortierten XML. FS25 speicherte den Zaun zunächst an Position 1, nach dem Umsortieren an Position 3 hinter den ersten beiden Brunnen. Beide Folgen blieben nach dem Neuladen stabil. Der Vergleich der vollständigen Elemente nach uniqueId ergab in allen vier Spielständen dieselben Daten. Wie bei T96 erhielt der Zaun in beiden Karrieren farmId 0, die vier Brunnen farmId 1. Beide Karten-XML blieben bytegleich zum jeweiligen Start.

Ein temporäres Testskript betätigte das Tor per Animation und protokollierte beide Flügel. Beim ersten Start war das Tor teilweise offen. Die anfängliche Prüfung auf Rückkehr zur Startstellung meldete deshalb trotz vollständigem Schliessen einen Fehler. Die korrigierte Prüfung verglich die Endstellungen direkt. In beiden neu geladenen Karrieren öffneten die Flügel bis −1,5708 und +1,5708 Radiant und schlossen bis 0. Die Folge SEGMENT, GATE_4m, SEGMENT blieb erhalten. Im Spielprotokoll gab es keine Fehler und nur die Multiplayer-Hinweise zu den entpackten Testkarten.
