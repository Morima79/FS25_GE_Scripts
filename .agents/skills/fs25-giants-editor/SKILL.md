---
name: fs25-giants-editor
description: Fehler beim Laden von Szenen, Scenegraph-Auswahl oder Transformationen im GIANTS Editor für FS25 untersuchen.
---

# fs25-giants-editor

1. GE-Version, tatsächlich geladene Szene und Skriptquelle feststellen. Nur eine freigegebene Arbeitskopie öffnen. Vor dem Laden Logposition und laufende Benutzerinstanzen festhalten.
2. Den ersten neuen Fehler mit den vorausgehenden Datei- und Modulmeldungen abgleichen. Bei doppelten Skriptinstallationen den geladenen Pfad ermitteln, bevor Quellcode geändert wird.
3. Bei Transformationen Parent, lokale Werte und Weltwerte vor und nach dem Eingriff vergleichen. Einen versetzten und gedrehten Parent testen. Weltwerte beim Umhängen genau einmal in den neuen lokalen Raum umrechnen.
4. Nach einem Neuaufbau die fachliche Identität erneut auf den aktuellen Knoten auflösen. Auswahl im Scenegraph und im Werkzeug getrennt prüfen. Vor dem Löschen eigener Testknoten deren Auswahl lösen.
5. Bedienfolge in frischem GE wiederholen, neuen Logabschnitt prüfen und nur eigene Sitzungen schliessen. Sichtbare Auswahl und Fokus durch Bedienung bestätigen.
