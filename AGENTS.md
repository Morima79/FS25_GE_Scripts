# Repository-Regeln

## Vorrang der Anweisungen

- Sicherheits-, Versionskontroll- und Repository-Schutzregeln gelten immer.
- Repositoryspezifische Regeln gelten vor konkreten Prompt-Anweisungen.
- Konkrete Prompt-Anweisungen dürfen den Arbeitsumfang erweitern, sofern keine Schutzregel verletzt wird.
- Bei fachlich unklaren oder nicht belegbaren Änderungen nicht spekulieren. Offene Punkte klar benennen oder in Markdown mit `<!-- TODO: ... -->` markieren.

## Allgemein

- Sprich den Benutzer mit `Du` an.
- Der Schwerpunkt liegt auf Modding für Farming Simulator 25.
- Bestehendes beobachtbares Verhalten, Spielkompatibilität, Dateiformate und Repository-Struktur schützen.
- Alte oder unnötig komplizierte Implementierungen müssen nicht erhalten bleiben, wenn das geforderte Verhalten bestehen bleibt.
- Keine VB.NET-spezifischen Regeln oder Annahmen verwenden.
- Keine Inhalte, APIs, XML-Attribute, Spielmechaniken oder GIANTS-Konventionen erfinden.

## Arbeitsbereich FS25

Typische Inhalte sind:

- FS25-Mods und Mod-Pakete
- Lua-Skripte
- XML-Konfigurationen
- i3d-Dateien und zugehörige Ressourcen
- Shader-, Material-, Textur- und Store-Daten
- Lokalisierungsdateien
- GIANTS-Editor-bezogene Anpassungen
- Hilfs- und Prüfscripte für Mods

Vor Änderungen zuerst vorhandene Repository-Regeln, README-Dateien, Dokumentation und vergleichbare Mod-Komponenten prüfen.

## FS25-Referenzen

### Skripte und Werkzeuge

- Optionaler lokaler Ordner unter `$env:FS25_TOOLS_DIR`.

### GIANTS-API

- Lokale, nicht versionierte GIANTS-API-Referenzen unter `fs25_api/` im Repository.

Vor einer eigenen Hilfsimplementierung prüfen, ob dort bereits eine passende Referenz oder ein wiederverwendbares Skript vorhanden ist.

## GIANTS Editor

- Version: `10.0.14`
- Log-Datei unter `%LOCALAPPDATA%\GIANTS Editor 64bit 10.0.14\editor_log.txt`.
- Bei Editorfehlern oder Ladeproblemen das Log selbst prüfen, sofern der Zugriff möglich ist.
- Die neuesten Logeinträge stehen am Dateiende.
- Logmeldungen nicht isoliert interpretieren, sondern zusammen mit Mod-Pfad, XML-Datei, i3d-Datei und vorausgehenden Fehlern beurteilen.

## Testsitzungen beenden

- Nach jedem Test die dafür gestarteten Instanzen von GIANTS Editor und Farming Simulator 25 regulär schliessen und prüfen, dass sie beendet sind. Vor einem anschliessenden Spieltest den GE schliessen. Bereits laufende Sitzungen des Benutzers unberührt lassen.

## Verbindliche Testkarte für das ModPlaceableToolkit

- Für jeden Testlauf des ModPlaceableToolkits mit Karte immer eine frische Kopie der lokalen Vorlage `../MPT_TestMap/FS25_MPTTestMap` verwenden. Die Pfade gelten ab Repository-Stamm. Die Vorlage selbst nie zum Testen öffnen oder verändern. Keine andere Karte als Testbasis vorbereiten.
- Mit `../MPT_TestMap/New-MPTTestMap.ps1` die isolierte Kopie erstellen. Das Skript gibt den Szenenpfad zurück. Mit `-OpenEditor` oder per Doppelklick auf `../MPT_TestMap/Start.cmd` direkt im GIANTS Editor öffnen. Für Tests ohne vorgegebene Placeables `-Empty` verwenden.
- Zusätzliche Testfälle nur in der Kopie einrichten. Vor Schreibtests prüfen, dass die aktive `placeables.xml` zur Kopie gehört. Für zusammenhängende Speicher- und Neuladetests dieselbe Kopie behalten.
- Für FS25-Spieltests die Kartenkopie in den Modordner des unten vorgeschriebenen isolierten Testprofils übernehmen. Fehlt die Vorlage oder der Helfer, die fehlende Voraussetzung melden.

