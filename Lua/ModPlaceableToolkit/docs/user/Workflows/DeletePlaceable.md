# Placeable löschen

[English](../en/Workflows/DeletePlaceable.md)

Dieser Workflow entfernt ein vollständiges Placeable kontrolliert aus der Map-`placeables.xml` und löscht bei einem echten Preplaced-Objekt zusätzlich dessen Scenegraph-Node.

[Zur Workflow-Übersicht](../Workflows.md)

## Voraussetzungen

- Der zu löschende Eintrag besitzt eine eindeutige `uniqueId`.
- Die Auswahl zeigt auf den Root des richtigen Placeables oder auf ein eindeutig zugeordnetes untergeordnetes Element.
- Unabhängige ungespeicherte Änderungen anderer Placeables wurden kontrolliert.

Bei **MEHRDEUTIG** (**AMBIGUOUS**) sperrt das Toolkit die Löschung. Auch ein Modell ohne `onCreate` kann die ID der Hauptgruppe wiederholen. Führe [Daten prüfen](ValidateAndRepairData.md) aus. Das Toolkit prüft die Zuordnung nach der Bestätigung und unmittelbar vor dem Schreiben erneut.

## Placeable löschen

1. Wähle das Placeable im Toolkit-Baum.
2. Öffne den Reiter **Placeables**.
3. Wähle **Delete Selected Object**.
4. Prüfe im Dialog Name, `uniqueId` und XML-Index.
5. Beachte bei einem Preplaced-Objekt den zusätzlichen Hinweis zur Scenegraph-Löschung.
6. Bestätige die Löschung.

Das Toolkit erstellt vor dem XML-Schreibzugriff ein Backup und entfernt genau den identifizierten XML-Teilbaum. Danach prüft es, ob die übrigen Einträge strukturell unverändert geblieben sind.

## Verhalten nach der Löschung

- Nur die betroffene temporäre Vorschau und ihre Hilfsvorschauen werden entfernt.
- Andere Vorschauen behalten auch ungespeicherte Transforms.
- Verschobene XML-Indizes werden über die `uniqueId` neu zugeordnet.
- Im Toolkit-Baum wird bevorzugt der nächste, andernfalls der vorherige sichtbare Eintrag ausgewählt.
- Eine nicht mehr benötigte Mod-Dependency wird nur entfernt, wenn kein anderes Placeable und kein Fahrzeug sie verwendet.

Bei einem echten Preplaced-Placeable löscht das Toolkit zusätzlich den realen Scenegraph-Node mit allen Kindern.

## Nacharbeiten

1. Speichere die Map im GIANTS Editor, wenn ein echtes Preplaced-Objekt gelöscht wurde.
2. Führe bei Bedarf **Validate Data** aus.
3. Prüfe `placeables.xml`, `modDesc.xml` und Map-I3D mit Git.
4. Öffne die Map erneut oder teste sie im Spiel, wenn das gelöschte Placeable Abhängigkeiten oder OnCreate-Funktionen besass.

> Ohne Speichern der Map kann ein gelöschtes Preplaced-Objekt nach erneutem Öffnen wieder im Scenegraph erscheinen, während sein XML-Eintrag bereits entfernt ist.

![Löschbestätigung mit Name, UniqueId und XML-Eintrag.](../images/08DeleteConfirmation.jpg)

*Löschbestätigung mit Name, UniqueId und XML-Eintrag.*
