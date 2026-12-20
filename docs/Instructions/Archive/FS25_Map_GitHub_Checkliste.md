# FS25-Map zu GitHub hinzufügen – Checkliste

> Archivierte Fassung. Die aktuelle Kurzcheckliste steht im [Map-Leitfaden](../FS25_Map_zu_GitHub_hinzufuegen.md#kurzcheckliste).

- [ ] Projektordner anlegen, z. B.:

  ```text
  D:\FS25\Projects\FS25_ExampleMap
  ```

- [ ] Unterordner anlegen:

  ```text
  build
  docs
  mod
  temp
  tools
  ```

- [ ] Map-Inhalt vollständig nach `mod\` kopieren.

- [ ] Prüfen:

  ```text
  mod\modDesc.xml
  ```

- [ ] Auf GitHub ein **leeres** Repository erstellen:
  - keine README
  - keine `.gitignore`
  - keine Lizenz

- [ ] PowerShell im Projektordner öffnen:

  ```powershell
  Set-Location 'D:\FS25\Projects\FS25_ExampleMap'
  ```

- [ ] Git initialisieren:

  ```powershell
  git init
  git branch -M main
  ```

- [ ] Git LFS initialisieren:

  ```powershell
  git lfs install
  ```

- [ ] `.gitattributes` anlegen, z. B.:

  ```gitattributes
  *.i3d.shapes filter=lfs diff=lfs merge=lfs -text
  *.grle filter=lfs diff=lfs merge=lfs -text
  *.gdm filter=lfs diff=lfs merge=lfs -text
  *.cache filter=lfs diff=lfs merge=lfs -text
  *.dds filter=lfs diff=lfs merge=lfs -text
  *.png filter=lfs diff=lfs merge=lfs -text
  *.jpg filter=lfs diff=lfs merge=lfs -text
  *.jpeg filter=lfs diff=lfs merge=lfs -text
  *.tga filter=lfs diff=lfs merge=lfs -text
  *.wav filter=lfs diff=lfs merge=lfs -text
  *.ogg filter=lfs diff=lfs merge=lfs -text
  ```

- [ ] `.gitignore` anlegen, mindestens:

  ```gitignore
  /build/
  /logs/
  /temp/
  /backups/
  *.tmp
  *.bak
  *.log
  *.zip
  ```

- [ ] Optional `README.md` anlegen.

- [ ] Dateien prüfen und hinzufügen:

  ```powershell
  git add .
  git status
  git lfs ls-files
  ```

- [ ] Ersten Commit erstellen:

  ```powershell
  git commit -m "Initial import of FS25 map"
  ```

- [ ] GitHub-Repository verbinden:

  ```powershell
  git remote add origin https://github.com/DEIN-BENUTZERNAME/FS25_ExampleMap.git
  ```

- [ ] Remote prüfen:

  ```powershell
  git remote -v
  ```

- [ ] Projekt hochladen:

  ```powershell
  git push -u origin main
  ```

- [ ] GitHub prüfen und einen kleinen Test-Commit durchführen.
