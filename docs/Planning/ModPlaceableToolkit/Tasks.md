# Aufgaben – Mod-Placeable Toolkit

Diese Datei enthält ausschliesslich offene Arbeiten. Die Reihenfolge berücksichtigt
Fehlerauswirkung, gemeinsame technische Ursachen und Abhängigkeiten zwischen den
Aufgaben.

## Prüfergebnis zum aktuellen Stand

Die folgenden Punkte sind durch eine statische Codeprüfung belegt. Das tatsächliche
Verhalten im GIANTS Editor muss bei der Umsetzung erneut geprüft werden.

| Aktion | Aktueller Stand | Sollzustand |
| ------ | --------------- | ----------- |
| `Load Selected Preview` | Lädt die gewählte Vorschau neu und aktualisiert den betroffenen Tree-Eintrag partiell. Im GE wirkt die Aktualisierung dennoch wie zwei aufeinanderfolgende Neuaufbauten. | Ursache des zweiten sichtbaren Aufbaus ermitteln und genau eine gezielte Aktualisierung ausführen. |
| `Insert New Fence Section` | Schreibt einen neuen 2-m-Abschnitt, baut dessen Zaunvorschau neu auf und versucht danach, Toolkit-Tree und Scenegraph auf den neuen Abschnitt zu setzen. Im GE wird die Vorschau nicht zuverlässig sichtbar beziehungsweise ausgewählt. | Vorschau unmittelbar laden und den neuen `Zaunabs. ###` in beiden Ansichten auswählen. |
| `Insert Gate at Point` | Baut die Zaunvorschau neu auf, ruft danach aber `refreshWidgets(...)` für den vollständigen Toolkit-Tree auf. Die verzögerte Scenegraph-Auswahl ist im realen GE weiterhin nicht zuverlässig. | Nur strukturell betroffene Einträge aktualisieren und das neue `gate_###` zuverlässig im Scenegraph auswählen. |
| Tor-Auswahldialog | Verwendet eine Textliste mit fester Höhe von 280 Pixeln. Der Katalog liest bereits `placeable.storeData.name`, fällt bei nicht aufgelösten `$l10n_...`-Werten jedoch auf den XML-Dateinamen zurück. | Höhere, verständliche Auswahlliste mit aufgelöstem Spiel-Anzeigenamen und eindeutiger Herkunft. |

## Priorität 0 – Fehler und gemeinsame Grundlagen

### 1. Auswahl nach jeder Aktion zuverlässig erhalten

- [ ] Vor jeder Aktion das ausgewählte Placeable, den Zaunabschnitt, den Fencepoint
  oder das Gate über stabile fachliche Schlüssel erfassen.
- [ ] Nach partiellen und vollständigen Aktualisierungen die Auswahl im Toolkit-Tree
  und im Scenegraph wiederherstellen.
- [ ] Bei neu erzeugten Nodes zuerst den endgültigen Ersatz-Node bestimmen und erst
  danach die Auswahl setzen.
- [ ] Auswahlwechsel durch den Benutzer nicht mit einer verspäteten automatischen
  Auswahl überschreiben.
- [ ] Den Auswahlvertrag für Laden, Speichern, Einfügen, Löschen, Aktualisieren,
  Konvertieren und Neuladen in einem gemeinsamen Ablauf verwenden.

Abnahme:

- Nach jeder Aktion bleibt das zuvor ausgewählte Element ausgewählt. Wird ein neues
  Element erzeugt, sind der neue Tree-Eintrag und sein Scenegraph-Node ausgewählt.
- Die Prüfung umfasst Placeables, `Zaunabs. ###`, Fencepoints und `gate_###`.

### 2. Vorschau und Auswahl nach einem neuen Zaunabschnitt korrigieren

- [ ] Mit vollständig neu gestartetem Toolkit beziehungsweise GE reproduzieren,
  weshalb der geschriebene Abschnitt nicht zuverlässig als Vorschau erscheint.
