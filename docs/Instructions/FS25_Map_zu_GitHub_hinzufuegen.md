# FS25-Map zu GitHub hinzufügen

Diese Anleitung beschreibt, wie eine bereits vorhandene Farming-Simulator-25-Map als eigenes GitHub-Repository eingerichtet wird.

Die empfohlene Projektstruktur basiert auf einem separaten Projektordner mit einem Unterordner `mod`, der ausschließlich den später auslieferbaren Mod-Inhalt enthält.

## Kurzcheckliste

- [ ] Projektstruktur anlegen und die Map so nach `mod/` kopieren, dass `mod/modDesc.xml` existiert.
- [ ] Ein leeres GitHub-Repository erstellen und lokal im Projektordner Git auf `main` initialisieren.
- [ ] Git LFS einrichten und `.gitattributes` sowie `.gitignore` vor dem ersten `git add` anlegen.
- [ ] Die vorgemerkten Dateien mit `git status` und die LFS-Dateien mit `git lfs ls-files` prüfen.
- [ ] Den ersten Commit erstellen, `origin` hinzufügen und den Remote mit `git remote -v` prüfen.
- [ ] `main` hochladen, das GitHub-Repository kontrollieren und einen kleinen Test-Commit durchführen.

## 1. Zielstruktur festlegen

Beispiel:

```text
D:\FS25\Projects\FS25_ExampleMap
├─ .gitattributes
├─ .gitignore
├─ README.md
├─ build
├─ docs
├─ mod
├─ temp
└─ tools
```

Der Ordner `mod` enthält die eigentliche FS25-Mod-Struktur:

```text
mod
├─ modDesc.xml
├─ icon.dds
├─ maps
├─ placeables
├─ scripts
├─ translations
└─ ...
```

Wichtig:

- Nur der Inhalt von `mod` wird später als Mod-ZIP verpackt.
- `build`, `temp`, `logs` und andere Arbeitsordner gehören nicht in die ZIP-Datei.
- Das Git-Repository liegt im Projektordner, nicht direkt im Ordner `mod`.

## 2. Vorhandene Map in den Projektordner kopieren

Angenommen, die vorhandene Map liegt hier:

```text
D:\FS25\SourceMaps\FS25_ExampleMap
```

Erstelle den neuen Projektordner:

```powershell
New-Item `
    -ItemType Directory `
    -Path 'D:\FS25\Projects\FS25_ExampleMap' `
    -Force
```

Erstelle die Unterordner:

```powershell
$projectPath = 'D:\FS25\Projects\FS25_ExampleMap'

