# Aufgaben – Mod-Placeable Toolkit

Diese Datei enthält offene Implementierungen und noch nicht im GIANTS Editor abgenommene Änderungen. `[x]` belegt die Umsetzung beziehungsweise statische Prüfung, aber keinen bestandenen GE-Lauf. Die gebündelte Laufzeitabnahme steht in `ManualTestChecklist.md` unter dem gemeinsamen Zaunworkflow-Test T68-T71.

## Prüfergebnis zum aktuellen Stand

Die folgenden Punkte sind durch eine statische Codeprüfung belegt. Das tatsächliche Verhalten im GIANTS Editor muss bei der Umsetzung erneut geprüft werden.

| Aktion | Aktueller Stand | Sollzustand |
| ------ | --------------- | ----------- |
| Auswahl und Tree | Stabile fachliche Schlüssel, gezielte Fence-Unterbaum-Aktualisierung und Abbruch veralteter Auswahlaufträge sind umgesetzt. | Gemeinsam in T68-T71 im realen GE abnehmen. |
| `Insert New Fence Section` | Preview-Modell, Runtime-Zuordnung und Abschnittsauswahl werden nach dem partiellen Neuaufbau ausdrücklich wiederhergestellt. | Sichtbarkeit, Auswahl, Save und Reload in T68-T71 bestätigen. |
| `Insert Gate at Point` | Der vollständige Tree-Neuaufbau wurde durch gezielte Aktualisierung der betroffenen und gegebenenfalls neu erzeugten Einträge ersetzt. | Aktuelle und fremde Gates sowie Auswahl in T68-T71 bestätigen. |
| Gate löschen | Die eindeutig angrenzende, zuvor verkürzte Segmentseite wird beim Entfernen des Gates atomar bis zur gegenüberliegenden Gate-Position verlängert; ein Fixture für Segmentanzahl und Koordinaten ist ergänzt. | Fixture und realen GE-Lauf ausführen und bestätigen, dass keine Lücke und kein zusätzlicher Zaunabschnitt entstehen. |
| Tor-Auswahldialog | Basegame-Texte werden über eine eigene Spiel-I18N aufgelöst, fehlende PNGs auf vorhandene DDS-Dateien abgebildet und Hintergrund sowie Rahmen mit nativen Editor-Overlays gezeichnet. `parentFile`-Ketten samt `attributes.set` und relative Icons bleiben unterstützt; ein altes Choice-Fenster wird ohne `isVisible` geschlossen. | Icon-Wechsel, sichtbaren Hintergrund und lesbare Namen für Current fence, Basegame, Map und Mod sowie fehlerfreies erneutes Öffnen im GE bestätigen. |
| Fencepoint-Koordinaten | Der fehlerhafte `fencePointCoordinates`-Versuch wurde nach 29 falschen Änderungen und starkem Ruckeln zurückgenommen; Punkte verwenden wieder den stabilen serienlokalen Transformpfad. | Eine neue Lösung für direkt kopierbare Modellkoordinaten getrennt entwerfen, ohne Hierarchie, Änderungserkennung oder GE-Leistung zu verändern. |

## Priorität 0 – Fehler und gemeinsame Grundlagen

### 1. Auswahl nach jeder Aktion zuverlässig erhalten

Status: umgesetzt, gebündelte GE-Abnahme T68-T71 offen.

- [x] Vor jeder Aktion das ausgewählte Placeable, den Zaunabschnitt, den Fencepoint oder das Gate über stabile fachliche Schlüssel erfassen.
- [x] Nach partiellen und vollständigen Aktualisierungen die Auswahl im Toolkit-Tree und im Scenegraph wiederherstellen.
- [x] Bei neu erzeugten Nodes zuerst den endgültigen Ersatz-Node bestimmen und erst danach die Auswahl setzen.
- [x] Auswahlwechsel durch den Benutzer nicht mit einer verspäteten automatischen Auswahl überschreiben.
- [x] Den Auswahlvertrag für Laden, Speichern, Einfügen, Löschen, Aktualisieren, Konvertieren und Neuladen in einem gemeinsamen Ablauf verwenden.

Abnahme:

- Nach jeder Aktion bleibt das zuvor ausgewählte Element ausgewählt. Wird ein neues Element erzeugt, sind der neue Tree-Eintrag und sein Scenegraph-Node ausgewählt.
- Die Prüfung umfasst Placeables, `Zaunabs. ###`, Fencepoints und `gate_###`.

### 2. Vorschau und Auswahl nach einem neuen Zaunabschnitt korrigieren

Status: statisch umgesetzt; Reproduktion und GE-Abnahme T68-T71 offen.