- [ ] Prüfen, ob Modell, Preview-Node, Sichtbarkeit, Tree-Zuordnung oder Auswahl erst
  nach dem partiellen Neuaufbau veraltet sind.
- [ ] Nur den betroffenen Zaun neu aufbauen; andere Vorschauen und ungespeicherte
  Änderungen müssen erhalten bleiben.
- [ ] Den neuen `Zaunabs. ###` im Toolkit-Tree sichtbar aufklappen und im Scenegraph
  auswählen.

Abnahme:

- Der neue 2-m-Abschnitt ist unmittelbar sichtbar, verschiebbar und in beiden
  Ansichten ausgewählt.
- Speichern, `Reload XML Data` und erneutes Laden erhalten Position, Rotation und
  Abschnittstrennung.

### 3. Doppelte und vollständige Tree-Neuaufbauten entfernen

- [ ] Beim Laden einer Vorschau die Ursache der zweiten sichtbaren Aktualisierung
  ermitteln. Dabei insbesondere den Rückweg der Scenegraph-Auswahl in den
  Toolkit-Tree prüfen.
- [ ] Beim Einfügen eines Gates `refreshWidgets(...)` durch eine gezielte
  Aktualisierung der tatsächlich geänderten beziehungsweise neu hinzugefügten
  Einträge ersetzen.
- [ ] Einen vollständigen Tree-Neuaufbau nur bei echten globalen Strukturänderungen
  verwenden.
- [ ] Auswahl, Scrollposition sowie aufgeklappte und eingeklappte Gruppen bei jeder
  partiellen Aktualisierung erhalten.

Abnahme:

- `Load Selected Preview`, `Insert New Fence Section` und `Insert Gate at Point`
  verursachen jeweils höchstens eine sichtbare Tree-Aktualisierung.
- Nicht betroffene Tree-Zweige flackern nicht und behalten ihren Zustand.

## Priorität 1 – Zaunbearbeitung

### 4. Restriktionen und gesperrte Aktionen überprüfen

- [ ] Sämtliche fachlichen und technischen Restriktionen erfassen, die Aktionen,
  Transformationen oder Auswahlmöglichkeiten sperren beziehungsweise abbrechen.
- [ ] Für jede Sperre dokumentieren, welches konkrete Risiko sie verhindert und ob
  dieses Risiko im aktuellen Bearbeitungs- und Speicherablauf noch besteht.
- [ ] Unnötige, zu weit gefasste oder nur historisch begründete Sperren entfernen
  beziehungsweise auf den tatsächlich gefährlichen Fall begrenzen.
- [ ] Berechtigte Schutzregeln beibehalten, aber verständlich melden, weshalb eine
  Aktion nicht verfügbar ist und welcher Arbeitsschritt sie wieder ermöglicht.
- [ ] Insbesondere Sperren durch ungespeicherte Änderungen, Auswahltyp,
  Zaun-/Gate-Typ, Parent-Hierarchie, Transformschutz und fehlende Quelldaten prüfen.
- [ ] Stallzaun-Sperren und starre Gate-Regeln nur ändern, wenn deren sichere
  Bearbeitung und atomare Speicherung im GE nachgewiesen sind.

Abnahme:

- Keine Aktion wird ohne einen aktuellen, konkret belegten Schutzgrund blockiert.
- Notwendige Sperren verhindern weiterhin Datenverlust, ungültige XML-Strukturen
  und unzulässige Transformationen, ohne zulässige Bearbeitung zu behindern.
- Die wichtigsten erlaubten und gesperrten Fälle sind im GE nachvollziehbar
  geprüft; Fehlermeldungen nennen Grund und mögliche Abhilfe.

### 5. Vorschau nach dem Verschieben automatisch aktualisieren

- [ ] Einen sicheren GE-Callback oder eine kontrollierte Änderungserkennung für
  verschobene Fencepoints, Zaunabschnitte und Gates bestimmen.
