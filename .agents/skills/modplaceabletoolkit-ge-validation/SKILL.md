---
name: modplaceabletoolkit-ge-validation
description: Gezielte ModPlaceableToolkit-Laufzeittests in GE für Lua-UI, XML, uniqueId, Vorschau und Auswahl durchführen.
---

# modplaceabletoolkit-ge-validation

1. In FS25_GE_Scripts die Testkarten- und Sitzungsregeln in AGENTS.md lesen. Für Releases zusätzlich den vollständigen Ablauf in [modplaceabletoolkit-release](../modplaceabletoolkit-release/SKILL.md) einhalten. Szenario aus der Prüfliste (`Lua/ModPlaceableToolkit/docs/techSpec/ManualTestChecklist.md` ab Repo-Stamm) und den zugehörigen Fall in Lua/Testing/Test.lua bestimmen.
2. Frische Testkopie vorbereiten. Pfad zur aktiven placeables.xml, geladenen Skriptstand und Logbeginn belegen. Nach Lua-Änderungen GE neu starten. Erst regulär über Scripts → ModPlaceableToolkit öffnen, ohne Module vorher zu laden. Für die Testsuite eine eigene frische Sitzung verwenden.
3. Fenster mehrfach schliessen und öffnen. Bei Grössenfehlern requested und initialized vergleichen. Rahmen und Layout nicht doppelt als Mindestgrösse übernehmen. Bei Auswahlfehlern sichtbaren Fokus nach dem nächsten UI-Update und nach einem Neuaufbau prüfen.
4. Für GE-Backups copyFile und die vorhandenen XML-Helfer verwenden. Eindeutige Testdateien und eigene runtimeKeys anlegen. XML-Handles vor Assertions schliessen. In lokalen Namensräumen die vom Runner gelieferte toolkitClass verwenden. Vor dem Löschen synthetischer Knoten Auswahl lösen und auch Fehlerpfade aufräumen.
5. Bei Schreibtests [Placeables](../fs25-placeables/SKILL.md), bei Toren oder Zäunen [Zaunfälle](../fs25-fences/SKILL.md) anwenden. Für fehlende IDs MISSING_UNIQUE_ID samt Schweregrad, Kollisionen und den Erhalt bestehender Attribute prüfen.
6. Den aktuellen Logabschnitt bis [MPT TEST] Finished auswerten. Fehlenden Abschluss, übersprungene Fälle und erste unerwartete Meldung separat nennen. Testzahlen, tatsächliche Bedienung und noch offene Schritte auseinanderhalten. Nur für den geprüften Stand berichten.