- [ ] Mit vollständig neu gestartetem Toolkit beziehungsweise GE reproduzieren, weshalb der geschriebene Abschnitt nicht zuverlässig als Vorschau erscheint.
- [x] Prüfen, ob Modell, Preview-Node, Sichtbarkeit, Tree-Zuordnung oder Auswahl erst nach dem partiellen Neuaufbau veraltet sind.
- [x] Nur den betroffenen Zaun neu aufbauen; andere Vorschauen und ungespeicherte Änderungen müssen erhalten bleiben.
- [x] Den neuen `Zaunabs. ###` im Toolkit-Tree sichtbar aufklappen und im Scenegraph auswählen.

Abnahme:

- Der neue 2-m-Abschnitt ist unmittelbar sichtbar, verschiebbar und in beiden Ansichten ausgewählt.
- Speichern, `Reload XML Data` und erneutes Laden erhalten Position, Rotation und Abschnittstrennung.

### 3. Doppelte und vollständige Tree-Neuaufbauten entfernen

Status: umgesetzt, sichtbare GE-Abnahme T68-T71 offen.

- [x] Den allgemeinen Ladebutton als `Retry Selected Preview` auf seinen verbleibenden gezielten Wiederherstellungszweck begrenzen.
- [x] Beim Einfügen eines Gates `refreshWidgets(...)` durch eine gezielte Aktualisierung der tatsächlich geänderten beziehungsweise neu hinzugefügten Einträge ersetzen.
- [x] Einen vollständigen Tree-Neuaufbau nur bei echten globalen Strukturänderungen verwenden.
- [x] Auswahl sowie aufgeklappte und eingeklappte Gruppen bei jeder partiellen Aktualisierung erhalten.
- [ ] Scrollposition bei partiellen Aktualisierungen im realen GE beobachten und nur bei einer tatsächlichen Abweichung zusätzlich speichern und wiederherstellen.

Abnahme:

- `Retry Selected Preview`, `Insert New Fence Section` und `Insert Gate at Point` verursachen jeweils höchstens eine sichtbare Tree-Aktualisierung.
- Nicht betroffene Tree-Zweige flackern nicht und behalten ihren Zustand.

## Priorität 1 – Zaunbearbeitung

### 4. Restriktionen und gesperrte Aktionen überprüfen

Status: Teilprüfung umgesetzt; vollständiges Schutzinventar und GE-Nachweis offen.

Im aktuellen Zaun-Workflow geprüfte Sperren:

| Sperre | Entscheid und Schutzgrund |
| ------ | ------------------------- |
| Offene zulässige Änderungen vor Einfügen oder Umkehren | Als unnötige Bedienblockade entfernt. Der betroffene Zaun wird zuerst atomar mit Backup gespeichert und danach über stabile Segmentseiten beziehungsweise Abschnittsschlüssel wiedergefunden. |
| Bewegung des unmittelbar zu löschenden Fencepoints, Gates oder Abschnitts | Wird nicht vorsorglich gespeichert, weil das Ziel in derselben atomaren Transaktion entfällt. Andere offene Änderungen desselben Placeables bleiben wegen des partiellen Neuaufbaus geschützt. |
| Stallzaun-Root und starre Gate-Breite, X-/Z-Neigung sowie Skalierung | Bleibt bestehen. Stallzaun-Koordinaten hängen am Stall-Parent; Gate-Seiten bilden eine feste Einheit und dürfen nicht auseinandergezogen werden. |
| Einziges Segment oder Gate eines normalen temporären Fence-Placeables löschen | Als unnötige Bedienblockade entfernt. `Delete Segment at Point` löscht automatisch das vollständige Fence-Placeable über dessen atomaren Backup- und Verifikationspfad; Stall- und echte Preplaced-Placeables bleiben geschützt. Verbleibende Fence-Preview-Unterbäume erhalten nach der XML-Neunummerierung ihre neuen Runtime-Keys. |
| Abschnitt mit Gate umkehren | Als unnötige Bedienblockade entfernt. Das Gate bleibt dasselbe Segment; durch den atomaren Tausch seiner Start- und Endposition dreht es sich zusammen mit dem Abschnitt. |
| Abschnitt mit unvollständiger oder mehrdeutiger Topologie umkehren | Bleibt bestehen. Ohne eine eindeutige gerichtete Segmentfolge wäre nicht sicher bestimmbar, welche Beziehungen umgekehrt werden müssen. |
| Fehlende, geänderte oder nicht eindeutig zuordenbare Quelldaten | Bleibt bestehen. Backup, Snapshot-Konfliktschutz und eindeutige Runtime-/Segmentzuordnung verhindern Teiländerungen an der falschen XML-Struktur. |