- [ ] Die Geometrie nach abgeschlossener Transformation automatisch aktualisieren,
  ohne dabei XML zu speichern.
- [ ] Gates weiterhin als starre Einheit behandeln und nur ihre beiden zugehörigen
  Punkte gemeinsam übernehmen.
- [ ] Rückkopplungen, wiederholte Neuaufbauten und Auswahlverlust verhindern.

Abnahme:

- Nach einer zulässigen Verschiebung oder Y-Rotation stimmt die sichtbare Vorschau
  ohne Klick auf `Update Fence Preview` mit den Steuerpunkten überein.
- Ungültige Transformationen werden wie bisher zurückgesetzt oder gemeldet.

### 6. Scenegraph-Auswahl der Zaunvorschau verbessern

- [ ] Die `mptPreview_*`-Transformgruppen unter `Fences` sperren, damit beim
  Anklicken der Zaunvorschau wie bei Placeables die gesperrte Root-Gruppe anstelle
  von `fenceGeometry` ausgewählt wird.
- [ ] Interne Geometriegruppen gegen direkte Bearbeitung sperren, sofern dies mit
  den GE-Transformgruppen zuverlässig möglich ist.
- [ ] Die vorgesehenen bearbeitbaren Roots und Fencepoints weiterhin direkt
  auswählbar halten.

Abnahme:

- Ein Klick auf die Zaunvorschau wählt den fachlich vorgesehenen Root und nicht die
  interne `fenceGeometry`-Gruppe.
- Die bestehenden Bearbeitungssperren für Stallzäune bleiben erhalten.

### 7. Richtung eines Zaunabschnitts umkehren

- [ ] Eine Aktion `Reverse Fence Section` für einen ausgewählten `Zaunabs. ###`
  ergänzen.
- [ ] Segmentreihenfolge umkehren und bei jedem Segment Start und Ende tauschen,
  ohne Segment-IDs, unbekannte XML-Daten oder Geometrie zu verlieren.
- [ ] Gates und Verbindungen zu unabhängigen Abschnitten konservativ behandeln;
  mehrdeutige oder nicht sicher umkehrbare Fälle ablehnen.
- [ ] Nach der atomaren XML-Änderung Vorschau und Auswahl gezielt aktualisieren.

Abnahme:

- Der bisherige Startpunkt ist danach der Endpunkt und der bisherige Endpunkt der
  Startpunkt; die sichtbare Zaungeometrie bleibt am selben Ort.
- Backup, Reload und erneutes Speichern verändern keine unbeteiligten Abschnitte.

## Priorität 2 – Bedienoberfläche und Kataloge

### 8. Zaunbearbeitung in einem eigenen Tab bündeln

- [ ] Ein UI-Konzept für einen separaten Tab `Fences` erstellen, der den
  zaunspezifischen Tree und alle Zaunaktionen enthält.
- [ ] Im vollständigen Placeable-Tree Zäune weiterhin anzeigen und auswählen, dort
  jedoch keine umfangreiche Zaunbearbeitung anbieten.
- [ ] Auswahl und Wechsel zwischen vollständigem Tree und Zaun-Tab synchronisieren.
- [ ] Erst nach diesem Strukturentscheid die vertikale Toolbar verkleinern; doppelte
  Aktionen vermeiden und seltene Aktionen sinnvoll gruppieren.

Abnahme:

- Alle Bedienelemente bleiben bei der unterstützten Mindestfensterhöhe erreichbar.
- Die Zaunbearbeitung benötigt keine zusätzliche vertikale Button-Reihe im
  allgemeinen Placeable-Bereich.

### 9. Tor-Auswahldialog lesbarer machen

- [ ] Die Listenhöhe von derzeit 280 Pixeln auf mindestens 560 Pixel erhöhen oder
  dynamisch an die verfügbare Fensterhöhe anpassen.