'backups', 'build', 'docs', 'logs', 'mod', 'sources', 'temp', 'tools' | ForEach-Object {
    New-Item `
        -ItemType Directory `
        -Path (Join-Path $projectPath $_) `
        -Force | Out-Null
}
```

Kopiere anschließend den vollständigen Map-Inhalt nach:

```text
D:\FS25\Projects\FS25_ExampleMap\mod
```

Beispiel:

```powershell
Copy-Item `
    -Path 'D:\FS25\SourceMaps\FS25_ExampleMap\*' `
    -Destination 'D:\FS25\Projects\FS25_ExampleMap\mod' `
    -Recurse `
    -Force
```

Prüfe danach, ob diese Datei vorhanden ist:

```text
D:\FS25\Projects\FS25_ExampleMap\mod\modDesc.xml
```

## 3. Leeres Repository auf GitHub erstellen

Öffne GitHub und erstelle ein neues Repository.

Empfohlene Einstellungen:

- Repository-Name: `FS25_ExampleMap`
- Sichtbarkeit: zunächst `Private`
- Keine README-Datei erzeugen
- Keine `.gitignore` erzeugen
- Keine Lizenz auswählen

Das Repository sollte vollständig leer erstellt werden.

Dadurch vermeidest Du beim ersten Push unnötige Merge-Konflikte.

## 4. Lokales Git-Repository initialisieren

Öffne PowerShell im Projektordner:

```powershell
Set-Location 'D:\FS25\Projects\FS25_ExampleMap'
```

Initialisiere Git:

```powershell
git init
```

Lege `main` als Hauptbranch fest:

```powershell
git branch -M main
```

Prüfe den Status:

```powershell
git status
```

## 5. Git LFS einrichten

FS25-Maps enthalten zahlreiche Binärdateien, die Git nicht effizient als normale Repository-Objekte verwalten kann. Dazu gehören insbesondere Texturen, Density-Maps, Shape-Dateien und Audiodateien.

Für diese Dateitypen sollte Git Large File Storage verwendet werden.

### Git LFS installieren

Prüfe zuerst, ob Git LFS verfügbar ist:

```powershell
git lfs version
```

Falls der Befehl nicht gefunden wird, installiere Git LFS. Bei einer aktuellen Git-for-Windows-Installation ist Git LFS häufig bereits enthalten.

Initialisiere Git LFS anschließend für Dein Benutzerkonto:

```powershell
git lfs install
```

Dieser Befehl muss normalerweise nur einmal pro Windows-Benutzer ausgeführt werden.

### `.gitattributes` anlegen

Erstelle im Projektstamm die Datei:

```text
.gitattributes
```

Empfohlener Inhalt:

```gitattributes
# GIANTS / Farming Simulator binary assets
*.i3d.shapes filter=lfs diff=lfs merge=lfs -text
*.grle filter=lfs diff=lfs merge=lfs -text
*.gdm filter=lfs diff=lfs merge=lfs -text
*.cache filter=lfs diff=lfs merge=lfs -text

# Textures / images
*.dds filter=lfs diff=lfs merge=lfs -text
*.png filter=lfs diff=lfs merge=lfs -text
*.jpg filter=lfs diff=lfs merge=lfs -text
*.jpeg filter=lfs diff=lfs merge=lfs -text
*.tga filter=lfs diff=lfs merge=lfs -text
*.pdn filter=lfs diff=lfs merge=lfs -text

# Audio
*.wav filter=lfs diff=lfs merge=lfs -text
*.ogg filter=lfs diff=lfs merge=lfs -text

# Archives should normally be ignored, but if committed anyway, use LFS
*.zip filter=lfs diff=lfs merge=lfs -text
```

Die Datei `.gitattributes` selbst wird normal mit Git versioniert. Sie muss deshalb vor dem ersten `git add .` vorhanden sein.

Prüfe die LFS-Regeln:

```powershell
git lfs track
```

Prüfe für eine konkrete Datei, ob die erwartete Regel greift:

```powershell
git check-attr filter -- 'mod\maps\mapEU\data\map.i3d.shapes'
```

Erwartete Ausgabe:

```text
mod/maps/mapEU/data/map.i3d.shapes: filter: lfs
```

### Umfang der LFS-Regeln abwägen

Die obige Konfiguration legt auch alle PNG- und JPEG-Dateien in Git LFS ab. Das ist für Map-Projekte nachvollziehbar, kann aber auch kleine Bilder wie Dokumentationsgrafiken oder GitHub-Screenshots erfassen.

Falls Du nur große Spielressourcen über LFS verwalten möchtest, kannst Du `*.png`, `*.jpg` und `*.jpeg` aus der Datei entfernen oder die Regeln auf den Ordner `mod` begrenzen:

```gitattributes
mod/**/*.png filter=lfs diff=lfs merge=lfs -text
mod/**/*.jpg filter=lfs diff=lfs merge=lfs -text
mod/**/*.jpeg filter=lfs diff=lfs merge=lfs -text
```

Für eine einfache, konsistente FS25-Projektstruktur ist die globale Variante jedoch leichter nachvollziehbar.

## 6. `.gitignore` anlegen

Erstelle im Projektstamm die Datei:

```text
.gitignore
```

Empfohlener Inhalt:

```gitignore
# Projektinterne Ausgaben
/build/
/logs/
/temp/

# Lokale Sicherungen
/backups/

# Temporäre Dateien
*.tmp
*.temp
*.bak
*.backup
*.autosave
*~

# GIANTS Editor und allgemeine Logs
*.i3d.tmp
*.log

# Blender-Sicherungen
*.blend1
*.blend2
*.blend@

# Betriebssystem
Thumbs.db
desktop.ini
.DS_Store

# VS Code
.vscode/*
!.vscode/extensions.json
!.vscode/settings.json

# Erzeugte Pakete
*.zip
*.sha256
```

Wichtig:

Folgende Dateitypen dürfen nicht pauschal ignoriert werden, da sie Bestandteil einer FS25-Map sein können:

```text
*.i3d
*.i3d.shapes
*.xml
*.dds
*.png
*.gdm
*.grle
*.dynlod
```

## 7. README-Datei anlegen

Erstelle im Projektstamm:

```text
README.md
```

Beispiel:

```markdown
# FS25_ExampleMap

Learning and experimentation map for Farming Simulator 25.

## Projektstruktur

- `mod/` – auslieferbarer Mod-Inhalt
- `docs/` – Dokumentation und Notizen
- `tools/` – projektspezifische Hilfsskripte
- `build/` – erzeugte Pakete und Testergebnisse
- `temp/` – temporäre Arbeitsdateien

## Build

Der Inhalt von `mod/` wird als Mod-ZIP verpackt.

## Test Runner

Die TestRunner-Ausgaben werden unter `build/test/` abgelegt.
```

## 8. Dateien für den ersten Commit prüfen

Stelle vor dem ersten Hinzufügen sicher, dass `.gitattributes` bereits vorhanden ist und Git LFS initialisiert wurde:

```powershell
git lfs install
git lfs track
```

Füge anschließend alle Dateien zur Staging Area hinzu:

```powershell
git add .
```

Prüfe anschließend genau, welche Dateien aufgenommen werden:

```powershell
git status
```

Achte insbesondere darauf, dass folgende Ordner nicht im Commit erscheinen:

```text
build
logs
temp
backups
```

Falls dort Dateien auftauchen, ist die `.gitignore` zu korrigieren.

Prüfe zusätzlich, welche Dateien Git LFS verwaltet:

```powershell
git lfs ls-files
```

Bei einem neuen Repository sollten dort beispielsweise `.dds`, `.gdm`, `.grle` und `.i3d.shapes`-Dateien erscheinen.

## 9. Ersten Commit erstellen

Erstelle den ersten Commit:

```powershell
git commit -m "Initial import of FS25_ExampleMap"
```

Prüfe anschließend:

```powershell
git status
```

Erwartete Ausgabe:

```text
nothing to commit, working tree clean
```

## 10. GitHub-Repository als Remote hinzufügen

GitHub zeigt nach dem Erstellen des leeren Repositories die Repository-URL an.

Beispiel mit HTTPS:

```powershell
git remote add origin https://github.com/DEIN-BENUTZERNAME/FS25_ExampleMap.git
```

Prüfe den Remote:

```powershell
git remote -v
```

Erwartetes Schema:

```text
origin  https://github.com/DEIN-BENUTZERNAME/FS25_ExampleMap.git (fetch)
origin  https://github.com/DEIN-BENUTZERNAME/FS25_ExampleMap.git (push)
```

## 11. Projekt zu GitHub übertragen

Übertrage den Hauptbranch:

```powershell
git push -u origin main
```

Die Option `-u` verknüpft den lokalen Branch `main` dauerhaft mit `origin/main`.

Spätere Push-Vorgänge benötigen dann nur noch:

```powershell
git push
```

## 12. Repository in VS Code öffnen

Öffne das Projekt:

```powershell
code 'D:\FS25\Projects\FS25_ExampleMap'
```

VS Code sollte das Git-Repository automatisch erkennen.

Im Bereich **Source Control** sollten keine uncommitteten Dateien mehr angezeigt werden.

## 13. Teständerung durchführen

Ändere beispielsweise die `README.md` oder ergänze eine Datei unter `docs`.

Danach:

```powershell
git status
git add .
git commit -m "Add project documentation"
git push
```

Prüfe anschließend auf GitHub, ob der neue Commit sichtbar ist.

## 14. Empfohlener Arbeitsablauf

Für normale Änderungen:

```powershell
git status
git add .
git commit -m "Kurze und eindeutige Beschreibung"
git push
```

Vor einem größeren Umbau empfiehlt sich ein eigener Branch:

```powershell
git switch -c feature/neue-kartenfunktion
```

Nach Abschluss:

```powershell
git add .
git commit -m "Add new map feature"
git push -u origin feature/neue-kartenfunktion
```

## 15. Typische Fehler

### GitHub-Repository wurde mit README erstellt

Dann sind lokales und entferntes Repository nicht mehr unabhängig voneinander leer.

Mögliche Lösung:

```powershell
git pull --rebase origin main
git push
```

Sauberer ist es jedoch, das GitHub-Repository von Anfang an leer zu erstellen.

### Falscher Ordner wurde initialisiert

Prüfe:

```powershell
git rev-parse --show-toplevel
```

Erwartet wird:

```text
D:/FS25/Projects/FS25_ExampleMap
```

Nicht:

```text
D:/FS25/Projects/FS25_ExampleMap/mod
```

### Große oder temporäre Dateien wurden bereits committed

Nur aus dem Git-Index entfernen:

```powershell
git rm -r --cached build temp logs
git commit -m "Remove generated files from repository"
git push
```

Die Dateien bleiben lokal erhalten, sofern sie weiterhin auf der Festplatte vorhanden sind.

### Binärdateien wurden vor `.gitattributes` committed

Wurden Binärdateien bereits normal committed, genügt das spätere Hinzufügen von `.gitattributes` nicht. Bereits vorhandene Git-Objekte werden dadurch nicht automatisch nach LFS verschoben.

Bei einem neuen, noch nicht veröffentlichten Repository kannst Du die Dateien aus dem Index entfernen und erneut hinzufügen:

```powershell
git rm -r --cached .
git add .
git commit --amend --no-edit
```

Prüfe danach:

```powershell
git lfs ls-files
```

Wurde die Historie bereits zu GitHub übertragen oder von anderen Personen verwendet, darf sie nicht unkoordiniert umgeschrieben werden. In diesem Fall ist eine gezielte Migration mit `git lfs migrate` erforderlich.

### Remote wurde falsch eingetragen

Prüfen:

```powershell
git remote -v
```

Korrigieren:

```powershell
git remote set-url origin https://github.com/DEIN-BENUTZERNAME/FS25_ExampleMap.git
```

## 16. Empfohlene Endstruktur

```text
D:\FS25\Projects\FS25_ExampleMap
├─ .git
├─ .gitattributes
├─ .gitignore
├─ README.md
├─ build
│  ├─ package
│  └─ test
├─ docs
├─ mod
│  ├─ modDesc.xml
│  ├─ icon.dds
│  └─ ...
├─ temp
└─ tools
   ├─ CreateMapZip.ps1
   └─ Invoke-TestRunner.ps1
```

Dabei gilt:

- `mod` wird versioniert.
- `docs` und `tools` werden versioniert.
- `build`, `temp`, `logs` und `backups` werden nicht versioniert.
- Das GitHub-Repository repräsentiert das vollständige Entwicklungsprojekt.
- Die Mod-ZIP enthält nur den Inhalt von `mod`.
