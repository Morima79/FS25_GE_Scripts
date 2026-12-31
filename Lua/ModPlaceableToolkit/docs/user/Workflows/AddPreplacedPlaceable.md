# Preplaced-Placeable hinzufügen

[English](../en/Workflows/AddPreplacedPlaceable.md)

Dieser Workflow erstellt ein echtes Preplaced-Objekt direkt im Scenegraph der Map und ergänzt den zugehörigen `isPreplaced`-Eintrag in der `placeables.xml`.

[Zur Workflow-Übersicht](../Workflows.md)

## Reference oder Import

| Aktion | Verhalten | Geeignet, wenn |
|---|---|---|
| **Add Placeable (Reference)** | Bindet die I3D als Referenz ein. Die Quelldatei bleibt ausserhalb der Map-I3D. | die externe oder mapinterne I3D weiterhin als gemeinsame Quelle verwendet werden soll. |
| **Add Placeable (Import)** | Importiert die Geometrie vollständig in die Map-I3D. | das Objekt unabhängig von der ursprünglichen I3D innerhalb der Map bearbeitet werden soll. |

Beide Varianten erstellen ein echtes `preplaced_*`-Objekt. Dies ist keine temporäre Vorschau.

## Voraussetzungen

- Die Ziel-Transformgroup im Scenegraph ist bekannt.
- Die gewünschte Placeable-XML stammt aus der aktuellen Map oder dem Basegame.
- Die Map kann nach dem Vorgang gespeichert werden.

## Preplaced-Placeable erstellen

1. Wähle im Scenegraph genau die Transformgroup aus, unter der das neue Objekt angelegt werden soll.
2. Öffne im Toolkit den Reiter **Placeables**.
3. Wähle **Add Placeable (Reference)** oder **Add Placeable (Import)**.
4. Prüfe den im Dialog genannten Scenegraph-Parent und bestätige ihn nur, wenn er korrekt ist.
5. Wähle die Placeable-XML aus der Map oder dem Basegame.
6. Warte, bis das neue Objekt im Scenegraph platziert wurde.
7. Bei einem Stall mit konfiguriertem Zaun wählst Du danach **Standard fence**, **Start/end pieces** oder **Without fence**. **Abbrechen** oder Schliessen verwirft den angefangenen Stall mitsamt seinem neuen Szenenknoten.
8. Warte, bis Objekt und gewählte Zaunvariante gespeichert und im Toolkit-Baum ausgewählt wurden.
9. Speichere die Map im GIANTS Editor.

Ist vor dem Start bereits ein Preplaced-Objekt oder eines seiner Kinder ausgewählt, verwendet das Toolkit dessen direkten Parent und weist im Bestätigungsdialog darauf hin.

## Automatisch ausgeführte Änderungen

Das Toolkit:

- erstellt einen echten Scenegraph-Node mit Namen `preplaced_*`,
- setzt `Placeable.onCreate` und die erforderlichen offiziellen Benutzerattribute,
- erzeugt eine eindeutige `uniqueId`,
- setzt `boughtWithFarmlandOverwrite="true"`,
- erstellt vor dem XML-Schreiben ein Backup,
- ergänzt den passenden `isPreplaced`-Eintrag in der `placeables.xml`.

Bei einem Stall mit `husbandry.fence` verwendet **Standard fence** sämtliche in der Stall-XML konfigurierten Abschnitte und Gebäudeanker. **Start/end pieces** behält feste Abschnitte bei und erzeugt am anpassbaren Zaun nur je ein kurzes Stück am Start- und Endanker. Seine Länge stammt aus der Fence-Definition (`panel#length × (2 − panels#maxScale)`) und ist deshalb nicht fest auf `2 m` gesetzt. **Without fence** legt den Stall ohne `husbandryFence.fence.segment` an.

Beim Standardzaun passt das Toolkit innere Eckpunkte des anpassbaren Abschnitts an gültige Panellängen an. Ein direkt davor liegendes Tor erhält seine konfigurierte Breite. Die Gebäudeanker bleiben erhalten.

**Start/end pieces** ist ein Zwischenstand. Verbinde die beiden Randstücke vor dem Spielstart und führe **Daten prüfen** aus. Die Warnung `HUSBANDRY_FENCE_OPEN_STUBS` nennt den Stall. Bei einem offenen Zaun kann LS25 die begehbare Fläche für die Tiere unter Umständen nicht erzeugen.

Schlägt das Schreiben der XML fehl, entfernt das Toolkit den neu erzeugten Scenegraph-Node wieder.

## Speichern und kontrollieren

Der Transform eines echten Preplaced-Objekts gehört zur Map-I3D. **Save Selected Changes** schreibt deshalb dessen Position und Rotation nicht in die `placeables.xml`.

Kontrolliere nach dem Vorgang:

- Das Objekt befindet sich unter der bestätigten Transformgroup.
- Scenegraph-Node und XML-Eintrag besitzen dieselbe `uniqueId`.
- Der XML-Eintrag enthält `isPreplaced="true"`.
- Die Map wurde gespeichert.
- Nach erneutem Öffnen der Map wird das Objekt erkannt und nicht dupliziert.

![Der Dialog schlägt die übergeordnete Gruppe preplacedPlaceables vor](../images/13ConfirmPreplacedParent.jpg)

![Die neue Referenz rainBarrelPump erscheint als PREPLACED READY mit bearbeitbaren Objektdetails.](../images/14AddedPreplaced.jpg)

Wähle die neue Hauptgruppe in der Liste aus. Bei **PREPLACED READY** und aktiven Objektdetails kannst du die Metadaten sofort bearbeiten. Nur die Hauptgruppe trägt die neue XML-ID. Das Modell unter `placeable` darf diese ID nicht wiederholen.

Bei **MEHRDEUTIG** (**AMBIGUOUS**) führe **Daten prüfen** aus. Bei älteren Importen bietet der Dialog **Doppelte Modell-ID entfernen?** an, die zusätzliche ID am Modell zu entfernen. Prüfe die Namen und Nummern beider Knoten. **Nein** lässt beide Knoten unverändert. **Ja** erhält die ID der Hauptgruppe und den XML-Eintrag. Prüfe die Daten erneut, speichere die Karte im GE und öffne sie wieder. Wiederhole den Vorgang für weitere betroffene Objekte. Ohne Reparaturangebot prüfst du die gemeldeten Knoten vor dem Bearbeiten von Hand.
