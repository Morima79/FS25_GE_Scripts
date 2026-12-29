---
name: fs25-placeables
description: FS25-Placeables in Karten-XML, MPT-Cache und Vorschau bearbeiten, importieren oder speichern.
---

# fs25-placeables

- Aktive placeables.xml über den Kartenkontext feststellen. Definition, platzierte Instanz und Vorschau unterscheiden. Dateiverweis einschliesslich Mod-Quelle auflösen. Bei mehrdeutiger Zuordnung den Schreibvorgang abbrechen.
- In MPT Schlüssel, XML-Index, filename, Position, Rotation und vorhandene uniqueId vor und nach dem Backup mit dem Cache vergleichen. Bei Konflikten neu einlesen. Generierte IDs und benutzerdefinierte Literale anhand des aktuellen Parsers unterscheiden. Doppelte Identitäten in Import, Konversion und UI prüfen.
- Verschieben, Abbruch und Speichern getrennt testen. Beim Speichern einer Auswahl unbeteiligte Instanzen, Gruppen, Kommentare und Kinddaten vergleichen. Externe Änderung zwischen Vorschau und Speichern simulieren.
- Nach vollständigem Neuladen XML-Reihenfolge, aufgelöste Definition, Welttransformation und Auswahl am richtigen Objekt prüfen. Backup und Wiederherstellung nur in einer Testkopie erproben.
