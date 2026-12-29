---
name: fs25-mod-validation
description: FS25-Mod oder Karte mit TestRunner und Spielprotokoll prüfen und Fehler auf konkrete Abhängigkeiten eingrenzen.
---

# fs25-mod-validation

1. Prüfling durch Mod-ID, Version und Paket-Hash identifizieren. Doppelinstallationen als Ordner und ZIP im isolierten Modordner ausschliessen. Abhängigkeiten aus modDesc.xml mit geladenen Mods vergleichen.
2. TestRunner-Aufruf und Schreibziele prüfen. In FS25_GE_Scripts den Einstieg PowerShell/Commands/Invoke-FS25TestRunner.ps1 lesen. Exitcode und konkrete Befunde getrennt festhalten.
3. Vor einem Spielstart die Profilregeln der AGENTS.md einhalten. Zuerst den minimalen Abhängigkeitssatz testen. In der neuen log.txt geladenen Modpfad, Version und erste Warnung vor Folgefehlern prüfen.
4. Bei Konflikten nur einen zusätzlichen Mod je Vergleich ändern. Laden, betroffene Aktion und erneutes Laden protokollieren. TestRunner-Erfolg allein belegt keine Spielabnahme.
