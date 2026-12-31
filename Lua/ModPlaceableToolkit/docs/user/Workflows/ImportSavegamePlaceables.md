# Placeables aus einem Savegame importieren

[English](../en/Workflows/ImportSavegamePlaceables.md)

Dieser Workflow übernimmt noch nicht vorhandene Placeables aus einem Spielstand in die Map-`placeables.xml`. Er ist insbesondere für Placeables vorgesehen, deren Konfiguration im Spiel ausgewählt wurde.

[Zur Workflow-Übersicht](../Workflows.md)

## Voraussetzungen

- Der Spielstand wurde mit der aktuellen Map erstellt.
- Alle bestehenden Map-Placeables besitzen eindeutige `uniqueId`-Werte.
- Echte Preplaced-Scenegraph-Objekte und ihre `isPreplaced`-XML-Einträge sind synchron.
- Die aktuelle Map wurde gespeichert, bevor der Spielstand erstellt wurde.

Führe bei Unsicherheit zuerst **Validate Data** aus. Fehlen Map-IDs, ergänze sie mit **Add Missing Unique IDs**, speichere die Map und erstelle danach einen neuen Spielstand. Ein älterer Spielstand kennt die neu erzeugten IDs nicht.

## Import ausführen

1. Öffne den Reiter **Placeables**.
2. Wähle **Import Savegame**.
3. Wähle die `placeables.xml` des gewünschten Savegames.
4. Prüfe im Bestätigungsdialog insbesondere:
   - Anzahl der Map-Einträge,
   - Anzahl der Savegame-Einträge,
   - Überschneidung,
   - Anzahl der tatsächlich zu importierenden Placeables.
5. Brich ab, wenn der Spielstand nicht eindeutig zur Map gehört oder unerwartet keine Überschneidung besteht.
6. Bestätige den Import.
7. Warte auf das Neuladen der XML-Daten und Vorschauen.

Unmittelbar vor dem Schreiben prüft das Toolkit die Preplaced-Synchronisierung erneut.

## Erkennung bereits vorhandener Placeables

Generierte IDs mit `placeable...`- oder `preplaced_...`-Präfix werden über ihren abschliessenden 32-stelligen Hash verglichen. Dadurch bleibt dieselbe Identität auch nach einer Preplaced-Konvertierung erkennbar.

Benutzerdefinierte IDs ausserhalb dieses Schemas werden vollständig und exakt verglichen. Fehlende, doppelte oder mehrdeutige IDs brechen den Import vor dem Schreiben ab.

Auch ein untergeordneter Knoten ohne `onCreate` kann eine vorplatzierte ID doppelt belegen. Behebe den Konflikt über [Daten prüfen](ValidateAndRepairData.md), bevor du den Import neu startest.

## Änderungen beim Import

Das Toolkit:

- importiert nur tatsächlich fehlende Placeables,
- übernimmt vorhandene Sub-Tags und nicht savegamespezifische Attribute,
- entfernt `age`, `price` und `farmId` aus dem importierten Teilbaum,
- setzt am importierten Placeable `boughtWithFarmlandOverwrite="true"`,
- normalisiert Map-interne `$moddir$`-Pfade auf maprelative Pfade,
- behält echte externe Mod-Referenzen bei,
- ergänzt fehlende Mod-Abhängigkeiten,
- erstellt vor dem Schreiben ein XML-Backup.

Das Toolkit sucht ausgehend von der Ziel-XML nach der nächstgelegenen `modDesc.xml`. Das funktioniert auch bei `map/config`, `maps/mapEU/config` und eigenen Ordnerstrukturen. Nur wenn der Kartenordner, `modName` und der Modname in `$moddir$` übereinstimmen und die Datei zur Karte gehört, wird der Pfad relativ. Eine gleichnamige Datei in der Karte verändert externe Mod-Verweise nicht. Bei einem umbenannten Projektordner prüfe die Zuordnung vor dem Import.

Ein zweiter identischer Import führt zu keiner XML-Änderung und erstellt kein unnötiges weiteres Backup.

## Ergebnis kontrollieren

- Die bestätigte Anzahl fehlender Placeables wurde importiert.
- Bereits vorhandene Einträge wurden nicht dupliziert.
- Map-interne und externe Mod-Pfade sind korrekt klassifiziert.
- Erforderliche Dependencies stehen in der `modDesc.xml`.
- Die importierten Placeables und Vorschauen werden ohne neue Fehler geladen.

![Importprüfung mit den Eintragszahlen und einem Hinweis bei fehlender Übereinstimmung der IDs.](../images/09SavegameReview.jpg)

*Importprüfung mit den Eintragszahlen und einem Hinweis bei fehlender Übereinstimmung der IDs.*
