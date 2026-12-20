# Historie des Zaunmodells – ModPlaceableToolkit

Dieser Rückblick dokumentiert die Umstellung vom früheren Punktmodell und Zwischenstände aus August 2026. Aktuelle Regeln stehen in der [Zaunspezifikation](../FenceTechnicalSpecification.md). Das [Release-Protokoll T77–T87](ManualTestChecklist_T77-T87.md) enthält die späteren GE-Nachtests.

## Migration vom bisherigen Punktmodell

Folgende bereits begonnene Arbeiten bleiben fachlich verwendbar:

- Erkennung und farbliche Darstellung überlagerter Abschnitte,
- unterschiedliche Umrandungsbreiten für deckungsgleiche Geometrie,
- stabilisierte Auswahl eines neu aufgebauten Gates,
- Gate-Schutz für Breite, Skalierung und X-/Z-Neigung,
- atomare XML-Transaktionen und exakte Konfliktprüfung.

Folgende Ansätze werden durch dieses Modell ersetzt:

- ein gemeinsamer Kontrollpunkt für `start/start`,
- ein gemeinsamer Kontrollpunkt für `end/end`,
- vollständige Sperre aller Seiten einer echten Dreiweg-Verzweigung,
- atomare Mehrseiten-Speicherung über Zaunabschnittgrenzen hinweg,
- die Annahme, dass ein räumlicher Cluster genau einem logischen Punkt entspricht.

## GE-Zwischenabnahmen vom August 2026

Die Implementierung mit gerichteten Serien, eigenen Preview-Roots, getrennten Berührungs- und Verzweigungspunkten, serienbegrenzter Bewegung, geschlossenen Abschnitten und starren Gates ist im realen GIANTS Editor abgenommen. Der Referenzlauf vom 2026-08-26 endete mit `41 bestanden, 0 fehlgeschlagen, 0 übersprungen`.

Am 2026-08-27 bestätigte ein erster realer `Save Selected Changes`-Fall nach vollständigem GE-Neustart den Merge von sechs und einem Segment zu sieben Segmenten, den Erhalt der Zielidentität, das Entfernen des Quell-Eintrags und die Auswahlwiederherstellung am neuen Joint; der Smoke-Test endete mit `42/0/0`. Gleichstand, `Save All Changes`, Negativ- und Gate-Randfälle blieben zu diesem Zeitpunkt offen.

## Aufgehobene Einschränkungen

- Zulässige offene Änderungen blockieren `Insert Segment`, `Insert Gate`, `Insert New Fence Section` und `Reverse Fence Section` nicht mehr pauschal. Der betroffene Fence wird zuerst atomar gespeichert und die Auswahl über stabile Segmentseiten beziehungsweise den Serienschlüssel wiederhergestellt.
- Das unmittelbar zu löschende Zaunelement wird nicht mehr vorsorglich gespeichert. Andere offene Änderungen desselben Placeables bleiben über den partiellen Speicher- und Neuaufbaupfad geschützt.
- Das letzte Segment eines normalen temporären Fence-Placeables wird nicht mehr als unlöschbar gemeldet; die Aktion löscht stattdessen das vollständige Fence-Placeable atomar. Stallzäune und echte Preplaced-Placeables bleiben von dieser Ausnahme ausgeschlossen.
- Ein Zaunabschnitt mit Gate kann umgekehrt werden, weil Start und Ende jedes vollständigen Segment-Teilbaums atomar getauscht werden.
- Die Verbindung ist nicht mehr auf unterschiedliche Zaunserien beschränkt.
- Der Höhenunterschied Y zählt nicht mehr zur 0,5-m-Verbindungstoleranz.
- Das Einschnappen wird nicht mehr erst beim Speichern sichtbar, sondern bereits durch die automatische Vorschauaktualisierung.
- Eine temporär geöffnete, unveränderte Stelle kann ausdrücklich wieder geschlossen werden.

Die aktuelle Quellprüfung fand keine weitere Sperre, deren Schutzgrund durch die vorhandenen atomaren Speicher-, Identitäts- oder Wiederherstellungspfade entfallen ist. Insbesondere bleiben die Parent-, Preplaced-, Stallzaun-, Gate-, Mehrdeutigkeits- und Quelldatenregeln auf den jeweils gefährlichen Fall begrenzt.