- [ ] Sämtliche fachlichen und technischen Restriktionen erfassen, die Aktionen, Transformationen oder Auswahlmöglichkeiten sperren beziehungsweise abbrechen.
- [ ] Für jede noch nicht erfasste Sperre dokumentieren, welches konkrete Risiko sie verhindert und ob dieses Risiko im aktuellen Bearbeitungs- und Speicherablauf noch besteht.
- [x] Die unnötige Sperre von Einfüge- und Umkehraufgaben bei zulässigen offenen Änderungen durch ein automatisches atomisches Vorspeichern ersetzen.
- [x] Beim einzigen Segment oder Gate eines normalen temporären Fence-Placeables automatisch das vollständige Placeable löschen, statt auf einen manuellen Wechsel zu `Delete Selected Object` zu verweisen.
- [ ] Weitere unnötige, zu weit gefasste oder nur historisch begründete Sperren entfernen beziehungsweise auf den tatsächlich gefährlichen Fall begrenzen.
- [ ] Berechtigte Schutzregeln beibehalten, aber verständlich melden, weshalb eine Aktion nicht verfügbar ist und welcher Arbeitsschritt sie wieder ermöglicht.
- [ ] Insbesondere Sperren durch ungespeicherte Änderungen, Auswahltyp, Zaun-/Gate-Typ, Parent-Hierarchie, Transformschutz und fehlende Quelldaten prüfen.
- [ ] Stallzaun-Sperren und starre Gate-Regeln nur ändern, wenn deren sichere Bearbeitung und atomare Speicherung im GE nachgewiesen sind.

Abnahme:

- Keine Aktion wird ohne einen aktuellen, konkret belegten Schutzgrund blockiert.
- Notwendige Sperren verhindern weiterhin Datenverlust, ungültige XML-Strukturen und unzulässige Transformationen, ohne zulässige Bearbeitung zu behindern.
- Die wichtigsten erlaubten und gesperrten Fälle sind im GE nachvollziehbar geprüft; Fehlermeldungen nennen Grund und mögliche Abhilfe.

### 5. Vorschau nach dem Verschieben automatisch aktualisieren

Status: umgesetzt, GE-Abnahme T68-T71 offen.

- [x] Einen sicheren GE-Callback oder eine kontrollierte Änderungserkennung für verschobene Fencepoints, Zaunabschnitte und Gates bestimmen.
- [x] Die Geometrie nach abgeschlossener Transformation automatisch aktualisieren, ohne dabei XML zu speichern.
- [x] Gates weiterhin als starre Einheit behandeln und nur ihre beiden zugehörigen Punkte gemeinsam übernehmen.
- [x] Rückkopplungen, wiederholte Neuaufbauten und Auswahlverlust verhindern.

Abnahme:

- Nach einer zulässigen Verschiebung oder Y-Rotation stimmt die sichtbare Vorschau ohne Klick auf `Update Fence Preview` mit den Steuerpunkten überein.
- Ungültige Transformationen werden wie bisher zurückgesetzt oder gemeldet.

### 6. Scenegraph-Auswahl der Zaunvorschau verbessern

Status: umgesetzt und in T72 real abgenommen.

- [x] Die `mptPreview_*`-Transformgruppen unter `Fences` sperren, damit beim Anklicken der Zaunvorschau wie bei Placeables die gesperrte Root-Gruppe anstelle von `fenceGeometry` ausgewählt wird.
- [x] Interne Geometriegruppen über den gesperrten Preview-Gruppenrahmen gegen direkte Auswahl abschirmen.
- [x] Die `fenceSeries_###`-Transformgruppen ebenfalls sperren, ohne die direkte Auswahl und Bearbeitung der Fencepoints zu blockieren.

Abnahme:

- Ein Klick auf die Zaunvorschau wählt den fachlich vorgesehenen gesperrten Root und nicht die interne `fenceGeometry`-Gruppe.
- `fenceSeries_###` lässt sich nicht direkt transformieren; die Fencepoints bleiben auswählbar und bearbeitbar.
- Die bestehenden Bearbeitungssperren für Stallzäune bleiben erhalten.

### 7. Richtung eines Zaunabschnitts umkehren

Status: umgesetzt und durch Fixture abgedeckt, GE-Abnahme T68-T71 offen.

- [x] Eine Aktion `Reverse Fence Section` für einen ausgewählten `Zaunabs. ###` ergänzen.
- [x] Die gerichtete Abschnittsfolge durch Tausch von Start und Ende aller zugeordneten Segmente umkehren, ohne XML-Indizes, Segment-IDs, unbekannte XML-Daten oder Geometrie zu verlieren.
- [x] Gates als Teil des ausgewählten Abschnitts mit umkehren und über ihre vertauschte Segmentrichtung drehen; mehrdeutige oder unvollständige Fälle ablehnen.
- [x] Nach der atomaren XML-Änderung Vorschau und Auswahl gezielt aktualisieren.

