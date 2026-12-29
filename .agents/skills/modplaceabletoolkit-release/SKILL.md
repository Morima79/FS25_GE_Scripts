---
name: modplaceabletoolkit-release
description: ModPlaceableToolkit-Release vorbereiten, prüfen oder veröffentlichen. Auch für die vollständige Abnahme eines Kandidaten.
---

# modplaceabletoolkit-release

Im Repository FS25_GE_Scripts zuerst AGENTS.md einschliesslich der Regeln zu Testkarte, Spielprofil und Changelog lesen. Nur beauftragte Schritte ausführen. Bei einem reinen Prüflauf den benannten Stand ohne Commit prüfen.

Bei jedem Auftrag zur Release-Erstellung diesen Ablauf selbst ausführen und die Ergebnisse vorlegen. Er gilt **vor dem Tag und vor dem Release-Entwurf**. Ein Tag-Push startet bereits `.github/workflows/release.yml`. Ein reiner Testauftrag umfasst weder Tag noch Veröffentlichung.

## 1. Kandidat festlegen

- Letzten veröffentlichten Stand und geplanten Tag prüfen. Den finalen Kandidaten inklusive Versionsangaben und Changelog committen. `git status --short` muss leer sein. Commit-ID mit `git rev-parse HEAD` festhalten. Den gesamten Unterschied zum letzten Release auf unbeabsichtigte Dateien, private Daten und Kartennamen prüfen. `git -c core.whitespace=cr-at-eol diff --check <letzter-Tag> HEAD` muss erfolgreich sein.
- Sicherstellen, dass der geplante Tag lokal und auf dem Remote frei ist. Version, Datum, beide Sprachabschnitte und die tatsächlich enthaltenen Änderungen gemäss «Changelog und Release-Beschreibung» abgleichen. Bereits veröffentlichte Versionen nicht erneut verwenden.

## 2. Dokumentation auf Aktualität prüfen

- Für jede Änderung seit dem letzten Release anhand von Git-Diff und Changelog bestimmen, welche Anleitungen betroffen sind. Auch unveränderte Dokumentationsdateien prüfen. Neue, geänderte und entfernte Funktionen mit dem tatsächlichen Verhalten des Kandidaten abgleichen.
- Beide Sprachfassungen der READMEs im Repository und im Toolkit, die Benutzeranleitungen unter `Lua/ModPlaceableToolkit/docs/user/` (Erste Schritte, Benutzeroberfläche, Arbeitsabläufe und Fehlerbehebung), betroffene technische Dokumentation sowie die Beschreibung in `prefabDesc.xml` prüfen. Installation, Update, Speicherorte, Migration, Standardwerte und bekannte Einschränkungen berücksichtigen.
- Geänderte Bedienabläufe bei der GE-Prüfung nach Anleitung durchspielen. Menütexte, Schaltflächen und Screenshots mit der aktuellen Oberfläche vergleichen. Betroffene Links, Sprungmarken, Bilder und Beispieldateien auf Erreichbarkeit und korrekte Ziele prüfen.
- Fehlende oder veraltete Angaben vor der Freigabe korrigieren, vorhandene Sprachfassungen synchron halten und den korrigierten Kandidaten erneut prüfen. Im Prüfprotokoll je Änderung die geprüften Dokumente, Korrekturen oder den Grund für fehlenden Anpassungsbedarf festhalten. Offene Dokumentationsmängel blockieren das Release.

## 3. Lokale Paketprüfung

Ab Repository-Stamm in einer eigenen Windows-PowerShell-5.1-Sitzung ausführen. `$releaseTag` auf den geplanten Tag setzen. `$testRoot` ist ein neuer, leerer, absoluter Testordner ausserhalb von Repository und OneDrive, vorzugsweise unter `dem geprüften lokalen Temp-Verzeichnis`. Den Pfad vor dem Anlegen prüfen. Bei Fehler oder Exitcode ungleich null abbrechen.

```powershell
$ErrorActionPreference = 'Stop'
$env:TEMP = $env:TMP = $testRoot
$toolkit = 'Lua/ModPlaceableToolkit'
$descriptor = [xml](Get-Content -LiteralPath "$toolkit/prefabDesc.xml" -Encoding UTF8 -Raw)
if ($releaseTag -cnotmatch '^v[0-9]+\.[0-9]+\.[0-9]+$' -or
    $descriptor.prefabDesc.version -cne ($releaseTag.Substring(1) + '.0')) {
    throw 'Tag and prefab version do not match'
}
& ./PowerShell/Tests/Test-ModPlaceableToolkitReferences.ps1
if (-not $?) { throw 'Reference or translation check failed' }
$name = 'FS25_GEScript_ModPlaceableToolkit_prefab.zip'
$archive = Join-Path $testRoot $name
& ./PowerShell/Helpers/New-ModPlaceableToolkitPrefab.ps1 -OutputPath $archive -CreateChecksum
if (-not $?) { throw 'Package build failed' }
$hash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
if ((Get-Content -LiteralPath "$archive.sha256" -Raw).TrimEnd() -cne "$hash *$name") {
    throw 'Checksum or archive name mismatch'
}
Write-Output "Package verified $releaseTag $hash"
```

Der Pakethelfer prüft XML-Verweise, Modulabdeckung, Dateiliste und Dateiinhalt. Zusätzlich die Lua-Syntax mit einem passenden Compiler prüfen, wenn verfügbar. Das geprüfte ZIP für den GE-Test in einen leeren Unterordner des Testordners entpacken. Nur sichere relative Eintragspfade zulassen. Keine installierten Skripte ersetzen.

