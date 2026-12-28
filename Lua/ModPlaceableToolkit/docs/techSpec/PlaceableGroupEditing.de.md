# T97 – Placeable-Gruppen bearbeiten

**Stand 28.12.2026.** Der interne Schreibweg ist für bytegleich reproduzierbare Karten-XML umgesetzt und geprüft. Der [Gruppeneditor mit Vorschau](../user/UserInterface.md#gruppen-bearbeiten) ist integriert. Die [lesende Ansicht aus T96](PlaceableGrouping.de.md#format) bleibt unverändert.

## Bedienung und Umfang

«Gruppen…» neben dem Quellenfilter und «Gruppen bearbeiten» im Reiter «Erweitert» öffnen denselben vergrösserbaren Dialog. Die Lua-Bindings von GE 10.0.14 bieten für `UITree` Ereignisse für Auswahl und Aufklappzustand. Für Rechtsklick oder Drag & Drop fehlt ein entsprechender Callback. «Als Anfang» und «Als Ende» verwenden den Index der markierten Vorschauzeile.

Die Vorschau zeigt alle Einträge in XML-Reihenfolge mit Index, Objektname und bisherigem Abschnitt. Die Liste und die beiden Bereichsfelder verzichten auf die technische ID. Das Kartenprofil speichert Position und Grösse in `groupWindow` unabhängig vom Hauptfenster. GE passt modale Fenster beim Öffnen dem Inhalt an. Deshalb zieht das Toolkit den gemessenen Fensterrahmen und die Innenabstände von der gespeicherten Aussengrösse ab.

Bei einer Karte ohne Marken ist nur «Erstellen» verfügbar. Ein Gruppen- oder Objektknoten bestimmt die Vorauswahl. Sichtbare Baumzeilen eignen sich wegen Quellenfilter, Scenegraph-Eltern und Zaununterelementen nicht als Bereichsgrenzen.

| Aktion | Gewünschte Wirkung |
|---|---|
| Erstellen | Ersten und letzten Eintrag eines zusammenhängenden freien Bereichs wählen. Vor dem ersten Eintrag beginnen, hinter dem letzten zum vorherigen Zustand zurückkehren. |
| Umbenennen | Nur die gewählte Startmarke ändern. Gleichnamige Abschnitte bleiben unabhängig. |
| Teilen | Vor einem Mitglied ab dem zweiten eine neue Startmarke setzen. Der bisherige Abschluss bleibt gültig. |
| Grenzen verschieben | Anfang oder Ende versetzen. Die Vorschau nennt alle Ein- und Austritte. Überlappungen ablehnen, bis der Nachbarbereich ausdrücklich angepasst wird. |
| Auflösen | Nur die Gruppierung des Abschnitts entfernen. Folgt er direkt auf eine andere Gruppe, dort eine Abschlussmarke erhalten oder einsetzen. Kein Objekt darf unbeabsichtigt in der vorigen Gruppe landen. |

Beispiel mit vier Objekten. Die Schreibweise `[A]` steht für `<!-- g:A -->`, `[/]` für `<!-- g: -->`. Aus `[A] a [B] b c [/] d` wird beim Auflösen von B `[A] a [/] b c d`. Beim Umbenennen von B in A bleiben zwei getrennte Startmarken stehen.

- Die erste Version verschiebt ausschliesslich Abschnittsgrenzen. Freies Umsortieren von Placeables, Verschachtelung, Sammeln verstreuter Objekte und Änderungen am Scenegraph liegen ausserhalb des Vorschlags.
- Namen aussen trimmen. Leere Eingaben, Zeilenumbrüche, unzulässige XML-Zeichen, `--` und einen Bindestrich am Namensende ablehnen. Keine Übersetzung von Namen. Leere bestehende Abschnitte ausserhalb des Eingriffs erhalten.
- Bei ungültigen Markierungen, unsicherer Dateidarstellung oder geteilten Preplaced-Geschwistern das Speichern sperren und die betroffenen Indizes nennen. Auch verdeckte Geschwister berücksichtigen. Keine stillschweigende Reparatur.
- Änderungen zunächst nur im Entwurf anzeigen. «Änderungen prüfen» zeigt betroffene Abschnitte und Mitglieder mit vorheriger und neuer Zuordnung. «Abbrechen» verwirft den Gruppenentwurf ohne Dateizugriff zum Schreiben. Offene Objekt-, Zaun- und Metadatenänderungen vor Beginn über die bestehenden Prüfungen klären. Bei offenen Änderungen bleibt der Einstieg gesperrt. Beim erneuten Öffnen wird die Datei frisch gelesen.
- Nach Erfolg nur den Gruppenstand aus der geprüften Datei aktualisieren, Auswahl und Filter erhalten, betroffene Aufklappzustände zuordnen. Im Fehlerfall den Entwurf für den Vergleich behalten, veraltete Änderungen nicht automatisch erneut anwenden. Texte zentral auf Deutsch und Englisch pflegen.

## Machbarkeitsnachweise

### Prüfung mit Kartenkopien

GE 10.0.14 konnte am 28.12.2026 alle fünf befüllten Dateien mit zusammen 768 Einträgen exakt reproduzieren. Für jede Datei wurde erst die GE-Ausgabe mit dem Ausgangsstand verglichen. Anschliessend wurde ausschliesslich in einer Arbeitskopie eine Gruppe über alle Objekte angelegt, von «Hof Süd» in «Nord & West» umbenannt und wieder aufgelöst. Ein unabhängiger Bytevergleich bestätigte nach Entfernen der beiden eingefügten Kommentarzeilen aus dem Zwischenstand sowie nach dem Auflösen jeweils die Originaldatei. Ein zweiter Schreibversuch mit dem alten Entwurf wurde abgewiesen.

| Eingabe | Placeables | Ergebnis |
|---|---:|---|
| Testkarte A | 112 | Bytegleich |
| Testkarte B | 380 | Bytegleich |
| Basisspiel AS | 70 | Bytegleich |
| Basisspiel EU | 44 | Bytegleich |
| Basisspiel US | 162 | Bytegleich |
| Leere Lernkarte | 0 | 66 Byte im Original, 70 Byte nach Serialisierung. Bearbeitung vor Backup gesperrt. |

Die Prüfung verwendete die echten XML-Dateien mit allen Einträgen, ohne deren vollständige Karten und Mod-Abhängigkeiten zu laden. Alle Geschwister lagen im selben Abschnitt. Die Prüfung einer absichtlichen Trennung am realen Scenegraph ist in der [T96-Abnahme](ManualTestChecklist.md#t96--lesende-gruppendarstellung) beschrieben.

Die [GE-Probe](PlaceableGroupWriteProbe.lua) nach den Toolkit-Modulen laden. `probePlaceableGroupWrites(parent, sourceFilename)` erwartet einen eigenen lokalen Testordner ausserhalb des Projekts und von OneDrive sowie den absoluten Pfad einer ungruppierten, befüllten XML-Datei. Sie legt einen neuen Unterordner an, verwendet den internen Schreibweg und belässt Ausgangskopie, Zwischenstand, Endstand und Backups zur unabhängigen Kontrolle. Nur den eigenen Testordner nach der Prüfung entfernen.

### Vorversuch an festen Beispieldaten

| Versuch | Beobachtung |
|---|---|
| Erstellen, umbenennen, teilen, Anfang verschieben, einzige Gruppe auflösen | Alle fünf Kandidaten wurden über `MPTXmlTransaction.execute` geschrieben und mit dem T96-Leser erneut geprüft. Ein unabhängiger DOM-Vergleich bestätigte Reihenfolge, Attribute, Textwerte, Zaunsegment, unbekannte Daten und Fremdkommentare einschliesslich der Kommentare ausserhalb der Wurzel. Reine Einrückung war vom Vergleich ausgenommen. |
| Nach dem Backup nur Name, Position einer Marke oder Fremdkommentar ändern | Der Elementvergleich blieb jeweils gleich. Der zusätzliche Vergleich der gesamten GE-Ausgabe in `revalidate` brach alle drei Versuche vor `write` ab. Die externen Dateien blieben bytegleich. |
| Nach erfolgreichem Schreiben absichtlich `verify` fehlschlagen lassen | Die produktive Wiederherstellung stellte das Original bytegleich wieder her. Alle neun Backups entsprachen dem Ausgangsdokument. |

Für diese frühen Versuche wurden feste Testdaten verwendet. Inzwischen verwenden die Kartenprobe und die Regression in `Lua/Testing/Test.lua` den gemeinsamen internen Schreibweg.

### Grenze der GE-Serialisierung

In getrennten Proben wurde aus `  a  b  ` der Text `a b` und aus `A&#10;B` der Text `A B`. Ein nur aus Leerzeichen bestehender Wert unter `xml:space="preserve"` verschwand. Bei gemischtem Inhalt kam vor einem Kind zusätzliche Einrückung hinzu. Eine Verarbeitungsanweisung im Element wies GE bereits beim Einlesen ab. Selbst zwei identische GE-Ausgaben garantieren daher keinen Erhalt der Originaldaten. Die Normalisierung kann Informationen bereits beim ersten Lesen verlieren.

**Entscheidung für GE.** Vor dem Bearbeiten schreibt das Toolkit die GE-Ausgabe separat und vergleicht sie mit der Quelle. Selbst reine Formatunterschiede sperren das Bearbeiten. Eine automatische Normalisierung findet nicht statt.

GE 10.0.14 lieferte nach dem Überschreiben einer Datei bei erneutem Aufruf von `getFileMD5(pfad, "")` die vorherige Prüfsumme. Deshalb erhält jedes Vergleichspaar einen neuen gemeinsamen zweiten Parameter. Die Referenzdatei entsteht aus dem erwarteten Text. So erbt sie auch bei schreibgeschützten Quellen kein Schreibschutzattribut. Die Prüfsumme dient der Erkennung unbeabsichtigter Änderungen. Die unabhängige Abnahme vergleicht die Bytes unmittelbar.

**Alternative für abweichende Dateien.** Ein unabhängiger Versuch im Arbeitsspeicher nutzte Expat mit `CurrentByteIndex` für direkte Start-, Kommentar- und Endereignisse. In einer UTF-8-Kopie mit 112 Placeables sowie acht Sonderfällen wurden Start und Abschluss vor dem ersten Eintrag und dem Wurzelende eingefügt. Nach erneutem Parsen und Entfernen genau dieser beiden Marken in umgekehrter Reihenfolge stimmten alle Bytes mit dem jeweiligen Original überein. Die Sonderfälle umfassten Leerraum, gemischten Inhalt, Zeichenreferenzen, `xml:space`, CDATA, verschachtelte Kommentare, Entitäten und Umlaute. Dies belegt das Verfahren ausserhalb von GE. Ein Zugriff auf unveränderte Bytes aus GE und die Integration eines externen Werkzeugs sind ungeklärt. Keine zusätzliche Laufzeitabhängigkeit einführen, bevor der Bedarf geklärt ist.

## Interner Schreibweg

1. **Abschnitte.** Der T96-Leser erfasst bei Bedarf zusätzlich die Position jeder direkten Marke, die Starts der Objekte und das Wurzelende. `MPTPlaceableGroups.checkParents` prüft für Ansicht und Entwurf alle Geschwister. Sind Scenegraph-Eltern unbekannt und liegen Preplaced-Objekte in unterschiedlichen Abschnitten, bleibt die Bearbeitung gesperrt.
2. **Entwurf.** `MPTPlaceableGroups.beginEdit(toolkit)` bindet den Entwurf an Datei und Ausgangsstand. `draft:save(edits)` verarbeitet Änderungen an konkreten Marken. `marker` ist die einsbasierte Nummer im ursprünglichen Dokument. `before` ist der nullbasierte XML-Index oder die Anzahl für das Ende. Ohne `marker` wird eine neue Marke eingefügt. Ein leerer Name erzeugt einen Abschluss. `remove = true` entfernt die angegebene Markenlinie. Beim Verschieben gehört die eingerückte Zeile einschliesslich Zeilenende zur Marke. Andere Zeichenfolgen werden direkt aus der geprüften Ausgabe übernommen. Ein identisches Ergebnis benötigt kein Backup.
3. **Vorprüfung.** Die temporäre Kandidatendatei muss nach dem erneuten Laden exakt den geplanten Text liefern. Zusätzlich müssen Element-Snapshot, Zuordnung zum Cache und Elternprüfung stimmen. Fehlende oder doppelte IDs ändern die Position der Bearbeitung nicht. `MPTGroupEditor.preview` plant die Markenoperationen. `draft:preview` wendet denselben Patch im Speicher an und prüft die Zuordnung einschliesslich gemeinsamer Eltern. «Speichern» übernimmt genau diese Operationen, sofern alle Eingaben noch übereinstimmen.
4. **Transaktion.** `MPTXmlTransaction.execute` erstellt das reguläre Backup. Die erneute Prüfung vergleicht Backup und Quelle mit dem Ausgangsstand sowie die temporäre Datei mit dem geprüften Kandidaten. Bei Konflikt erfolgt kein Schreiben. Nach der Kopie werden Datei, Elemente und Cache erneut geprüft. Erst bei Erfolg wird der Gruppenstand veröffentlicht.
5. **Fehlerbehandlung.** Der optionale Rücksicherungsweg greift nur bei Gruppenänderungen. Ist die Quelle unverändert, entfällt die Rücksicherung. Bei nachweislichem Kandidatenstand und intaktem Backup wird die Datei wiederhergestellt und erneut geprüft. Bei fremden oder unklaren Bytes, etwa nach einer Teilkopie, bleibt das Backup erhalten und der Fehler nennt den Pfad. GE bietet hier keinen nachgewiesenen atomaren Dateiaustausch. Eine gleichzeitige Änderung im Zeitfenster zwischen der letzten Prüfung und der Kopie lässt sich nicht ausschliessen.

## Integrationsprüfung

**Übrige Schreibwege.** `MPTXmlTransaction.execute` liest mit `MPTPlaceableGroups.boundaries` den Kommentartext und die Position jeder direkten Marke vor dem Backup. Nach dem Backup muss die Quelle dieselben Marken enthalten. Nach dem Schreiben darf sich die Position einer Marke nur um die Anzahl der vor ihr gelöschten Einträge verringern. Die Indizes stammen aus dem Lösch- oder Merge-Plan. Auch leere Abschnitte bleiben erhalten. Bei einer Abweichung nach dem Schreiben greift die Rücksicherung. Der Gruppeneditor prüft seinen geänderten Kandidaten separat bytegenau.

**Zaun-Merge.** Vor dem Backup vergleicht `MPTGroupEditor.confirmMerges` die Abschnitte der beiden XML-Indizes im aktuellen Dokument. Auch gleichnamige Abschnitte und der Übergang zu ungruppierten Einträgen lösen eine Rückfrage aus. Der bestehende Merge-Plan bestimmt Quelle und Ziel. Die Quelle entfällt, das Ziel behält seine Zuordnung. Alle abschnittsübergreifenden Paare müssen bestätigt sein. Abbruch oder Schliessen verhindert das Speichern der gesamten Transaktion.

**Abnahme.** [GE- und FS25-Prüfprotokoll](ManualTestChecklist.md#t97--integrationsabnahme) mit gruppierten Testdaten, UI-Prüfung und Spielstandvergleich.
