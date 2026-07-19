# Erweiterung des Standard Placeable Toolkit

Dieses Skript erweitert das **GIANTS Placeable Toolkit** im **GIANTS Editor (FS25)**, damit Sie **Mod-Placeables** als Referenz importieren und anschließend die **Position/Rotation** komfortabel in die **Map-`placeables.xml`** übernehmen können.

Der Fokus liegt auf einem stabilen, "mapperfreundlichen" Workflow:

- Referenz-Objekte landen unter `ModPlaceableToolkit_Temporary/Mods/<ModName>`
- Einträge in `placeables.xml` werden über `uniqueId` wiedergefunden
- Bei bestehenden Einträgen werden **nur `position` und `rotation`** überschrieben, damit **Sub-Tags** (z. B. `customImage`, spätere Erweiterungen) unangetastet bleiben

---

## Ziele

- Mod-Placeable-XML auswählen und automatisch:
  - Wrapper-Node erstellen und die korrekte I3D **als Referenz** laden
  - Benutzerattribute setzen (für spätere Updates)
  - Eintrag in der Map-`placeables.xml` anlegen
- **Position/Rotation** aus dem Editor in `placeables.xml` aktualisieren
- Einstellung für das Verzeichnis mit entpackten Mods (`modExtractFolder`)
- Optionaler "Entpacken"-Button (nur, wenn die Editor-API eine passende `Files.*unzip*` Funktion bereitstellt)
- Prüft in der `modDesc.xml` ob alle erforderlichen Dependencies eingetragen sind.

---

## Voraussetzungen

- Farming Simulator 25 + GIANTS Editor (passende Version)
- Empfehlung: Versionsverwaltung (Git) oder mindestens Backups der `placeables.xml`

---

## Installation

1. Skriptdatei (z. B. `ModPlaceableToolkit.lua`) in Ihren Editor-Scripts-Ordner legen (entsprechend Ihrer Tool-Struktur).
2. Settings-Datei (z. B. `placeableToolkit.xml`) neben/unterhalb der anderen Toolkit-Settings ablegen.
3. Im GIANTS Editor das Toolkit öffnen und die Pfade in den Settings einmalig setzen.

---

## Einstellungen (Settings XML)

Typische relevante Keys (Bezeichner können je nach Ihrer Script-Version abweichen):

- `placeablesConfigFilename`  
  Pfad zur **Map/Config `placeables.xml`** (nicht Savegame).
- `modExtractFolder`  
  **Wichtig:** Root-Ordner, in dem Mods **entpackt** liegen sollen, Struktur:

  ```txt
  <modExtractFolder>/<ModName>/.../placeable.xml
  ```

  Beispiel:

  ```txt
  D:/FS25/ModDevelopment/ExtractedMods/FS25_MachineBarn/machineBarn.xml
  ```

---

## Workflow (empfohlen): Mod manuell entpacken, dann XML auswählen

1. Mod-ZIP extern entpacken (Explorer / 7-Zip) nach:

   ```txt
   <modExtractFolder>/<ModName>/
   ```

2. Im Toolkit: **Import Mod Placeable (XML auswählen)**  
   → Sie wählen die gewünschte Placeable-XML aus dem entpackten Mod.
3. Das Tool erzeugt:
   - temporären Root `ModPlaceableToolkit_Temporary`, falls noch nicht vorhanden
   - Wrapper-Node `mptPreview_<name>` mit I3D-Referenz
   - Benutzerattribute am Wrapper:
     - `uniqueId` (Join-Key)
     - `modName`
     - `modPlaceableXml` (relativer Pfad im Mod, z. B. `xml/garageWood4er.xml`)
     - `mptTemporary`, `mptPreviewOnly` und `mptSourceType`
4. Im GIANTS Editor ausrichten (verschieben/rotieren).
5. **Update Position/Rotation** ausführen  
   → schreibt die Werte in die Map-`placeables.xml`.

---

## Optional: Entpacken per Button (nur wenn unterstützt)

Einige Editor-Versionen stellen ZIP-Funktionen über `Files.*` bereit. Falls verfügbar, kann ein Button die ZIP in:

```txt
<modExtractFolder>/<ModName>/
```

entpacken.

Hinweis: In vielen Editor-Umgebungen ist `os.execute` aus Sicherheitsgründen nicht verfügbar. Deshalb ist das Entpacken aus Lua **nicht garantiert** und wird im Zweifel sauber mit einer Meldung abgebrochen.

---

## Verhalten beim Schreiben der `placeables.xml`

