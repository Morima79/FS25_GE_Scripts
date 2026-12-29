---
name: fs25-xml-validation
description: FS25 modDesc.xml, Kartenkonfiguration oder XML-Verweisketten nach Änderungen validieren.
---

# fs25-xml-validation

1. Betroffene XMLs parsen. Root, deklarierte Version, Attributschreibweise und Pflichtfelder gegen eine passende FS25-Vorlage bzw. ein vorhandenes Schema prüfen. Parser- und Schemaprüfung getrennt ausweisen.
2. Beim Karteneintrag in modDesc.xml mit maps/map beginnen. configFilename und default*XMLFilename relativ zum Mod-Stamm auflösen. Weitere Referenzen nach der jeweiligen Ladefunktion verfolgen. $data, $dataS und externe Mods als eigene Quellen behandeln.
3. Schreibweise jedes Pfadsegments auch auf Windows mit Dateiliste oder ZIP-Einträgen vergleichen. Nicht verfügbare externe Quellen als ungeprüft kennzeichnen. IDs pro fachlichem Gültigkeitsbereich auf Duplikate und verwaiste Ziele prüfen.
4. Bei Schreiblogik an einer Kopie speichern, erneut parsen und unberührte Attribute, Kommentare, Reihenfolge und Kodierung vergleichen. Die geladene Datei im GE- oder Spielprotokoll identifizieren.