- [ ] `$l10n_...`-Namen aus Basegame, Map und Mods zum tatsächlichen Anzeigenamen
  auflösen; nur bei fehlender Lokalisierung auf einen technischen Namen
  zurückfallen.
- [ ] Pro Eintrag weiterhin Herkunft, Gate-ID, Breite und Zaunname eindeutig
  anzeigen.
- [ ] Prüfen, ob das Store-Icon des ausgewählten Zauns im Dialog angezeigt werden
  kann. Falls die GE-UI dies nicht zuverlässig unterstützt, einen klaren
  Text-Fallback beibehalten.

Abnahme:

- Die Liste ist mindestens doppelt so hoch wie bisher und ein Benutzer kann den
  zugehörigen Zaun ohne Kenntnis des XML-Dateinamens erkennen.
- Fehlende oder ungültige Icons verhindern weder Auswahl noch Einfügen.

### 10. Neue Zäune über einen Fence-Katalog einfügen

- [ ] Eine Fence-Auswahlliste nach dem Muster des Gate-Katalogs für Basegame-, Map-
  und extrahierte Mod-Zäune bereitstellen.
- [ ] Anzeigename, Herkunft und nach Möglichkeit Store-Icon zeigen.
- [ ] Nach der Auswahl ein neues Fence-Placeable mit einem unabhängigen
  Standardabschnitt am Kamera-/Terrain-Spawnpunkt erstellen.
- [ ] Abhängigkeiten, Backup, Konfliktschutz, Vorschau und Auswahl wie bei den
  bestehenden Creator- und Zaunaktionen behandeln.

Abnahme:

- Ein neuer Zaun lässt sich ohne Umweg über die allgemeinen `Add Placeable`-Aktionen
  auswählen und einfügen.
- Bestehende Add-Placeable-Abläufe für Nicht-Zaun-Placeables bleiben unverändert.

### 11. Zweck von `Load Selected Preview` überprüfen

- [ ] Sämtliche Fälle dokumentieren, in denen eine ausgewählte Vorschau bewusst
  nicht automatisch geladen wird oder manuell neu erzeugt werden muss.
- [ ] Den Button nur entfernen, wenn automatisches Laden und Fehlerwiederherstellung
  alle bisherigen Anwendungsfälle abdecken.
- [ ] Falls die Aktion erforderlich bleibt, Bezeichnung und Platzierung an ihren
  tatsächlichen Zweck anpassen.

Abnahme:

- Es gibt keinen redundanten Button; ein notwendiger manueller Wiederherstellungs-
  oder Ladepfad bleibt jedoch erreichbar.

### 12. Präfix der Konsolenausgaben vereinheitlichen

- [ ] Das Präfix `ModPlaceableToolkit:` in eigenen Konsolenausgaben durch `[MPT]`
  ersetzen.
- [ ] `print`, `printWarning`, `printError` und Dialog-Protokollierung gemeinsam
  prüfen; fremde Meldungen und fachliche Statuszeilen nicht verändern.
- [ ] Sicherstellen, dass keine eigenen Ausgaben mit dem alten Präfix verbleiben.

Abnahme:

- Alle Toolkit-eigenen Konsolenmeldungen beginnen einheitlich mit `[MPT]`.

## Empfohlene Umsetzungsreihenfolge

1. Auswahlvertrag und gezielte Tree-Aktualisierung gemeinsam korrigieren.
2. Den offenen T70-Nachtest für neue Zaunabschnitte und Gates vollständig im GE
   abschliessen.
3. Restriktionen prüfen und danach automatische Vorschauaktualisierung sowie
   Scenegraph-Auswahl umsetzen.
4. Den Fence-Tab festlegen und danach Toolbar sowie Katalogdialoge überarbeiten.
5. Richtungswechsel, neuen Fence-Katalog und Konsolenpräfix als getrennte,
   reviewbare Änderungen umsetzen.