## Verbindliche Vorgabe für alle FS25-Spieltests

- Für jeden FS25-Spieltest mit [New-FS25TestProfile.ps1](PowerShell/Helpers/New-FS25TestProfile.ps1) eine neue, isolierte Kopie der [stummen Profilvorlage](Resources/FS25TestProfile) in einem eigenen temporären Ordner ausserhalb des Repositorys und von OneDrive erstellen.
- FS25 ausschliesslich mit `-profile "<absoluter Pfad zur Profilkopie>"` starten. Nur die benötigten Testkarten und Mods in den Modordner der Kopie legen. Das persönliche Spielprofil, seine Spielstände und die Vorlage unverändert lassen.
- Die Audioausgabe während des gesamten Tests deaktiviert lassen. Alle Lautstärken einschliesslich Menümusik und Hintergrundlautstärke müssen auf null bleiben. Radio und Streams bleiben ausgeschaltet.
- Nach dem Start in der `log.txt` der Kopie den Modordner und die stumme Audioausgabe gemäss [Prüfanleitung](PowerShell/docs/HelperSkripts.md#stummes-fs25-testprofil) kontrollieren.

## Sprache und Git

- Mit dem Benutzer Deutsch in Schweizer Schreibweise kommunizieren (`ss`).
- Code, technische Datei-, Funktions- und Variablennamen, Kommentare, Docstrings,
  Konfigurationsschlüssel und CLI-Parameter auf Englisch verfassen.
- **Commit-Texte sind Englisch**, auch wenn die Aufgabe auf Deutsch gestellt wird.
  Der feste Zusatz am Ende der Betreffzeile lautet **` - Mithilfe von Codex`**. Beispiel:
  `fix: verify the toolkit release archive - Mithilfe von Codex`.
  Ein einzelner abweichender Commit begründet keinen Wechsel der Konvention.
- `README.md` ist Englisch, `README.de.md` Deutsch, jeweils im Repository-Stamm
  und im Ordner des ModPlaceableToolkits. Betroffene Sprachfassungen und Verweise
  gemeinsam aktualisieren. Bereits zweisprachige Fachanleitungen ebenfalls in
  beiden Fassungen pflegen.
- Commit, Push, Tag und Veröffentlichung nur im beauftragten Umfang ausführen.
  «Committen und pushen» umfasst beides; reine Implementierungsaufträge nicht.
  Eine beauftragte Veröffentlichung umfasst die dafür nötigen Release-Schritte.
- Vor einem Commit den vollständigen betroffenen Diff prüfen, nur passende Dateien
  stagen und `git diff --cached --check` ausführen. Kodierung und Zeilenenden der
  geänderten Textdateien prüfen und CRLF bevorzugen, sofern keine andere
  Repository-Regel gilt.
- Push und Tag-Push getrennt nachprüfen. Remote-Commit bzw. Remote-Tag muss auf den
  beabsichtigten Stand zeigen. Bestehende veröffentlichte Historie nicht wegen
  einer abweichenden Commit-Sprache umschreiben.
- Arbeitsbereiche verwenden Git-Repositories, typischerweise mit GitHub als Remote-Plattform.
- Vor Änderungen den Repository-Status mit `git status --short` prüfen.
- Vor Umbenennungen oder Verschiebungen getrackter Dateien `git mv` verwenden.
- Getrackte Dateien nicht unnötig löschen und neu anlegen, wenn eine direkte Änderung oder ein Rename möglich ist.
- Keine zusätzlichen Sicherungskopien wie `.bak`, `.old` oder `.copy` erstellen.
- Nach Änderungen erneut `git status --short` prüfen und nur erwartete Änderungen akzeptieren.
- Pull Requests und Branch-Löschungen nur mit ausdrücklicher Freigabe ausführen.
- Secrets, Tokens, persönliche Pfade, lokale Einstellungen, Logs, Cache-Dateien und generierte temporäre Artefakte nicht committen.
- Vor einem vorgeschlagenen Commit prüfen, ob `.gitignore` und Repository-Status plausibel sind.

## Kartennamen in öffentlichen Texten

- Namentlich genannt werden dürfen nur eigene Karten des Nutzers und offizielle
  Karten des jeweiligen Spiels. Karten Dritter auch bei Tests neutral bezeichnen,
  etwa als «isolierte Testkarte» oder «isolated test map». Bei unklarer Herkunft
  ebenfalls eine neutrale Bezeichnung verwenden.
- Das gilt insbesondere für Commit-Betreff und -Beschreibung, Branch- und Tag-Namen,
  Pull Requests, Issues, Changelogs, Release Notes, Dokumentation und Testberichte.
  Auch Dateinamen, Pfade, Mod-IDs, Links, Logauszüge und Screenshots dürfen den
  Namen einer fremden Karte nicht preisgeben.
- Vor jedem Commit den vollständigen vorgemerkten Diff und den geplanten Commit-Text
  auf Kartennamen prüfen und unzulässige Namen anonymisieren. Vor einem Push oder
  einer Veröffentlichung auch alle ausgehenden Commit-Texte und Inhalte prüfen.
  Bei Treffern in bestehenden Commits vor dem Push Rücksprache halten.

## Changelog und Release-Beschreibung

- Wenn bereits eine Changelog-Datei vorhanden ist, fachlich relevante Änderungen fortlaufend ergänzen.
- Kein neues Changelog erstellen, wenn keines vorhanden ist.
- Neue Änderungen zunächst im obersten Abschnitt `## [Unreleased]` sammeln.
- Vor dem Tag im `CHANGELOG.md` des jeweiligen Projekts einen eindeutigen, nicht
  leeren Versionsabschnitt `## [vX.Y.Z] - YYYY-MM-DD` mit `### English` und
  `### Deutsch` erstellen und committen. Beide Fassungen decken dieselben
  Änderungen ab. Beim ModPlaceableToolkit entspricht der Git-Tag `vX.Y.Z` der
  Prefab-Version `X.Y.Z.0` in `prefabDesc.xml`. Für ModHub dasselbe ZIP aus dem
  GitHub-Release oder dessen Workflow-Artefakt verwenden.
- Die GitHub-Release-Beschreibung aus dem vollständigen zweisprachigen
  Versionsabschnitt des getaggten Commits erzeugen. Den Abschnitt vor der
  Veröffentlichung im Release-Entwurf prüfen.
- Innerhalb eines Abschnitts die neuesten Einträge zuerst einfügen.
- Im Changelog und in der GitHub-Release-Beschreibung aufeinanderfolgende
  Listeneinträge ohne Leerzeilen schreiben. Leerzeilen zwischen Überschriften,
  Absätzen und Listen beibehalten. Beides vor der Veröffentlichung prüfen.
- In Changelog und GitHub-Release-Beschreibung bleiben die Kategorien in beiden
  Sprachfassungen Englisch. Nur der Beschreibungstext wird übersetzt.
- Für neue Einträge die Kategorien `Added`, `Changed`, `Fixed`, `Removed`, `Docs`,
  `Tested` oder `Known issue` verwenden. Den Doppelpunkt mit fett setzen.
- Vor der Veröffentlichung prüfen, dass sich die Kategorien beider Sprachfassungen
  in Bezeichnung, Reihenfolge und Format entsprechen.

```markdown
- **Added:** Neue Funktion oder Datei ergänzt.
- **Changed:** Bestehendes Verhalten oder Struktur angepasst.
- **Fixed:** Fehler korrigiert.
- **Removed:** Nicht mehr benötigte Inhalte entfernt.
- **Docs:** Dokumentation angepasst.
```

- Reine interne Arbeitsnotizen oder Prompt-Zusammenfassungen nicht in das Changelog übernehmen.

## Markdown-Dokumentation

### Arbeitsumfang

- Bei einer ausdrücklich genannten Markdown-Datei standardmässig nur diese Datei bearbeiten.
- Direkt verlinkte lokale Bilder dürfen angepasst oder umbenannt werden, wenn dies verlangt oder sachlich notwendig ist.
- Mehrere Dateien, Dokumentationsordner oder Querverweise nur bearbeiten, wenn der Auftrag diesen Umfang einschliesst.
- Keine fachlichen Inhalte erfinden.

### Sprache und Struktur

- Für deutschsprachige Dokumentation Schweizer Hochdeutsch verwenden.
- Rechtschreibung, Grammatik und Satzstellung korrigieren, ohne die fachliche Aussage zu verändern.
- Genau einen H1-Titel verwenden, sofern der Haupttitel eindeutig bestimmbar ist.
- Weitere Überschriften logisch unterordnen und Ebenensprünge korrigieren.
- Codeblöcke, Inline-Code, technische Namen, Pfade und Dateinamen nur bei eindeutigem Fehler ändern.
- Markdown-Struktur und Tabellen erhalten, sofern keine konkrete Korrektur nötig ist.

### YAML-Frontmatter

Vorhandenes Frontmatter prüfen, insbesondere:

- `tags`
- `subject`
- `description`
- `category`

Regeln:

- Bestehende fachlich passende Werte erhalten.
- Fehlende Werte nur ergänzen, wenn sie aus Titel und Inhalt eindeutig ableitbar sind.
- `tags` als YAML-Liste führen, zum Beispiel:

```yaml
tags: ["FS25", "Modding", "Lua"]
```

- Fehlt das gesamte Frontmatter, keinen Block erfinden, sofern der Auftrag oder die Repository-Konvention dies nicht verlangt.

### Bilder

- Fehlende oder nichtssagende Alt-Texte verbessern, wenn eine eindeutige Beschreibung ableitbar ist.
- Fehlende lokale Bilddateien nicht durch erfundene Pfade ersetzen; stattdessen einen konkreten TODO-Kommentar setzen.
- Externe Bild-URLs nicht eigenmächtig ändern.
- Getrackte lokale Bilder mit `git mv` umbenennen und alle betroffenen Markdown-Links anpassen.

Bilddateinamen sollen:

- mit einer zweistelligen Nummer beginnen,
- danach PascalCase verwenden,
- keine Umlaute, Sonderzeichen, Bindestriche oder Leerzeichen enthalten,
- ohne Dateiendung höchstens 37 Zeichen lang sein,
- die bestehende Dateiendung behalten.

Beispiel: `01GiantsEditorSetup.png`

### Tabellen

- Gültige Markdown-Standardsyntax sicherstellen.
- Kopfzeile, Trennzeile und Spaltenanzahl konsistent halten.
- Technische Werte, Parameter, Pfade und Code in Tabellen nicht verändern.
- Bei unklarer Spaltenzuordnung keine Inhalte verschieben, sondern einen TODO-Kommentar setzen.

#### Tabellen und Spaltenbreiten (Pandoc-Verhalten)

Pandoc generiert beim Export nach HTML automatisch `<colgroup>`-Elemente mit festen Spaltenbreiten, basierend auf der Markdown-Definition der Tabelle.

##### Steuerung der Spaltenbreiten im Markdown

Die **Breite der Trennstriche in der zweiten Zeile** einer Pipe-Tabelle bestimmt die prozentuale Spaltenbreite:

```markdown
| Eingabefeld  | Beschreibung |
| ------------ | ------------ |
```

→ ergibt zwei gleich breite Spalten (`50% / 50%`)

```markdown
| Eingabefeld  | Beschreibung                                                  |
| ------------ | ------------------------------------------------------------- |
```

→ ergibt z. B. `20% / 80%` (je nach Textlänge in der Kopfzeile)

##### Empfehlung

- Nutze visuell angepasste Trenner (mehr `-` für breitere Spalten).
- Lass das automatische `<colgroup>` von Pandoc bestehen.
- In Kombination mit `table-layout: auto` wird so ein sauberes Layout erreicht.

Dieses Verhalten ist PDF- und Word-kompatibel.

### Kodierung

- Markdown- und YAML-Dateien als UTF-8 ohne BOM und mit CRLF speichern, sofern das Repository nichts anderes verlangt.
- PowerShell-Dateien als UTF-8 mit BOM und CRLF speichern.
- Bestehende Kodierung anderer FS25-Dateitypen erhalten, sofern keine eindeutig belegte Korrektur notwendig ist.
- Keine Umlaute durch `ae`, `oe` oder `ue` ersetzen, ausser ein technisches Format verlangt ASCII.

## Lua- und XML-Änderungen

- Vor Lua-Änderungen bestehende FS25-API-Aufrufe und vergleichbare GIANTS-Implementierungen prüfen.
- Keine veralteten FS22- oder älteren APIs ungeprüft auf FS25 übertragen.
- Event-, Callback- und Lifecycle-Reihenfolgen erhalten, sofern eine Änderung nicht ausdrücklich verlangt wird.
- XML-Strukturen, Attributnamen, Dateiverweise und Gross-/Kleinschreibung exakt behandeln.
- Bei Änderungen an `modDesc.xml` die unterstützte FS25-Version und bestehende Repository-Konvention berücksichtigen.
- Keine IDs, Store-Kategorien, Spezialisierungen oder Konfigurationswerte erfinden.
- Bei i3d- oder Materialreferenzen Dateipfade und Gross-/Kleinschreibung besonders prüfen.

## Verifikation

Nach Änderungen die jeweils verfügbaren Prüfungen verwenden:

- `git diff --check`
- `git diff`
- `git status --short`
- vorhandene Repository-Skripte oder Prüfwerkzeuge
- XML-Validierung oder zumindest XML-Parserprüfung
- Lua-Syntaxprüfung, sofern ein passendes Werkzeug vorhanden ist
- GIANTS Editor und dessen Log bei Editor-, i3d- oder Materialänderungen
- In-Game-Log bei Laufzeitproblemen, sofern verfügbar

Keine erfolgreiche Prüfung behaupten, wenn sie nicht ausgeführt wurde. Fehlende Werkzeuge oder nicht ausführbare Tests klar nennen.

## Verbindlicher Testablauf vor einem ModPlaceableToolkit-Release

Bei jedem Auftrag zur Release-Erstellung diesen Ablauf selbst ausführen und die Ergebnisse vorlegen. Er gilt **vor dem Tag und vor dem Release-Entwurf**. Ein Tag-Push startet bereits `.github/workflows/release.yml`. Ein reiner Testauftrag umfasst weder Tag noch Veröffentlichung.

### 1. Kandidat festlegen

- Letzten veröffentlichten Stand und geplanten Tag prüfen. Den finalen Kandidaten inklusive Versionsangaben und Changelog committen. `git status --short` muss leer sein. Commit-ID mit `git rev-parse HEAD` festhalten. Den gesamten Unterschied zum letzten Release auf unbeabsichtigte Dateien, private Daten und Kartennamen prüfen. `git -c core.whitespace=cr-at-eol diff --check <letzter-Tag> HEAD` muss erfolgreich sein.
- Sicherstellen, dass der geplante Tag lokal und auf dem Remote frei ist. Version, Datum, beide Sprachabschnitte und die tatsächlich enthaltenen Änderungen gemäss «Changelog und Release-Beschreibung» abgleichen. Bereits veröffentlichte Versionen nicht erneut verwenden.

### 2. Dokumentation auf Aktualität prüfen

- Für jede Änderung seit dem letzten Release anhand von Git-Diff und Changelog bestimmen, welche Anleitungen betroffen sind. Auch unveränderte Dokumentationsdateien prüfen. Neue, geänderte und entfernte Funktionen mit dem tatsächlichen Verhalten des Kandidaten abgleichen.
- Beide Sprachfassungen der READMEs im Repository und im Toolkit, die Benutzeranleitungen unter `Lua/ModPlaceableToolkit/docs/user/` (Erste Schritte, Benutzeroberfläche, Arbeitsabläufe und Fehlerbehebung), betroffene technische Dokumentation sowie die Beschreibung in `prefabDesc.xml` prüfen. Installation, Update, Speicherorte, Migration, Standardwerte und bekannte Einschränkungen berücksichtigen.
- Geänderte Bedienabläufe bei der GE-Prüfung nach Anleitung durchspielen. Menütexte, Schaltflächen und Screenshots mit der aktuellen Oberfläche vergleichen. Betroffene Links, Sprungmarken, Bilder und Beispieldateien auf Erreichbarkeit und korrekte Ziele prüfen.
- Fehlende oder veraltete Angaben vor der Freigabe korrigieren, vorhandene Sprachfassungen synchron halten und den korrigierten Kandidaten erneut prüfen. Im Prüfprotokoll je Änderung die geprüften Dokumente, Korrekturen oder den Grund für fehlenden Anpassungsbedarf festhalten. Offene Dokumentationsmängel blockieren das Release.

### 3. Lokale Paketprüfung

Ab Repository-Stamm in einer eigenen Windows-PowerShell-5.1-Sitzung ausführen. `$releaseTag` auf den geplanten Tag setzen. `$testRoot` ist ein neuer, leerer, absoluter Testordner ausserhalb von Repository und OneDrive, vorzugsweise unter `D:\Workspace\Temp`. Den Pfad vor dem Anlegen prüfen. Bei Fehler oder Exitcode ungleich null abbrechen.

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

### 4. Laufzeit und Bedienung im GIANTS Editor

- Die Vorgaben für Testkarte und Testsitzungen oben einhalten. Mit `../MPT_TestMap/New-MPTTestMap.ps1 -Scenario Standard` beginnen. Editor frisch starten. Pfad des geladenen Toolkits, aktive Karten-XML und Beginn des Logabschnitts prüfen. Testprofile, Modordner, Backups und temporäre Dateien isolieren. Bei Bedarf nur in einer Testkopie die Pfade umleiten. Persönliche Einstellungen vor und nach dem Lauf auf Unverändertheit prüfen.
- **Pflichtprüfung des Menüstarts vor der Testsuite.** In einem frischen GE mit isoliertem Profil das Toolkit zuerst über **Scripts → ModPlaceableToolkit** starten. Vorher weder das Toolkit noch seine Module per Konsole, `source()` oder Testskript laden. Nur der Menüstart prüft den lokalen Skript-Namensraum unter realen Startbedingungen. Prüfen, dass das Fenster sichtbar und bedienbar ist, die richtige Karte angezeigt wird, die Vorschauen vollständig laden und keine Lua- oder Modulfehler im neuen Logabschnitt auftreten. Schliessen und erneut über das Menü starten. Beide Starts separat protokollieren. Ein fehlgeschlagener oder ausgelassener Menüstart blockiert das Release auch bei grüner Testsuite.
- Für die Testsuite eine weitere frische GE-Sitzung verwenden. Den Toolkit-Code des Kandidaten ohne offene Vorschauen laden und `Lua/Testing/Test.lua` desselben Commits vollständig im GE ausführen. Im aktuellen Logabschnitt Start und Abschluss `[MPT TEST] Finished` prüfen. Mindestens ein bestandener Test, **0 fehlgeschlagen, 0 übersprungen**. Testanzahl mit dem letzten Lauf vergleichen und Abweichungen erklären. Fehlender Abschluss, Absturz, ungeklärte Lua-Fehler oder neue ungeklärte Warnungen blockieren das Release. Erwartete Meldungen aus Negativtests dem konkreten Test zuordnen.
- Das entpackte Paket separat im GE öffnen. Fenster schliessen und erneut öffnen, Karte und Quellenfilter prüfen. Ein Objekt bewegen und Metadaten ändern, einmal einzeln und einmal gesammelt speichern. Backup, XML-Werte und unveränderte Nachbareinträge kontrollieren. Neu laden, Vorschauen leeren und prüfen, dass echte Kartenobjekte erhalten bleiben.
- Einen Zaunpunkt verschieben, ein Tor einsetzen und speichern. Auswahl, Anschlüsse und Geometrie nach dem Neuladen kontrollieren. XML-Wechsel mit offenen Änderungen abbrechen und prüfen, dass Pfad und Änderungen erhalten bleiben.
- Eine Mod-ZIP ausserhalb des konfigurierten Testordners wählen. Kopie und Quelle bytegenau vergleichen, Vorschau ohne Entpacken prüfen und einen Ersetzungskonflikt abbrechen. Testprofil erneut laden und den benutzerdefinierten Modordner prüfen.
- Für geänderte Funktionen weitere Grenzfälle aus der [manuellen Prüfliste](Lua/ModPlaceableToolkit/docs/techSpec/ManualTestChecklist.md) auswählen. Zum Beispiel `ExternalChange` für Schreibkonflikte, `DuplicateId` oder `InvalidGroups` für mehrdeutige Ziele, `LongFence` oder `Performance` für Laufzeiten und `ModDependency` für Abhängigkeiten. Bei Änderungen an gespeicherten Spieldaten das Ergebnis zusätzlich im isolierten FS25-Testprofil laden und das Spiellog prüfen.

### 5. Freigabe und Nachkontrolle

- Protokolliere Commit, Tag, GE-Version, Dokumentationsabgleich, Testsummen, bediente Szenarien, Logbefunde, Paketprüfsumme und offene Punkte. Automatisierte, tatsächlich bediente und nicht ausgeführte Tests getrennt ausweisen. Testinstanzen schliessen und eigene Testdaten aufräumen.
- Bei fehlenden Pflichtprüfungen, offenen Dokumentationsmängeln, Fehlern, Datenverlust oder offenen hohen bzw. mittleren Befunden keinen Tag und keinen Entwurf erstellen. Ursache beheben und den Ablauf für den korrigierten Kandidaten wiederholen. Vor dem Tag erneut sauberen Arbeitsbaum und Übereinstimmung von geprüftem Commit, HEAD und Remote-Ziel prüfen.
- Erst im Rahmen eines Release-Auftrags den geprüften Commit taggen. Remote-Tag, erfolgreichen Workflow-Lauf, zweisprachigen Entwurf, ZIP und zugehörige SHA-256-Datei vor Veröffentlichung prüfen. Die Prüfsumme am heruntergeladenen Release-ZIP verifizieren. Bei abweichenden ZIP-Zeitstempeln die entpackten Dateien mit dem getesteten Paket vergleichen. Ein manueller Workflow-Lauf baut nur das Artefakt und ersetzt die GE-Abnahme nicht.

## Abschlussbericht

Am Ende eines abgeschlossenen Runs diese Struktur verwenden:

```markdown
## Abschluss

### Ergebnis

Kurze Zusammenfassung des erreichten Zustands.

### Geänderte Dateien

- `<Pfad>` – kurze Beschreibung

### Verifikation

- Prüfungen: `<erfolgreich | fehlgeschlagen | nicht ausgeführt>` – Ergebnis oder Grund
- Repository-Status: `<kurze Zusammenfassung>`

### Changelog

- Status: `<aktualisiert | nicht vorhanden | nicht nötig>`
- Datei: `<Pfad oder Keine>`

### Versionskontrolle

- System: `Git`
- Commit: `<nicht durchgeführt | Freigabe erforderlich | nicht angefordert>`

### Manuelle Tests

Schritt für Schritt liste für manuelle Tests, falls nötig um die neuste anpassung zu validieren.

### Offene Punkte

- `<offener Punkt oder Keine>`
```

## Stop-Bedingungen

Stoppen und den aktuellen Stand dokumentieren, wenn:

- eine fachliche Entscheidung fehlt und andernfalls Spielverhalten geraten werden müsste,
- notwendige Mod-, Referenz- oder Spieldateien fehlen,
- Änderungen nur mit nicht verfügbaren GIANTS-Werkzeugen zuverlässig geprüft werden könnten,
- ein Sicherheitsrisiko oder Verdacht auf Secrets besteht,
- unerwartete Repository-Änderungen nicht eindeutig zum Auftrag gehören,
- der Auftrag vollständig umgesetzt ist.