Abnahme:

- Der bisherige Startpunkt ist danach der Endpunkt und der bisherige Endpunkt der Startpunkt; die sichtbare Zaungeometrie bleibt am selben Ort und ein enthaltenes Gate zeigt unmittelbar in die umgekehrte Richtung.
- Backup, Reload und erneutes Speichern verändern keine unbeteiligten Abschnitte.

### 8. Verschobene Zaunserien beim Speichern zusammenfügen

Status: mit 0,5 m horizontaler Verbindungstoleranz umgesetzt. Das Einschnappen wird bereits durch die automatische Vorschauaktualisierung sichtbar; Start und Ende derselben offenen mehrsegmentigen Serie dürfen einen Ring schliessen. Die bisherige Speicherverbindung, der Tree-Neuaufbau und die Auswahl des neuen gemeinsamen Joints sind im GE bestätigt; die Vorschau-, Same-Series- und höhenunabhängige Gate-Verbindung benötigen eine erneute reale GE-Abnahme.

- [x] Bei der automatischen Vorschauaktualisierung und erneut beim Speichern prüfen, ob der tatsächlich verschobene Randpunkt innerhalb der horizontalen Verbindungstoleranz am passenden Gegenpunkt liegt; XML erst beim Speichern schreiben.
- [x] Als Verbindung ausschliesslich eine eindeutige gerichtete Beziehung `Ende → Start` zulassen. `Ende → Ende`, `Start → Start`, Verzweigungen und mehrere mögliche Gegenpunkte innerhalb der Toleranz nicht automatisch zusammenfügen.
- [x] Die Verbindungstoleranz zentral auf zunächst 0,5 m in der horizontalen X/Z-Ebene festlegen. Den Höhenunterschied Y nicht begrenzen und beim Einrasten alle XYZ-Koordinaten des Zielpunkts übernehmen.
- [x] Den zu verbindenden Punkt beim Speichern exakt auf den gewählten Gegenpunkt setzen, damit der anschliessende Preview-Neuaufbau beide bisherigen Serien als eine gemeinsame `fenceSeries_###` erkennt.
- [x] Nur Endpunkte als Kandidaten verwenden, die im aktuellen Speichervorgang tatsächlich verschoben wurden. Andere bereits vorhandene kleine Lücken weder suchen noch verändern, auch wenn sie innerhalb der Verbindungstoleranz liegen.
- [x] Ein Gate am Start oder Ende einer mehrsegmentigen Zaunserie als starren Randpunkt zulassen. Beim Einrasten das vollständige Gate translationsgleich verschieben und seine angeschlossene innere Segmentseite mitführen; isolierte, überlagerte oder als eigenes Fence-Placeable geladene Gates nicht automatisch mit einer anderen Serie verbinden.
- [x] Zwei direkt verbundene Gates desselben Fence-Placeables in einer gemeinsamen Serie behalten und jedem Gate am gemeinsamen XML-Joint ein eigenes deckungsgleiches Scenegraph-Handle zuordnen, damit beide starren `gate_###`-Einheiten vollständig und auswählbar bleiben.
- [x] Start und Ende derselben offenen mehrsegmentigen Zaunserie als kompatibles `end → start`-Paar zulassen, damit ein geöffneter Ring wieder geschlossen werden kann, ohne eine Einsegment-Serie auf sich selbst zu falten.
- [x] Segment-IDs, XML-Indizes, unbekannte XML-Daten und die bestehende Segmentgeometrie erhalten; das Zusammenfügen darf keine Segmente löschen oder vereinfachen.
- [x] Backup, Konfliktschutz, `options.movedPoints`, vollständigen Fencepoint-/Serien-Neuaufbau sowie Auswahlwiederherstellung für `Save All Changes` und `Save Selected Changes` beibehalten. Einen ausgewählten verschwindenden Start- oder Endpunkt anhand seiner erhaltenen Segmentseite auf den neuen gemeinsamen Joint abbilden.

Abnahme:

- Ein aktuell verschobenes Serienende wird beim Speichern mit einem eindeutigen nahen Serienstart verbunden; nach dem Neuaufbau bilden beide Segmentfolgen eine gemeinsame Zaunserie.
- Zwei nahe Enden oder zwei nahe Starts bleiben getrennt und werden nicht verschoben.
- Bereits vor dem aktuellen Bearbeitungsvorgang vorhandene kleine Lücken bleiben beim Speichern anderer verschobener Punkte unverändert.
- Bei mehreren möglichen Gegenpunkten innerhalb der Toleranz wird keine automatische Verbindung erzeugt und der Benutzer erhält eine verständliche Meldung.

### 9. Geschlossenen Zaunabschnitt öffnen

