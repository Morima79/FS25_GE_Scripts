---
name: fs25-lua-development
description: FS25-Lua-Module, GE-Skripte, Callbacks oder deren Ladefolge ändern und prüfen.
---

# fs25-lua-development

- Zuerst Ausführungskontext bestimmen. Spiel und Editor können unterschiedliche Funktionen und Namensräume bereitstellen. Signatur, Indexbasis und Rückgabe anhand der passenden FS25-Referenz und einer benachbarten Verwendung prüfen.
- Einstiegspunkt bis zum Callback verfolgen. Bei lokalem Namensraum Abhängigkeiten explizit weiterreichen. Modulreihenfolge im Loader und bei MPT in der Paketierung abgleichen.
- Initialisierung, zweiten Aufruf, Abbruch und Schliessen prüfen. Eventbindungen und eigene XML-Handles auch bei Teilfehlern freigeben. Gelöschte Node-IDs nicht weiterverwenden.
- Syntax mit einem passenden Parser prüfen. Geänderte Module in einer frischen Sitzung über den regulären Einstieg laden. XML-Neuladen allein lädt Lua nicht neu. Fehler mit erstem Stacktrace und konkreter Aufrufreihenfolge belegen.
