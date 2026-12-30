# FS25 GE Scripts

[English](README.md)

Werkzeuge zur Bearbeitung und Pflege von Farming-Simulator-25-Karten im GIANTS Editor.

## ModPlaceableToolkit für GIANTS Editor 10

**[ModPlaceableToolkit herunterladen – aktuelle Version (ZIP)](https://github.com/Morima79/FS25_GE_Scripts/releases/latest/download/FS25_GEScript_ModPlaceableToolkit_prefab.zip)**

Mit dem [ModPlaceableToolkit](Lua/ModPlaceableToolkit/README.de.md) bearbeitest Du Placeables und Zäune direkt auf Deiner Karte.

- **Placeables positionieren** – Lade Objekte aus dem Grundspiel, der Karte, Mod-ZIPs oder entpackten Mods als temporäre Vorschau und richte sie im Editor aus.
- **Aus einem Spielstand importieren** – Importiere unterstützte Placeables mit ihrer im Spiel gewählten Konfiguration.
- **Objekte fest einbauen** – Lege Placeables aus dem Grundspiel oder der Karte als Preplaced-Objekte in der Karten-I3D an.
- **Zäune und Tore bearbeiten** – Erstelle Zaunabschnitte, verschiebe Zaunpunkte und füge Tore ein. Auch Stallzäune lassen sich anpassen.
- **XML-Gruppen bearbeiten** – Verschiebe Placeables und XML-Kommentare innerhalb eines Abschnitts oder zwischen Gruppen. Erstelle, bearbeite und lösche Kommentare in derselben Vorschau.
- **Daten prüfen und speichern** – Prüfe eindeutige IDs und Mod-Abhängigkeiten. Beim Speichern der `placeables.xml` prüft das Toolkit auf Konflikte, erstellt eine Sicherung und kontrolliert das Ergebnis.

[Installation](Lua/ModPlaceableToolkit/README.de.md#voraussetzungen-und-installation) · [Erste Schritte](Lua/ModPlaceableToolkit/docs/user/GettingStarted.md) · [Arbeitsabläufe](Lua/ModPlaceableToolkit/docs/user/Workflows.md)

![ModPlaceableToolkit im GIANTS Editor mit einem neu hinzugefügten Silo als ausgewählter Vorschau auf der Karte](Lua/ModPlaceableToolkit/docs/user/images/12AddedModPlaceable.jpg)

## Weitere Werkzeuge und Anleitungen

| Bereich | Werkzeuge |
| --- | --- |
| Mods und Kartenabhängigkeiten entpacken, Texturen konvertieren und ZIP-Pakete erstellen | [PowerShell-Werkzeuge](PowerShell/README.md) |
| FS25 mit ausgeschalteter Audioausgabe und eigenem Modordner testen | [Stummes Testprofil](PowerShell/docs/HelperSkripts.md#stummes-fs25-testprofil) |
| Kartenprojekte unter Versionskontrolle halten | [GitHub-Anleitung](docs/Instructions/FS25_Map_zu_GitHub_hinzufuegen.md) |

## Lizenz

Die Morima79 Softwarelizenz 1.0 enthält die FS25-Ergänzung ([Deutsch](LICENSE.de.md), [Englisch](LICENSE)). Mit den Werkzeugen erstellte Karten und Mods darfst du gemäss der Ergänzung veröffentlichen. Für die Weitergabe der Werkzeuge selbst brauchst du grundsätzlich eine vorherige Genehmigung. [Frühere MIT-Rechte](LICENSE-MIT.txt) und Rechte Dritter bleiben bestehen.