Status: als umkehrbare Vorschauaktion umgesetzt und durch Fixtures abgedeckt; die erneute reale GE-Abnahme ist offen.

- [x] Geschlossene reziprok eindeutige `Ende → Start`-Serien ausdrücklich erkennen und im Toolkit-Tree als `Zaunabs. ### (geschlossen)` kennzeichnen.
- [x] `Open/Close Fence at Point` öffnet einen ausgewählten editierbaren normalen Joint eines geschlossenen normalen Zaunabschnitts oder schliesst einen kompatiblen Randpunkt. Stallzäune und das Öffnen von Gate-Joints bleiben geschützt.
- [x] Den Joint ohne unmittelbare XML-Änderung in ein deckungsgleiches `end` und `start` derselben Serie aufteilen und beide Punkte im Toolkit-Tree einzeln erreichbar machen.
- [x] Eine unveränderte temporäre Öffnung ohne XML-Schreibzugriff wieder schliessen. Einen dauerhaft offenen Abschnitt über den horizontalen Same-Series-Snap schliessen und erst beim anschliessenden Speichern dauerhaft übernehmen.
- [x] Beim Öffnen nur tatsächlich verschobene Seiten übernehmen. Innerhalb der horizontalen 0,5-m-Toleranz zeigt die automatische Vorschau das Zurückschnappen; ausserhalb bleibt genau ein offener Start- und Endpunkt.
- [x] Temporäre Öffnungen bei `Reload XML Data` beziehungsweise beim Schliessen ohne gespeicherte Trennung wieder aus dem unveränderten Serienmodell aufbauen.

Abnahme:

- `Open/Close Fence at Point` erzeugt am gewählten Joint zwei deckungsgleiche, unabhängig auswählbare Randpunkte und kann die unveränderte Öffnung ohne XML-Schreibzugriff wieder schliessen.
- Nach Verschieben genau einer Seite und `Save Selected Changes` entstehen Backup und ein offener Zaunabschnitt; unbeteiligte Segmente bleiben byteinhaltlich unverändert.
- Ohne Bewegung stellen Reload oder Toolkit-Neustart den geschlossenen Abschnitt wieder her.
- Gate-Joints können nicht geöffnet werden; Rand-Gates einer echten mehrsegmentigen Serie können dagegen bereits in der automatischen Vorschau horizontal verbunden und danach gespeichert werden.

## Priorität 2 – Bedienoberfläche und Kataloge

### 10. Toolbar in horizontale Aktionsreiter gliedern

Status: umgesetzt und mit T75 im GE abgenommen.

- [x] Die linke Toolbar unterhalb der gemeinsamen Datenaktionen in die horizontalen Reiter `Placeables`, `Fence` und `Advanced` gliedern; der vollständige Placeable-Tree bleibt unverändert gemeinsam sichtbar.
- [x] `Reload XML Data`, `Validate Data`, `Clear All Previews`, `Save Selected Changes` und `Save All Changes` in dieser Reihenfolge oberhalb der Reiter dauerhaft erreichbar halten.
- [x] Im Reiter `Fence` alle Insert-Aktionen direkt nacheinander anordnen, danach Vorschau- und Strukturaktionen einschliesslich `Open/Close Fence at Point` zeigen und `Delete Segment at Point` als letzte farblich gewarnte Aktion absetzen.
- [x] Die beiden optionalen Boolean-Abschnitte in `Advanced` durch eine Attributauswahl, eine gemeinsame Wert-Checkbox sowie gemeinsame Set-/Delete-Aktionen ersetzen.
- [x] Den zuletzt gewählten Reiter map-spezifisch speichern und beim nächsten Öffnen wiederherstellen; ein Auswahlwechsel im Tree darf den Reiter nicht automatisch ändern.

Abnahme:

- Alle Bedienelemente bleiben bei der unterstützten Mindestfensterhöhe erreichbar.
- Ein Reiterwechsel verändert weder Tree- noch Scenegraph-Auswahl und löst keine fachliche Aktion aus.
- Die Insert-Aktionen erscheinen in der Reihenfolge `Insert New Fence`, `Insert New Fence Section`, `Insert Segment at Point`, `Insert Gate at Point`.

### 11. Tor-Auswahldialog lesbarer machen

Status: Abgeschlossen; Namen, Storebilder, neutraler Hintergrund, Layout und warnungsfreies erneutes Öffnen im GE real bestätigt.