## 4. Laufzeit und Bedienung im GIANTS Editor

- Die Vorgaben für Testkarte und Testsitzungen in AGENTS.md einhalten. Mit `../MPT_TestMap/New-MPTTestMap.ps1 -Scenario Standard` beginnen. Editor frisch starten. Pfad des geladenen Toolkits, aktive Karten-XML und Beginn des Logabschnitts prüfen. Testprofile, Modordner, Backups und temporäre Dateien isolieren. Bei Bedarf nur in einer Testkopie die Pfade umleiten. Persönliche Einstellungen vor und nach dem Lauf auf Unverändertheit prüfen.
- **Pflichtprüfung des Menüstarts vor der Testsuite.** In einem frischen GE mit isoliertem Profil das Toolkit zuerst über **Scripts → ModPlaceableToolkit** starten. Vorher weder das Toolkit noch seine Module per Konsole, `source()` oder Testskript laden. Nur der Menüstart prüft den lokalen Skript-Namensraum unter realen Startbedingungen. Prüfen, dass das Fenster sichtbar und bedienbar ist, die richtige Karte angezeigt wird, die Vorschauen vollständig laden und keine Lua- oder Modulfehler im neuen Logabschnitt auftreten. Schliessen und erneut über das Menü starten. Beide Starts separat protokollieren. Ein fehlgeschlagener oder ausgelassener Menüstart blockiert das Release auch bei grüner Testsuite.
- Für die Testsuite eine weitere frische GE-Sitzung verwenden. Den Toolkit-Code des Kandidaten ohne offene Vorschauen laden und `Lua/Testing/Test.lua` desselben Commits vollständig im GE ausführen. Im aktuellen Logabschnitt Start und Abschluss `[MPT TEST] Finished` prüfen. Mindestens ein bestandener Test, **0 fehlgeschlagen, 0 übersprungen**. Testanzahl mit dem letzten Lauf vergleichen und Abweichungen erklären. Fehlender Abschluss, Absturz, ungeklärte Lua-Fehler oder neue ungeklärte Warnungen blockieren das Release. Erwartete Meldungen aus Negativtests dem konkreten Test zuordnen.
- Das entpackte Paket separat im GE öffnen. Fenster schliessen und erneut öffnen, Karte und Quellenfilter prüfen. Ein Objekt bewegen und Metadaten ändern, einmal einzeln und einmal gesammelt speichern. Backup, XML-Werte und unveränderte Nachbareinträge kontrollieren. Neu laden, Vorschauen leeren und prüfen, dass echte Kartenobjekte erhalten bleiben.
- Einen Zaunpunkt verschieben, ein Tor einsetzen und speichern. Auswahl, Anschlüsse und Geometrie nach dem Neuladen kontrollieren. XML-Wechsel mit offenen Änderungen abbrechen und prüfen, dass Pfad und Änderungen erhalten bleiben.
- Eine Mod-ZIP ausserhalb des konfigurierten Testordners wählen. Kopie und Quelle bytegenau vergleichen, Vorschau ohne Entpacken prüfen und einen Ersetzungskonflikt abbrechen. Testprofil erneut laden und den benutzerdefinierten Modordner prüfen.
- Für geänderte Funktionen weitere Grenzfälle aus der manuellen Prüfliste (`Lua/ModPlaceableToolkit/docs/techSpec/ManualTestChecklist.md` ab Repo-Stamm) auswählen. Zum Beispiel `ExternalChange` für Schreibkonflikte, `DuplicateId` oder `InvalidGroups` für mehrdeutige Ziele, `LongFence` oder `Performance` für Laufzeiten und `ModDependency` für Abhängigkeiten. Bei Änderungen an gespeicherten Spieldaten das Ergebnis zusätzlich im isolierten FS25-Testprofil laden und das Spiellog prüfen.

## 5. Freigabe und Nachkontrolle

- Protokolliere Commit, Tag, GE-Version, Dokumentationsabgleich, Testsummen, bediente Szenarien, Logbefunde, Paketprüfsumme und offene Punkte. Automatisierte, tatsächlich bediente und nicht ausgeführte Tests getrennt ausweisen. Testinstanzen schliessen und eigene Testdaten aufräumen.
- Bei fehlenden Pflichtprüfungen, offenen Dokumentationsmängeln, Fehlern, Datenverlust oder offenen hohen bzw. mittleren Befunden keinen Tag und keinen Entwurf erstellen. Ursache beheben und den Ablauf für den korrigierten Kandidaten wiederholen. Vor dem Tag erneut sauberen Arbeitsbaum und Übereinstimmung von geprüftem Commit, HEAD und Remote-Ziel prüfen.
- Erst im Rahmen eines Release-Auftrags den geprüften Commit taggen. Remote-Tag, erfolgreichen Workflow-Lauf, zweisprachigen Entwurf, ZIP und zugehörige SHA-256-Datei vor Veröffentlichung prüfen. Die Prüfsumme am heruntergeladenen Release-ZIP verifizieren. Bei abweichenden ZIP-Zeitstempeln die entpackten Dateien mit dem getesteten Paket vergleichen. Ein manueller Workflow-Lauf baut nur das Artefakt und ersetzt die GE-Abnahme nicht.
