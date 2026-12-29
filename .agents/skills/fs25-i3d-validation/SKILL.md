---
name: fs25-i3d-validation
description: I3D-Szenen, externe Shapes, Texturen, Materialien und Knotenverweise in FS25 prüfen.
---

# fs25-i3d-validation

- Vor dem Umbau die betroffene Kette vom Scene-Knoten über materialIds zu Materials und fileId zu Files aufnehmen. IDs nach Ressourcentyp getrennt prüfen. Externe Shapes und deren Begleitdatei zusammen betrachten.
- Bei Hierarchieänderungen indexbasierte Knotenpfade und i3dMappings im zugehörigen XML nachverfolgen. Namen alleine sind bei gleichnamigen Geschwistern mehrdeutig.
- Relative Ressourcen vom tatsächlichen Szenenpfad aus prüfen. Engine-Pfade separat auflösen. Bei LFS-Dateien vor einem GE-Test sicherstellen, dass die Binärdaten lokal verfügbar sind.
- Kopie mit passendem GE laden. Fehlende Shapes, Shader und Texturen im neuen Log prüfen. Sichtbarkeit, Pivot, Kollision und Materialzuordnung vor und nach Neuladen vergleichen. Keine Binärdateien durch Textwerkzeuge umschreiben.