- [x] Die Listenhöhe von derzeit 280 Pixeln auf mindestens 560 Pixel erhöhen oder dynamisch an die verfügbare Fensterhöhe anpassen.
- [x] `$l10n_...`-Namen aus Basegame, Map und Mods zum tatsächlichen Anzeigenamen auflösen; nur bei fehlender Lokalisierung auf einen technischen Namen zurückfallen.
- [x] Pro Eintrag weiterhin Herkunft, Gate-ID, Breite und Zaunname eindeutig anzeigen; nach dem lokalisierten Anzeigenamen zusätzlich den kurzen ursprünglichen XML-Dateinamen in eckigen Klammern ergänzen.
- [x] Das Store-Icon des ausgewählten Zauns anzeigen. PNG- und DDS-Quellen ohne externen Prozess über denselben nativen GE-Renderer im Viewport darstellen. Einen weissen Hintergrund mit dunklem Rahmen verwenden, Mod- oder Map-Dateien nicht verändern und fehlerhafte Bildladeversuche vermeiden.
- [x] Hintergrund und Rahmen mit nativen Overlays aus einer mit dem Editor gelieferten Textur zeichnen, weil `drawFilledRect` im GE-Draw-Listener keine sichtbare Fläche erzeugte. Den nicht auflösbaren Spielpfad `dataS/menu/base/graph_pixel.png` nicht laden.
- [x] Die DDS-V-Koordinate an die vertikale GE-Ausrichtung anpassen, den Icon-Hinweis als schmale Zeile oberhalb der vollbreiten Listbox platzieren und die Vorschau im Viewport etwas nach oben verschieben.
- [x] Storebilder mit der nativen FS25-Breite von 512 Pixeln statt mit dem bisherigen Maximum von 256 Pixeln darstellen.
- [x] Relative Store-Icon-Pfade gegen den Ordner der jeweiligen Fence-XML auflösen, damit nicht nur das Icon des aktuellen Zauns, sondern auch Basegame-, Map- und Mod-Icons den gemeinsamen Renderer erreichen.
- [x] Die Basegame-Lokalisierung getrennt von `g_i18n` direkt aus den kompakten `l10n.elements.e#k/#v`-Einträgen laden und eine in der XML referenzierte, aber nicht installierte PNG auf die vorhandene kompilierte DDS desselben Namens abbilden.
- [x] `parentFile`-Ketten ohne den in GE fehlerhaften allgemeinen XML-Inheritance-Pfad verfolgen und geerbte Store-Namen sowie Store-Icons lesen.
- [x] Ein bereits geöffnetes Choice-Fenster ohne den fehlerhaften `isVisible`-Aufruf schliessen.

Abnahme:

- Die Liste ist mindestens doppelt so hoch wie bisher und ein Benutzer kann den zugehörigen Zaun ohne Kenntnis des XML-Dateinamens erkennen.
- Fehlende oder ungültige Icons verhindern weder Auswahl noch Einfügen.

### 12. Neue Zaunserien über einen Fence-Katalog einfügen

Status: umgesetzt und in T72 real abgenommen.

- [x] Beim Einfügen einer neuen Zaunserie eine Fence-Auswahlliste nach dem Muster des Gate-Katalogs für Basegame-, Map- und extrahierte Mod-Zäune anzeigen.
- [x] Anzeigename, Herkunft und Store-Icon wie im Gate-Katalog zeigen und für den ausgewählten Zaun dieselbe Vorschau- und Renderer-Mechanik verwenden.
- [x] Erst nach der Auswahl ein neues Fence-Placeable mit einer unabhängigen Standardserie am Kamera-/Terrain-Spawnpunkt erstellen.
- [x] Abhängigkeiten, Backup, Konfliktschutz, Vorschau und Auswahl wie bei den bestehenden Creator- und Zaunaktionen behandeln.

Abnahme:

- Vor dem Einfügen einer neuen Zaunserie erscheint der Fence-Katalog; beim Wechsel des Eintrags wird die Vorschau wie im Gate-Katalog aktualisiert.
- Ein neuer Zaun lässt sich ohne Umweg über die allgemeinen `Add Placeable`-Aktionen auswählen und einfügen.
- Bestehende Add-Placeable-Abläufe für Nicht-Zaun-Placeables bleiben unverändert.

### 13. Zweck von `Load Selected Preview` überprüfen

Status: Zweck geklärt und umbenannt, Regression in T68-T71 offen.

- [x] Sämtliche Fälle dokumentieren, in denen eine ausgewählte Vorschau bewusst nicht automatisch geladen wird oder manuell neu erzeugt werden muss.
- [x] Den Button als `Retry Selected Preview` beibehalten, weil er eine einzelne nach dem Start fehlgeschlagene Quelle ohne globalen Reload erneut laden kann.
- [x] `Update Fence Preview` als gezielten visuellen Wiederherstellungspfad beibehalten.

Abnahme:

- Es gibt keinen redundanten Button; ein notwendiger manueller Wiederherstellungs- oder Ladepfad bleibt jedoch erreichbar.

