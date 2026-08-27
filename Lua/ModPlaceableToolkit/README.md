# Erweiterung des Standard Placeable Toolkit

Das **ModPlaceableToolkit** erweitert das GIANTS Placeable Toolkit im **GIANTS Editor für Farming Simulator 25**. Es stellt Placeables, Zäune, RiceFields und echte Preplaced-Placeables in einer gemeinsamen Arbeitsansicht bereit und synchronisiert freigegebene Änderungen kontrolliert mit der Map-`placeables.xml`.

## Funktionsumfang

- Basegame-, Map- und Mod-Placeables als temporäre Vorschauen laden und positionieren
- Mod-Placeables sowie referenzierte oder importierte Preplaced-Placeables hinzufügen
- konfigurierte Placeables aus einem Savegame übernehmen
- Placeable-Metadaten und Zaunstrukturen bearbeiten
- Daten, `uniqueId`-Zuordnungen und Mod-Dependencies prüfen
- XML-Änderungen mit Backup, Konfliktprüfung und Nachverifikation speichern

## Voraussetzungen und Installation

- Farming Simulator 25 und eine dazu passende Version des GIANTS Editors
- Der vollständige Ordner `ModPlaceableToolkit` im Editor-Scripts-Ordner; `ModPlaceableToolkit.lua` und `MPTModules` müssen ihre relative Struktur behalten
- Empfohlen: Versionsverwaltung oder eine zusätzliche Sicherung der Map

Die Einrichtung und der erste Arbeitsablauf sind in [Erste Schritte](docs/user/GettingStarted.md) beschrieben.

## Dokumentation

### Benutzerdokumentation

- [Erste Schritte](docs/user/GettingStarted.md)
- [Benutzeroberfläche](docs/user/UserInterface.md)
- [Arbeitsabläufe](docs/user/Workflows.md)
- [Fehlerbehebung](docs/user/Troubleshooting.md)

### Technische Dokumentation

- [Technische Spezifikation des Toolkits](docs/techSpec/TechnicalSpecification.md)
- [Technische Spezifikation der Zaunbearbeitung](docs/techSpec/FenceTechnicalSpecification.md)
- [Aktuelle Restriktionen](docs/techSpec/Restrictions.md)
- [Offene Aufgaben und Prüfungen](docs/techSpec/Tasks.md)
- [Changelog](CHANGELOG.md)

Die technischen Details zu Konfiguration, Modulstruktur, Identitätsmodell, Pfadauflösung, Scenegraph, XML-Transaktionen, Validierung und Dependencies werden ausschliesslich in den technischen Spezifikationen gepflegt.

## Entwicklung und Prüfung

Der statische Referenzcheck wird vom Repository-Root ausgeführt:

```powershell
.\PowerShell\Tests\Test-ModPlaceableToolkitReferences.ps1
```

Die visuelle Prüfung der Toolkit-Dialoge erfolgt im GIANTS Editor mit `Lua/Testing/TestMPTDialogs.lua`.

## Lizenz / Nutzung

Interne Projekt- und Modding-Nutzung. Beachte die GIANTS EULA und die Lizenzbedingungen der verwendeten Mods.