- Das Tool verwendet `XMLFile.load(...):save()` (GIANTS-Standardmechanismus).
- Kommentare bleiben in der Praxis erhalten; **Leerzeilen/Formatierung** können sich ändern.
- **Attribut-Reihenfolge:** Damit die Ausgabe stabil bleibt, werden Attribute beim Erstellen **explizit in fester Reihenfolge gesetzt** (kein `pairs(attrs)`).
- Bei bereits existierendem Eintrag (gleiche `uniqueId`) werden **nur `position` und `rotation`** überschrieben. Sub-Tags bleiben erhalten.
- `Sync all` erstellt vor dem ersten Schreibzugriff ein Backup `placeables_bak_<timestamp>.xml` und meldet anschließend `updated`, `unchanged`, `skipped` und `failed`.
- Der Validate-Button führt ausschließlich einen read-only Scan aus. Reparaturen benötigen eine separate Einzelbestätigung.

## Pfad- und Parent-Auflösung

- Placeable-Pfade werden zentral für absolute Pfade, `$moddir$`, `$mapdir$`, `$dataS`/`$data` und relative Quellen aufgelöst.
- Bei Fehlern protokolliert das Toolkit alle geprüften Kandidaten, statt nur den letzten Pfad zu melden.
- `placeable.parentFile#xmlFilename` wird rekursiv mit Zyklenschutz aufgelöst.
- Child-Placeables übernehmen die Parent-I3D; über `parentFile.attributes.set` konfigurierte `deletedNodes` werden aus der Vorschau entfernt.
- ZIP-Pfade werden erst verwendet, nachdem der rein lesende Capability-Test XML- und I3D-Zugriff bestätigt hat. Das Toolkit entpackt keine ZIP-Dateien.

## Zentrale Übersicht

Die Phase-4-Oberfläche zeigt Quellenfilter und Placeables nebeneinander. Die Toolbar trennt `Reload XML`, `Load Preview`, `Sync selected`, `Sync all`, `Clear Preview Nodes`, Validierung und Dependency-Prüfung. Eine Auswahl springt über ihren Runtime-Schlüssel zum geladenen Preview-Node; nicht geladene Einträge bleiben mit Warn- oder Fehlerstatus sichtbar.

Beim Start lädt das Toolkit alle auflösbaren Einträge aus der konfigurierten `placeables.xml`. Nicht-Preplaced-Einträge landen unter `ModPlaceableToolkit_Temporary`; echte Preplaced-Einträge werden im bestehenden Scenegraph gesucht und nicht dupliziert. Fehlende oder doppelte `uniqueId` verhindern das Laden nicht: Die UI verwendet dafür einen temporären Runtime-Schlüssel. Ein sicherer XML-Sync benötigt weiterhin eine eindeutige `uniqueId`.

Die Dependency-Prüfung ergänzt fehlende Mod-Abhängigkeiten und schließt die eigene Map-Mod-ID aus. Ungenutzte Dependencies werden nur gemeldet und nicht automatisch entfernt.

Beispiel (neu erstellt):

```xml
<placeable modName="FS25_WoodShelterSet"
           filename="$moddir$FS25_WoodShelterSet/xml/garageWood4er.xml"
           uniqueId="placeabled7dfd7f2bb91ca3191a7cb3b4be6a6fd"
           position="78.928 57.56 374.51"
           rotation="0.00 60.00 0.00"
           boughtWithFarmlandOverwrite="true"/>
```

---

## Hinweise für die Veröffentlichung der Map

- `ModPlaceableToolkit_Temporary` dient nur als Editor-Vorschau und wird mit `excludeFromSave` geschützt.
- Vor Release **Clear Temporary Preview Nodes** ausführen.
- **Validate Release State** muss anschließend melden, dass weder temporäre noch alte `ModPlaceables`-Vorschauen vorhanden sind.
- Echte GIANTS-Preplaced-Nodes mit Präfix `preplaced_` werden nicht entfernt.

---

## Troubleshooting

- **`placeables.xml` ist gesperrt / lässt sich nicht speichern:**  
  Editor schließen, Datei im Editor/Explorer prüfen, ggf. aus Backup wiederherstellen.
- **Rotation "stimmt nicht":**  
  Intern liefert `getWorldRotation()` Radiant; in der XML wird in Grad geschrieben → sicherstellen, dass umgerechnet wird.
- **ZIP-Entpacken funktioniert nicht:**  
  Wahrscheinlich keine `Files.*unzip*` Funktion verfügbar und `os.execute` gesperrt → manuell entpacken.

---

## Lizenz / Nutzung

Interne Projekt-/Modding-Nutzung. Bitte beachten Sie die GIANTS EULA und die Lizenzbedingungen der verwendeten Mods.