### 14. Präfix der Konsolenausgaben vereinheitlichen

Status: umgesetzt und statisch geprüft, GE-Logprüfung T68-T71 offen.

- [x] Das Präfix `ModPlaceableToolkit:` in eigenen Konsolenausgaben durch `[MPT]` ersetzen.
- [x] `print`, `printWarning`, `printError` und Dialog-Protokollierung gemeinsam prüfen; fremde Meldungen und fachliche Statuszeilen nicht verändern.
- [x] Sicherstellen, dass keine eigenen Ausgaben mit dem alten Präfix verbleiben.

Abnahme:

- Alle Toolkit-eigenen Konsolenmeldungen beginnen einheitlich mit `[MPT]`.

### 15. Toolkit-Tree-Aufbau und Preview-Index-Aktualisierung optimieren

Status: umgesetzt und mit T73 im GIANTS Editor abgenommen.

- [x] Beim Erstellen neuer Mod-Placeables und Fence-Katalog-Zäune den Cache ohne vorzeitigen vollständigen Tree-Aufbau laden.
- [x] Die direkt erstellte Preview ohne anschliessenden zweiten globalen Preview-Index-Scan registrieren und den Tree danach genau einmal samt Auswahl aktualisieren.
- [x] Referenzierte und importierte Preplaced-Placeables über denselben einmaligen Tree-Aufbau abschliessen.
- [x] Nach dem schrittweisen Startladen vorhandene Root-Einträge gezielt aktualisieren statt den vollständigen Tree zu leeren und neu aufzubauen.
- [x] Nach dem Ergänzen der Zaun-Unterzeilen den initial zugeklappten Fence-/Stall-Placeable-Node wiederherstellen; nur der Pfad zu einer ausgewählten Unterzeile wird geöffnet.
- [x] Bei `Reload XML Data` die Preview-Index-Scans vor und während des vollständigen Preview-Neuaufbaus zusammenlegen.
- [x] Den zusammengelegten Indexlauf vor dynamischen Teilen und Stallzäunen ausführen, damit dateilose `isPreplaced`-Einträge zuerst über `uniqueId` ihrem Scenegraph-Node und dessen `xmlFilename` zugeordnet werden.

Abnahme:

- Beim Einfügen eines Zauns oder Placeables ist kein zweifacher vollständiger Tree-Aufbau mehr sichtbar; der neue Eintrag bleibt in Toolkit-Tree und Scenegraph ausgewählt.
- Der Toolkit-Start zeigt die Root-Einträge einmal an und aktualisiert nach dem Preview-Laden nur Status und Zaun-Unterbäume. Fence-/Stall-Placeable-Nodes sowie `Zaunabs. ###` bleiben initial zugeklappt.
- `Reload XML Data`, Quellenfilter, Zaun-Unterbäume und Preplaced-Gruppierung bleiben funktional unverändert.
- Gültige Preplaced-Einträge ohne eigenes `#filename` melden nach `Reload XML Data` kein falsches `[MISSING_XML] Filename is empty`; der Scenegraph-Pfad bleibt unverändert.

### 16. Benutzerattribute der Zaunvorschau bereinigen

Status: statisch analysiert; sichere Bereinigung und GE-Regression offen.

Die temporären Fence-Transformgruppen verwenden den Scenegraph derzeit gleichzeitig als UI-Schnittstelle, Transform- und Änderungserkennung sowie als wiederherstellbaren Laufzeitspeicher. Deshalb sind insbesondere die Identitäts-, Segmentseiten-, XML-Ausgangs- und Transformattribute weiterhin erforderlich. Einzelne Attribute werden jedoch nicht verwendet oder unnötig auf Node-Typen geschrieben, die sie nicht auswerten.

Sicher entfernbare beziehungsweise begrenzbare Attribute:

* [ ] `mptFenceWholeMoveAllowed` vollständig entfernen. Das Attribut wird gesetzt, aber repositoryweit nirgends gelesen.
* [ ] `mptFencePointEditing` vollständig entfernen. Das Attribut wird auf dem Fence-Wrapper gesetzt, aber nirgends ausgewertet.
* [ ] `mptFenceSeriesKey` nur noch auf `fenceSeries_###` speichern. Der zusätzliche Wert auf Fencepoint-Nodes wird lediglich durch `restoreControlPoints` eingelesen; das daraus erzeugte `point.seriesKey` wird danach nicht verwendet.
* [ ] `mptFenceExpectedScale` weiterhin auf starren `gate_###`-Transformgruppen verwenden, aber nicht mehr auf `fenceSeries_###` schreiben. Serien werden unabhängig vom Attribut fest auf die erlaubte Skalierung `1 1 1` geprüft und zurückgesetzt.
* [ ] `mptFenceOriginalLocalTranslation` und `mptFenceOriginalLocalRotation` nur für Auxiliary-/Stallzaun-Wrapper erfassen. Normale Fence-Wrapper verwenden ausschliesslich die gespeicherten Welttransformationen.

