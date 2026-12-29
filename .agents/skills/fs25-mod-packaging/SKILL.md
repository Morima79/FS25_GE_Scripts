---
name: fs25-mod-packaging
description: Ein FS25-Mod-ZIP erstellen und Inhalt, Mod-ID und Prüfsumme vor der Weitergabe prüfen.
---

# fs25-mod-packaging

- Die gewünschte Quelle bestimmen. Bei Karten ist mod/ der Paketinhalt. In FS25_GE_Scripts PowerShell/Helpers/New-FS25ModPackage.ps1 und die Parameter des Karten-Wrappers prüfen. Für das Toolkit den eigenen Prefab-Helfer verwenden.
- ModFolderPath auf den Mod-Stamm und OutputFolderPath auf einen eigenen Zielordner setzen. Für Tests ausserhalb des Repos arbeiten. Bestehende Pakete ohne Auftrag nicht ersetzen.
- ZIP öffnen und modDesc.xml direkt im Stamm prüfen. Mod-ID aus dem ZIP-Namen mit Abhängigkeiten vergleichen. Pfade ohne doppelten Stamm, absolute Namen, Traversierung oder Gross-/Kleinschreibungskollisionen erwarten.
- Dateien gegen Quelle und Ausschlussregeln vergleichen. Keine AGENTS.md, .agents, Profile, Logs, LFS-Zeiger oder Sicherungen ausliefern. Lizenzbeilagen nach Projektvorgabe prüfen. SHA-256 vom fertigen Paket errechnen und das geprüfte Artefakt eindeutig benennen.
