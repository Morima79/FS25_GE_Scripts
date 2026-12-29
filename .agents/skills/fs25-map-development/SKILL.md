---
name: fs25-map-development
description: FS25-Karten, Terrain, Farmlands und prozedurale Platzierung bearbeiten oder auf Regressionen untersuchen.
---

# fs25-map-development

1. In modDesc.xml Karten-ID und configFilename bestimmen. Von der Karten-XML aus Szene, Terrain-Layer und betroffene Konfiguration identifizieren. Vorherigen Zustand mit Koordinaten und Vergleichsfläche festhalten.
2. Vor Änderungen an Masken Dimensionen, Kanäle, Wertebereich, Terrain-Grösse und Achsenausrichtung prüfen. Ein bekanntes Weltkoordinatenpaar auf der Maske gegenprüfen. Keine reservierten Werte als freie Grundstücks-ID annehmen.
3. Für Verteilungsversuche jeweils nur einen Parameter ändern. Seed, Maske, Dichte und Begrenzung festhalten. Innenfläche, Rand und ausgesparte Flächen vergleichen.
4. GE-Kopie erneut öffnen. Mit neuem isoliertem Spielstand Besitz, Platzierung und relevante Layer kontrollieren. Ein alter Spielstand kann Kartenvorgaben überlagern.