Bewusst beizubehaltende Zustände:

* [ ] Identitäts- und Auswahlattribute wie `mptFencePoint`, `mptFencePointIndex`, `mptFenceSeriesIndex`, Segmentseiten und Runtime-Key unverändert beibehalten.
* [ ] `mptFenceOriginalPosition`, `mptFenceScenePosition` und `mptFenceXmlPosition` nicht zusammenlegen. Sie bilden getrennt die übernommene Modellposition, die Scenegraph-Referenz und den zuletzt gespeicherten XML-Stand ab.
* [ ] `mptFenceBeforeXmlPosition` und `mptFenceAfterXmlPosition` weiterhin getrennt speichern. Damit bleiben ursprünglich leicht unterschiedliche Segmentseiten trotz Zusammenfassung innerhalb der Topologietoleranz konfliktfrei prüfbar.
* [ ] Gate-Zuordnung und Snap-Status zunächst unverändert lassen, damit Doppel-Gates, starre Gate-Transformationen, Auswahlwiederherstellung und der `[LOCKED]`-Schutz nicht durch eine reine Attributbereinigung verändert werden.

Optionales späteres Refactoring:

* [ ] Prüfen, ob `mptFenceGatePartnerPoint`, `mptFenceGateSeriesBoundary`, `mptFenceSeriesClosed`, `mptFencePointEditable` und der punktbezogene Serienindex zentral aus `entry.fenceSegments`, `fenceData` und den Segmentseiten rekonstruiert werden können.
* [ ] Vor einer solchen Reduktion `restoreControlPoints` so umbauen, dass es die Topologie über `buildControlPoints` neu erzeugt und vorhandene Scenegraph-Nodes anschliessend über stabile Schlüssel zuordnet.
* [ ] Für Gate-Handles als stabilen Schlüssel mindestens `gateSegmentIndex`, `beforeSegmentIndex` und `afterSegmentIndex` verwenden. Die Position allein ist wegen deckungsgleicher Handles direkt benachbarter Gates nicht eindeutig.
* [ ] Das grössere Refactoring nur durchführen, wenn der Nutzen die zusätzlichen Risiken für Wiederherstellung, Konfliktschutz und Gate-Zuordnung rechtfertigt.

Abnahme:

* Die entfernten Attribute erscheinen nach einem vollständigen Preview-Neuaufbau auf keinem betroffenen Node mehr.
* Normale Fence-Wrapper enthalten keine ausschliesslich für Stallzäune benötigten lokalen Ausgangstransformationen.
* Gate-Nodes behalten ihren erwarteten Skalierungswert; Serien-Nodes werden weiterhin zuverlässig auf Skalierung `1 1 1` begrenzt.
* Fencepoints, Zaunabschnitte und Gates bleiben in Toolkit-Tree und Scenegraph korrekt auswählbar.
* Verschieben, automatische Vorschauaktualisierung, horizontales Einschnappen, Öffnen und Schliessen von Serien sowie `Save Selected Changes` und `Save All Changes` funktionieren unverändert.
* Direkt verbundene Gates behalten nach Save, Preview-Neuaufbau und `Reload XML Data` zwei getrennte vollständige `gate_###`-Einheiten ohne `gatePoint_###_locked`.
* Ein vollständiger Smoke-Test endet mit `0 fehlgeschlagen`; im GE-Log treten keine neuen Lua-Laufzeitmeldungen auf.

## Empfohlene Umsetzungsreihenfolge

1. T76 nach einem vollständigen GE-Neustart ausführen: geschlossenen Abschnitt öffnen, beide getrennten Randpunkte prüfen und Gate-Start/-Endverbindungen samt Ausschluss isolierter Gates real bestätigen.
2. T68-T71 danach als einen zusammenhängenden Zaunworkflow-Lauf durchführen und Laufzeitabweichungen gezielt korrigieren.
3. Die zunächst verwendete Verbindungstoleranz von 0,5 m anhand weiterer realer Gate- und Nicht-Gate-Fälle beobachten und nur bei konkreter Bedienabweichung separat nachjustieren.
4. Den in T72 real abgenommenen Fence-Katalog bei späteren Zaunänderungen regressionsprüfen.
5. Die mit T75 abgenommenen horizontalen Toolbar-Reiter einschliesslich `Open/Close Fence at Point` bei späteren UI-Änderungen regressionsprüfen.
6. Die in T73 abgenommene Tree- und Preview-Index-Optimierung bei späteren Ladeablaufänderungen regressionsprüfen.
