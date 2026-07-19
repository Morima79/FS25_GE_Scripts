# FS25-Map zu GitHub hinzufügen

Diese Anleitung beschreibt, wie eine bereits vorhandene Farming-Simulator-25-Map als eigenes GitHub-Repository eingerichtet wird.

Die empfohlene Projektstruktur basiert auf einem separaten Projektordner mit einem Unterordner `mod`, der ausschließlich den später auslieferbaren Mod-Inhalt enthält.

## 1. Zielstruktur festlegen

Beispiel:

```text
D:\LS25Workspace\Projects\FS25_LearningMap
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
D:\LS25Workspace\References\Maps\FS25_LearningMap
```

Erstelle den neuen Projektordner:

```powershell
New-Item `
    -ItemType Directory `
    -Path 'D:\LS25Workspace\Projects\FS25_LearningMap' `
    -Force
```

Erstelle die Unterordner:

```powershell
$projectPath = 'D:\LS25Workspace\Projects\FS25_LearningMap'

'build', 'docs', 'mod', 'temp', 'tools' | ForEach-Object {
    New-Item `
        -ItemType Directory `
        -Path (Join-Path $projectPath $_) `
        -Force | Out-Null
}
```

Kopiere anschließend den vollständigen Map-Inhalt nach:

```text
D:\LS25Workspace\Projects\FS25_LearningMap\mod
```

Beispiel:

```powershell
Copy-Item `
    -Path 'D:\LS25Workspace\References\Maps\FS25_LearningMap\*' `
    -Destination 'D:\LS25Workspace\Projects\FS25_LearningMap\mod' `
    -Recurse `
    -Force
```

Prüfe danach, ob diese Datei vorhanden ist:

```text
D:\LS25Workspace\Projects\FS25_LearningMap\mod\modDesc.xml
```

## 3. Leeres Repository auf GitHub erstellen

Öffne GitHub und erstelle ein neues Repository.

Empfohlene Einstellungen:

- Repository-Name: `FS25_LearningMap`
- Sichtbarkeit: zunächst `Private`
- Keine README-Datei erzeugen
- Keine `.gitignore` erzeugen
- Keine Lizenz auswählen

Das Repository sollte vollständig leer erstellt werden.

Dadurch vermeidest Du beim ersten Push unnötige Merge-Konflikte.

## 4. Lokales Git-Repository initialisieren

Öffne PowerShell im Projektordner:

```powershell
Set-Location 'D:\LS25Workspace\Projects\FS25_LearningMap'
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

## 5. `.gitignore` anlegen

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
*.cache
*.dynlod
```

## 6. README-Datei anlegen

Erstelle im Projektstamm:

```text
README.md
```

Beispiel:

```markdown
# FS25 Learning Map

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

## 7. Dateien für den ersten Commit prüfen

Füge zunächst alle Dateien zur Staging Area hinzu:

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

## 8. Ersten Commit erstellen

Erstelle den ersten Commit:

```powershell
git commit -m "Initial import of FS25 Learning Map"
```

Prüfe anschließend:

```powershell
git status
```

Erwartete Ausgabe:

```text
nothing to commit, working tree clean
```

## 9. GitHub-Repository als Remote hinzufügen

GitHub zeigt nach dem Erstellen des leeren Repositories die Repository-URL an.

Beispiel mit HTTPS:

```powershell
git remote add origin https://github.com/DEIN-BENUTZERNAME/FS25_LearningMap.git
```

Prüfe den Remote:

```powershell
git remote -v
```

Erwartetes Schema:

```text
origin  https://github.com/DEIN-BENUTZERNAME/FS25_LearningMap.git (fetch)
origin  https://github.com/DEIN-BENUTZERNAME/FS25_LearningMap.git (push)
```

## 10. Projekt zu GitHub übertragen

Übertrage den Hauptbranch:

```powershell
git push -u origin main
```

Die Option `-u` verknüpft den lokalen Branch `main` dauerhaft mit `origin/main`.

Spätere Push-Vorgänge benötigen dann nur noch:

```powershell
git push
```

## 11. Repository in VS Code öffnen

Öffne das Projekt:

```powershell
code 'D:\LS25Workspace\Projects\FS25_LearningMap'
```

VS Code sollte das Git-Repository automatisch erkennen.

Im Bereich **Source Control** sollten keine uncommitteten Dateien mehr angezeigt werden.

## 12. Teständerung durchführen

Ändere beispielsweise die `README.md` oder ergänze eine Datei unter `docs`.

Danach:

```powershell
git status
git add .
git commit -m "Add project documentation"
git push
```

Prüfe anschließend auf GitHub, ob der neue Commit sichtbar ist.

## 13. Empfohlener Arbeitsablauf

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

## 14. Typische Fehler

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
D:/LS25Workspace/Projects/FS25_LearningMap
```

Nicht:

```text
D:/LS25Workspace/Projects/FS25_LearningMap/mod
```

### Große oder temporäre Dateien wurden bereits committed

Nur aus dem Git-Index entfernen:

```powershell
git rm -r --cached build temp logs
git commit -m "Remove generated files from repository"
git push
```

Die Dateien bleiben lokal erhalten, sofern sie weiterhin auf der Festplatte vorhanden sind.

### Remote wurde falsch eingetragen

Prüfen:

```powershell
git remote -v
```

Korrigieren:

```powershell
git remote set-url origin https://github.com/DEIN-BENUTZERNAME/FS25_LearningMap.git
```

## 15. Empfohlene Endstruktur

```text
D:\LS25Workspace\Projects\FS25_LearningMap
├─ .git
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
