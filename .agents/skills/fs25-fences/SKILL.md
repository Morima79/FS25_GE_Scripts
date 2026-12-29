---
name: fs25-fences
description: MPT-Zaunzüge, Torgrenzen, Stallzäune und deren Auswahl nach Bearbeitung oder Speichern prüfen.
---

# fs25-fences

Die aktuelle FenceTechnicalSpecification.md unter Lua/ModPlaceableToolkit/docs/techSpec, MPTFenceTopology.lua und passende Fälle in Lua/Testing/Test.lua zuerst vergleichen. Folgende Fälle sind Prüfideen. Erwartungen bei Änderungen mit dem aktuellen Auftrag abgleichen.

- Gerichtete Ketten mit eindeutigen wechselseitigen end → start-Verbindungen gegen start/start, end/end, Verzweigungen, Überlappungen und geschlossene Züge testen. Räumliche Nähe allein belegt keine Verbindung. Bei Speicheroperationen bewegte und unveränderte Grenzen unterscheiden.
- Anfang, Mitte und Ende löschen oder einfügen. Vorher und nachher Segmentseiten, XML-Reihenfolge, lokale Geometrie und Weltpunkte vergleichen. Beim Öffnen eines geschlossenen Zugs Abbruch und Speichern getrennt prüfen.
- Tor als ganze Einheit auswählen. Verschiebung und Y-Drehung gegen Skalieren, Kippen und Breitenänderung testen. Nach Einfügen, Umnummerieren und Speichern Scenegraph und Baum am neu erzeugten Tor prüfen. Keine alte Node-ID als Nachweis verwenden.
- Stallzaun unter dem zugehörigen Parent prüfen. Gesperrte Punkte, Gesamtbewegung und gezieltes Entfernen der Vorschau testen. Das echte Elternobjekt muss erhalten bleiben.
- Beim Zusammenführen unterschiedliche Definitionen, gleich lange Züge, fremde Tore, mehrdeutige Kontakte und unveränderte Nachbarpunkte als Gegenproben verwenden. Segment-Unterbäume, Partner, Auswahl, Backup und erneutes Laden vergleichen.
