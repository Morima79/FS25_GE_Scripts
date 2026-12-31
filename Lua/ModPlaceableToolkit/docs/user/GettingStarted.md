# Erste Schritte mit dem ModPlaceableToolkit

[English](en/GettingStarted.md)

Das **ModPlaceableToolkit** erweitert das GIANTS Placeable Toolkit für den **GIANTS Editor (FS25)**. Es unterstützt Dich dabei, Placeables einer Map zu laden, zu positionieren, zu prüfen und kontrolliert mit der `placeables.xml` zu synchronisieren.

Dieses Kapitel beschreibt den grundlegenden Einstieg. Weiterführende Funktionen wie Preplaced-Placeables, Zaunbearbeitung, Savegame-Import, Validierung und Debug-Funktionen werden in separaten Dokumenten beschrieben.

## Voraussetzungen und Installation

Du benötigst Farming Simulator 25, den GIANTS Editor 10 und eine bearbeitbare FS25-Map mit gültiger `modDesc.xml`. Das Toolkit wurde mit GIANTS Editor 10.0.14 geprüft.

1. Entpacke das Toolkit-ZIP in einen Ordner `ModPlaceableToolkit` im Skriptordner des Editors. Bei einer Installation aus dem Quellcode kopierst Du den vollständigen Toolkit-Ordner.
2. Prüfe, dass `ModPlaceableToolkit.lua` und die Ordner `MPTModules` und `l10n` direkt darin liegen.
3. Starte den Editor neu, öffne die I3D-Datei Deiner Map und wähle **Mod Placeable Toolkit** im Menü **Skripte**. Je nach Installation liegt der Eintrag in einem Untermenü.
4. Warte auf die Statusmeldung zum Laden der Vorschauen. Prüfe, ob oben die richtige **Map placeables XML** angezeigt wird.

![Toolkit-Fenster nach dem Laden der Map und der Vorschauen](images/01ToolkitOverview.jpg)

## Pfade beim ersten Start prüfen

| Anzeige im Toolkit | Was Du prüfst |
|---|---|
| **Map placeables XML** | Das Toolkit ermittelt die Datei über die `modDesc.xml` der offenen Map. Verwende **Browse XML** bei Bedarf für die Placeable-Konfiguration dieser Map. Für die XML eines Spielstands ist der [Savegame-Import](Workflows/ImportSavegamePlaceables.md) vorgesehen. |
| **Mods Folder** | Wähle mit **Select Mod Folder** den gemeinsamen übergeordneten Ordner der Mod-ZIPs und entpackten Mods, zum Beispiel `D:/FS25/Mods/` mit `FS25_MachineBarn.zip` oder `FS25_MachineBarn/`. Dein eigener Pfad hat Vorrang. Ohne Einstellung sucht das Toolkit nach `Documents/My Games/FarmingSimulator2025/mods/`. Wähle bei nicht erkannter Umleitung den Ordner manuell. |
| **Backup folder** | Mit **Backup Folder** legst Du den Sicherungsordner fest. Ohne eigene Einstellung liegen die Sicherungen neben der aktiven `placeables.xml`. |

Das Toolkit speichert die Einstellungen pro Map in `%LOCALAPPDATA%\ModPlaceableToolkit\modPlaceableToolkit.xml`. Fehlt die gemeinsame Datei, übernimmt es beim Start die Einstellungen aus dem aktuellen Editorordner. Starte das aktualisierte Toolkit deshalb vor dem GE-Update einmal in der bisherigen Version. Die temporären Vorschauen findest Du im Scenegraph unter `ModPlaceableToolkit_Temporary`.

### Externe Arbeitskopie öffnen

Wähle **XML wählen** und gib im Windows-Dateidialog den vollständigen Pfad mit Rückwärtsschrägstrichen ein, etwa `D:\Entwurf\Objekte Hof.xml`, oder wähle die Datei über die Liste. Hat die Arbeitskopie keine eigene `modDesc.xml`, bestätige den Wechsel für diese Sitzung. Speichern ändert direkt die Arbeitskopie. Die Abhängigkeiten der offenen Karte bleiben unverändert. Beim Schliessen entfernt das Toolkit die temporären Vorschauen der Arbeitskopie. Beim nächsten Toolkit-Start gilt wieder die bisherige Karten-XML.

Eine XML unter einer anderen `modDesc.xml` öffnest Du mit der zugehörigen Karte. Für Spielstände verwende **Spielstand importieren**.

## Ein Placeable positionieren und speichern

1. Wähle im Toolkit-Baum eine normale, geladene Vorschau. **Jump to** springt im Editor zum ausgewählten Objekt.
2. Verschiebe oder rotiere es mit den GE-Transformwerkzeugen. Kontrolliere die Position in der 3D-Ansicht.
3. Wähle **Save Selected Changes**. Prüfe die Statuszeile sowie den XML-Eintrag und das Backup nach dem Schreibvorgang.
4. Entferne die temporären Vorschauen bei Bedarf mit **Clear All Previews**. Wähle im Rückfragedialog bewusst, wie mit noch offenen Änderungen umzugehen ist. Speichere die Map-I3D im Editor, falls Du auch den dauerhaften Scenegraph geändert hast.

![Ausgewählte Pumpenvorschau mit GE-Transform-Gizmo](images/07PositionPlaceable.jpg)

Für mehrere Objekte und echte Preplaced-Placeables gelten die Schritte unter [Placeables positionieren und speichern](Workflows/PositionAndSavePlaceables.md).

## Nächste Schritte

- [Benutzeroberfläche und Bedienelemente](UserInterface.md)
- [Mod-Placeable hinzufügen](Workflows/AddModPlaceable.md)
- [Zäune und Stallzäune bearbeiten](Workflows/EditFences.md)
- [Alle Arbeitsabläufe](Workflows.md)
- [Fehlerbehebung](Troubleshooting.md)
