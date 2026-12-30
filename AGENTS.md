# FS25 – Arbeitsregeln

<!-- BEGIN MANAGED: common -->

## Sprache und Git

- Mit dem Benutzer Deutsch in Schweizer Schreibweise kommunizieren (`ss`).
- Code, technische Datei-, Funktions- und Variablennamen, Kommentare, Docstrings,
  Konfigurationsschlüssel und CLI-Parameter auf Englisch verfassen.
- **Commit-Texte sind Englisch**, auch wenn die Aufgabe auf Deutsch gestellt wird.
  Der feste Zusatz am Ende der Betreffzeile lautet **` - Mithilfe von Codex`**. Beispiel:
  `fix: verify the toolkit release archive - Mithilfe von Codex`.
  Ein einzelner abweichender Commit begründet keinen Wechsel der Konvention.
- Öffentliche Dokumentation, vorhandene Sprachfassungen und Verweise gemeinsam pflegen. Bei zweisprachigen Projekten Englisch und Deutsch inhaltlich abgleichen. Markdown auf Deutsch in Schweizer Schreibweise verfassen, sofern die vorhandene Sprachfassung nichts anderes vorgibt.
- Commit und Push nur auf ausdrücklichen Auftrag ausführen. «Committen und pushen» umfasst beides.
  Reine Implementierungsaufträge und die lokale Regelsynchronisierung erteilen dafür keine Freigabe.
  Tag und Veröffentlichung nur im beauftragten Umfang ausführen.
  Eine beauftragte Veröffentlichung umfasst die dafür nötigen Release-Schritte.
- Vor einem Commit den vollständigen betroffenen Diff prüfen, nur passende Dateien
  stagen und `git diff --cached --check` ausführen. Keine privaten Dateien mitstagen.
  Kodierung und Zeilenenden der geänderten Textdateien prüfen und CRLF bevorzugen, sofern keine andere
  Repository-Regel gilt.
- Push und Tag-Push getrennt nachprüfen. Remote-Commit bzw. Remote-Tag muss auf den
  beabsichtigten Stand zeigen. Bestehende veröffentlichte Historie nicht wegen
  einer abweichenden Commit-Sprache umschreiben.
- Arbeitsbereiche verwenden Git-Repositories, typischerweise mit GitHub als Remote-Plattform.
- Vor Änderungen je Repository `git status --short`, vorhandene Regeln, betroffene READMEs, Anleitungen und vergleichbare Implementierungen prüfen. Fremde Änderungen erhalten.
- Für Umbenennungen oder Verschiebungen getrackter Dateien `git mv` verwenden.
- Getrackte Dateien nicht unnötig löschen und neu anlegen, wenn eine direkte Änderung oder ein Rename möglich ist.
- Keine zusätzlichen Arbeitskopien wie `.bak`, `.old` oder `.copy` im Repository erstellen. Vorgeschriebene Sicherungen für Wiederherstellung, atomaren Austausch und Rollback ausserhalb des Repositorys anlegen und bis zur erfolgreichen Prüfung erhalten.
- Nach Änderungen erneut `git status --short` prüfen und nur erwartete Änderungen akzeptieren.
- Standardmässig direkt auf `main` arbeiten. Arbeitsbranches und Merges nur auf ausdrücklichen Wunsch. Bestehenden Branch-Schutz respektieren.
- Pull Requests und Branch-Löschungen nur mit ausdrücklicher Freigabe ausführen.
- Vor dem Commit die für die Änderung relevanten lokalen Prüfungen ausführen und Fehler beheben. GitHub-Läufe nur bei Bedarf, auf Auftrag oder gemäss den fachlichen Release-Vorgaben verfolgen.
- Secrets, Tokens, persönliche Pfade, lokale Einstellungen, Logs, Cache-Dateien und generierte temporäre Artefakte nicht committen.
- Vor einem vorgeschlagenen Commit prüfen, ob `.gitignore` und Repository-Status plausibel sind.

## Arbeitsweise und Markdown

- Aktuelle konkrete Benutzeranweisungen haben im Rahmen übergeordneter Vorgaben Vorrang vor Projektkonventionen. Frühere Freigaben gelten nur für den damaligen Auftrag. Sicherheits-, Versionskontroll- und Repository-Schutzregeln sowie Datenintegrität wahren. Bei Konflikten oder unklaren folgenreichen Entscheidungen den betroffenen Schritt anhalten und zuerst klären. Unabhängige Arbeiten fortsetzen.
- Bei fachlich unklaren oder nicht belegbaren Änderungen nicht spekulieren. Offene Punkte klar benennen oder in Markdown mit `<!-- TODO: ... -->` markieren.
- Bei Dokumentationsarbeiten die Markdown-Regeln unter `docs/Markdown-Regeln.md` im Repository lesen und anwenden. Bestehende projektspezifische Vorgaben für Dateinamen, Screenshots, generierte Dateien und Veröffentlichung beachten. Für SKILL.md gilt das Codex-Frontmatter.

## Skills

- Passende Skills anhand ihrer Beschreibung auswählen. Bei fehlender automatischer Erkennung die jeweilige SKILL.md direkt lesen. Skripte und relative Befehle im angegebenen Quell-Repository prüfen. Skills erteilen keine Freigabe für Installation, Commit oder Veröffentlichung.
- Wiederverwendbare Erkenntnisse anhand des aktuellen Stands verifizieren. Im beauftragten Umfang bestehende Skills und Dokumentation pflegen. Neue Skills bei wiederkehrenden oder fehleranfälligen Abläufen vorschlagen. Vermutungen und einmalige Messergebnisse nicht verallgemeinern.

## Pflege von AGENTS.md und Skills

- Für die zentrale Pflege und Synchronisierung von `AGENTS.md` und Skills den lokalen Skill `morima-codex-maintenance` aus `MorimaTools` verwenden.
- Über das Ziel der Skill-Verknüpfung den Repository-Stamm ermitteln. Dort liegen die Vorlagen unter `Codex/Templates/` und die Skripte `Codex/Update-CodexAgents.ps1` und `Codex/Test-CodexConfiguration.ps1`.
- Bei jeder Regeländerung selbstständig bestimmen, für welche Projekte sie gilt. Bestehende Regeln vollständig und ohne Abschwächung erhalten.
- Gemeinsame Regeln ausschliesslich in der zuständigen zentralen Vorlage pflegen. Anschliessend ohne gesonderten Auftrag alle betroffenen Repositorys lokal synchronisieren und die Änderungen je Repository prüfen.
- Projektspezifische Regeln ausschliesslich im individuellen Bereich der jeweiligen `AGENTS.md` ausserhalb der verwalteten Blöcke bearbeiten.
- Skills an ihrer jeweiligen zentralen Quelle pflegen. Erforderliche Verknüpfungen prüfen und aktualisieren. Für Neuinstallationen die bestehende Freigaberegel beachten.

## Abschlussbericht

Nach abgeschlossenen Arbeitsaufträgen die folgende Struktur mit allen sieben Abschnitten in dieser Reihenfolge verwenden. Auch bei mehreren Repositorys einen gemeinsamen Bericht erstellen und die Ergebnisse je Repository zuordnen. Nicht zutreffende Punkte kurz als solche kennzeichnen. Bei reinen Fragen genügt die direkte Antwort.

```markdown
## Abschluss

### Ergebnis

Kurz zusammenfassen, was erreicht wurde und was noch aussteht.

### Geänderte Dateien

- `<Pfad>` – kurze Beschreibung der Änderung

### Verifikation

- Prüfungen – erfolgreich, fehlgeschlagen oder nicht ausgeführt, jeweils mit Ergebnis oder Grund
- Repository-Status – Arbeitsbaum und gegebenenfalls Abweichungen vom Remote-Stand

### Changelog

- Status – aktualisiert, nicht vorhanden oder nicht nötig
- Datei – `<Pfad>` oder keine

### Versionskontrolle

- System – Git
- Commit – Commit-ID oder Grund für den ausstehenden Commit
- Push – Zielbranch und überprüfter Remote-Stand oder Grund für den ausstehenden Push
- Tag und Release – falls beauftragt, Stand und Nachweis angeben

### Manuelle Tests

Falls nötig, die manuellen Prüfschritte mit dem jeweils erwarteten Ergebnis nummeriert aufführen. Bereits ausgeführte Tests und noch ausstehende Schritte unterscheiden.

### Offene Punkte

- Offener Punkt oder keine
```

<!-- END MANAGED: common -->

<!-- BEGIN MANAGED: privacy -->

## Datenschutz und sichere Arbeitsbereiche

- Temporäre Daten und Testausgaben in einem eigenen geprüften lokalen Ordner ausserhalb von Repository und OneDrive halten. Persönliche Profile, Spielstände und Vorlagen schützen. Nur eigene Testdaten aufräumen.
- Lizenz und Urheberhinweise erhalten. Herkunft und Nutzungsrechte fremder Inhalte prüfen. Lizenzänderungen nur auf ausdrücklichen Auftrag. Keine privaten Testdaten oder fremden Assets in öffentliche Skills oder Pakete übernehmen.
- Öffentliche Texte, Dateinamen, Commit-Texte, Screenshots, Logs und Release-Artefakte vor Weitergabe auf Benutzernamen, lokale Pfade, Zugangsdaten und fremde Inhalte prüfen. Nur freigegebene Daten weitergeben. Anonymisierte oder synthetische Beispiele bevorzugen.
- Freigegebene Projekt- und Skill-Namen dürfen zur Information genannt werden. Öffentliche Anleitungen und Werkzeuge dürfen keine privaten Ressourcen für ihre Nutzung voraussetzen. Die lokale Pflege der gemeinsamen Regeln bleibt davon unberührt. Persönliche Pfade, Zugangsdaten und vertrauliche Inhalte schützen.
- Vor Änderungen an Bestandsdaten die tatsächlichen Ziele, Umleitungen und einen Wiederherstellungsweg prüfen. Nur ausdrücklich beauftragte Installationen durchführen. Bei einem Release-Auftrag zählen die im Projekt ausdrücklich vorgeschriebenen lokalen Aktualisierungen zum Auftrag, sofern der Benutzer sie nicht ausnimmt. Andere Installationen benötigen einen eigenen Auftrag. Vorherigen funktionierenden Stand bis zur erfolgreichen Verifikation wiederherstellbar halten.
- Für Tests frische, abgegrenzte Eingaben verwenden. TEMP und TMP nur für den Prozess setzen. Persönliche Sitzungen und produktive Einstellungen unangetastet lassen.

<!-- END MANAGED: privacy -->

<!-- BEGIN MANAGED: verification -->

## Verifikation

Nach Änderungen die jeweils verfügbaren Prüfungen verwenden:

- `git diff --check`
- `git diff`
- `git status --short`
- vorhandene Repository-Skripte oder Prüfwerkzeuge

Keine erfolgreiche Prüfung behaupten, wenn sie nicht ausgeführt wurde. Fehlende Werkzeuge oder nicht ausführbare Tests klar nennen.

- Auch neue Dateien und den vollständigen Diff prüfen. Für die physische Dateiidentität Windows-Pfade auf beiden Seiten auflösen und unabhängig von Gross-/Kleinschreibung vergleichen. Für Ressourcenverweise, Archivnamen und Formate mit vorgeschriebener Schreibweise zusätzlich jedes Pfadsegment exakt einschliesslich Gross-/Kleinschreibung prüfen.
- Statische Befunde, tatsächlich bediente Tests und offene Realtests getrennt ausweisen. Widersprechende Nutzerbefunde offen halten.
- Erst den betroffenen Stand und die Eingaben ermitteln. Bei Fehlern eine reproduzierbare Ausgangslage, die Korrektur und eine Gegenprobe dokumentieren.
- Statische Prüfungen ersetzen keine erforderlichen Laufzeit-, Bedienungs- oder Integrationstests. Frühere Testergebnisse gelten nur für den damaligen Stand.
- Keine Freigabe ohne die erforderlichen Nachweise.

## Stop-Bedingungen

Den betroffenen Schritt stoppen und den aktuellen Stand dokumentieren, wenn eine der folgenden Bedingungen zutrifft. Unabhängige Arbeiten im beauftragten Umfang fortsetzen.

- Die Datenlage ist unsicher oder Risiken sind ungeklärt.
- Die fachliche Entscheidungsgrundlage fehlt und das Verhalten müsste erraten werden.
- Benötigte Dateien, Werkzeuge oder verlässliche Pflichtprüfungen sind nicht verfügbar.
- Es droht unbeabsichtigter Datenverlust.
- Es besteht ein Sicherheitsrisiko oder der Verdacht auf Secrets.
- Unerwartete Repository-Änderungen lassen sich dem Auftrag nicht eindeutig zuordnen.
- Der Auftrag ist vollständig umgesetzt.

<!-- END MANAGED: verification -->

<!-- BEGIN MANAGED: changelog -->

## Changelog und Release-Beschreibung

- Wenn bereits eine Changelog-Datei vorhanden ist, fachlich relevante Änderungen fortlaufend ergänzen.
- Ein fehlendes Repository-Changelog darf als `CHANGELOG.md` angelegt werden. Zuerst vorhandene Projekt- und Komponenten-Changelogs prüfen. Keine parallele Datei für dieselben Änderungen anlegen. Vor dem ersten öffentlichen oder zweisprachigen Release das erforderliche Changelog anlegen, falls es fehlt.
- Neue Änderungen zunächst im obersten Abschnitt `## [Unreleased]` sammeln.
- Vor dem Tag für öffentliche Releases und zweisprachige Projekte im `CHANGELOG.md` des jeweiligen Projekts einen eindeutigen, nicht
  leeren Versionsabschnitt `## [vX.Y.Z] - YYYY-MM-DD` mit `### English` und
  `### Deutsch` erstellen und committen. Beide Fassungen decken dieselben
  Änderungen ab.
- Die GitHub-Release-Beschreibung aus dem vollständigen Versionsabschnitt des getaggten Commits erzeugen. Beide Sprachfassungen vollständig übernehmen, wenn der Abschnitt zweisprachig ist. Den Abschnitt vor der
  Veröffentlichung im Release-Entwurf prüfen. Bei automatischer Freigabe den erzeugten Text vorab und den Entwurf vor der Freigabe kontrollieren.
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

- Für jedes öffentliche Release sind beide Sprachfassungen verbindlich. Versionsabschnitte nach absteigender Versionsnummer ordnen und reale Kalenderdaten verwenden.
- Neue Einträge aus Anwendersicht schreiben und zusammengehörende Änderungen bündeln. Interne Auftragsnummern und private Informationen weglassen.
- Bereits veröffentlichte Abschnitte unverändert lassen. Für öffentliche Releases neue Einträge bereits unter `[Unreleased]` mit English und Deutsch führen. Nur bei rein internen, einsprachigen Changelogs und zugehörigen internen Release-Texten genügt Deutsch mit englischen Kategorien.
- Vor einem Release Inhalt und Übersetzung fachlich abgleichen. Strukturprüfungen belegen keine inhaltliche Gleichwertigkeit.

<!-- END MANAGED: changelog -->

<!-- BEGIN MANAGED: release -->

## Releases und Versionsnummern

Nur bei einem Release-Auftrag und soweit der jeweilige Projekttyp diese Schritte vorsieht. Ein Test- oder Commit-Auftrag allein umfasst weder Tag noch Veröffentlichung.

1. Bei Releases vom letzten veröffentlichten Stand ausgehen, Tags separat prüfen und Versionen lückenlos vergeben. Fehlgeschlagene oder unveröffentlichte Kandidaten unter derselben Nummer korrigieren. Fehlgeschlagene CI und reine Testkorrekturen verbrauchen keine Versionsnummer. Gepushte Kandidaten-Tags nur mit ausdrücklicher Freigabe ändern. Veröffentlichte Tags und Releases nie überschreiben.
2. Vollständigen Diff zum letzten veröffentlichten Stand, Dokumentation, Screenshots, Lizenzhinweise und Changelog mit den tatsächlichen Änderungen abgleichen. Versionsangaben und Datum prüfen.
3. Kandidaten committen. Vorgeschriebene Tests und CI vor dem Tag abschliessen. Bei Fehlern denselben Kandidaten korrigieren und erneut prüfen.
4. Nur bei sauberem Arbeitsbaum und identischem geprüftem Commit, HEAD und Remote-Ziel taggen. Tag und Remote-Ziel separat kontrollieren.
5. Projektspezifischen Workflow verwenden. Artefakte auf Vollständigkeit, unerwünschte Inhalte, Integrität und SHA-256 prüfen. Release-Text mit dem vollständigen Versionsabschnitt des getaggten Commits vergleichen.
6. Nach der Veröffentlichung Workflow-Ergebnis, sichtbare Beschreibung, Version, Download und Prüfsumme auf GitHub verifizieren. Entwürfe nur im beauftragten Umfang veröffentlichen.

<!-- END MANAGED: release -->

<!-- BEGIN MANAGED: fs25 -->

## Auftrag und Arbeitsbereich

- Den Benutzer mit Du ansprechen.
- Beobachtbares Verhalten, Spielkompatibilität, Dateiformate und Struktur schützen. Alte oder unnötig komplizierte Implementierungen müssen nicht erhalten bleiben, wenn das geforderte Verhalten bestehen bleibt.
- Keine VB.NET-spezifischen Regeln oder Annahmen verwenden.
- Keine Inhalte, APIs, XML-Attribute, Spielmechaniken oder GIANTS-Konventionen erfinden.

## Arbeitsbereich FS25

Der Schwerpunkt liegt auf Modding für Farming Simulator 25. Typische Inhalte sind

- FS25-Mods und Mod-Pakete
- Lua-Skripte
- XML-Konfigurationen
- i3d-Dateien und zugehörige Ressourcen
- Shader-, Material-, Textur- und Store-Daten
- Lokalisierungsdateien
- GIANTS-Editor-bezogene Anpassungen
- Hilfs- und Prüfskripte für Mods

## FS25-Referenzen

### Skripte und Werkzeuge

- Optionaler lokaler Ordner unter `$env:FS25_TOOLS_DIR`.

### GIANTS-API

- Lokale, nicht versionierte GIANTS-API-Referenzen unter `fs25_api/` im Skript-Repository, sofern vorhanden.

Vor einer eigenen Hilfsimplementierung prüfen, ob dort bereits eine passende Referenz oder ein wiederverwendbares Skript vorhanden ist.

## GIANTS Editor

- Vor dem Test die installierte und die tatsächlich gestartete Version prüfen. Referenzversion ist `10.0.14`.
- Das passende Log unter `%LOCALAPPDATA%\GIANTS Editor 64bit <Version>\editor_log.txt` prüfen. Für die Referenzversion ist das `%LOCALAPPDATA%\GIANTS Editor 64bit 10.0.14\editor_log.txt`.
- Bei Editorfehlern oder Ladeproblemen das Log selbst prüfen, sofern der Zugriff möglich ist.
- Die neuesten Logeinträge stehen am Dateiende.
- Logmeldungen nicht isoliert interpretieren, sondern zusammen mit Mod-Pfad, XML-Datei, i3d-Datei und vorausgehenden Fehlern beurteilen.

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

## Kodierung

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

## FS25-Verifikation

Zusätzlich die verfügbaren fachlichen Prüfungen durchführen.

- XML-Validierung oder zumindest XML-Parserprüfung
- Lua-Syntaxprüfung, sofern ein passendes Werkzeug vorhanden ist
- GIANTS Editor und dessen Log bei Editor-, i3d- oder Materialänderungen
- Bei Änderungen am Spielverhalten und bei Laufzeitproblemen das aktuelle Spiellog des isolierten Tests auswerten, auch bei fehlerfreiem Ablauf. Fehlende Spieltests oder Logs als offene Pflichtprüfung melden. Ohne Nachweis keine Spielabnahme.

## Verbindliche Vorgabe für alle FS25-Spieltests

- Für jeden Spieltest mit `PowerShell/Helpers/New-FS25TestProfile.ps1 -Path` aus FS25_GE_Scripts eine frische, isolierte Kopie der stummen Vorlage `Resources/FS25TestProfile` in einem eigenen temporären Ordner ausserhalb des Repositorys und von OneDrive erstellen.
- FS25 ausschliesslich mit `-profile "<absoluter Pfad zur Profilkopie>"` starten. Nur die benötigten Testkarten und Mods in den Modordner der Kopie legen. Das persönliche Spielprofil, seine Spielstände und die Vorlage unverändert lassen.
- Die Audioausgabe während des gesamten Tests deaktiviert lassen. Alle Lautstärken einschliesslich Menümusik und Hintergrundlautstärke müssen auf null bleiben. Radio und Streams bleiben ausgeschaltet.
- Nach dem Start in der `log.txt` der Kopie den Modordner und die stumme Audioausgabe gemäss `PowerShell/docs/HelperSkripts.md` (Abschnitt «Stummes FS25-Testprofil») aus FS25_GE_Scripts kontrollieren.

## Testsitzungen beenden

- Nach jedem Test die dafür gestarteten Instanzen von GIANTS Editor und Farming Simulator 25 regulär schliessen und prüfen, dass sie beendet sind. Vor einem anschliessenden Spieltest den GE schliessen. Bereits laufende Sitzungen des Benutzers unberührt lassen.

## FS25-spezifische Stop-Bedingungen

Zusätzlich den betroffenen Schritt stoppen und den Stand dokumentieren, wenn eine dieser Bedingungen zutrifft.

- Die allgemeinen Stop-Bedingungen gelten insbesondere bei ungeklärtem Spielverhalten, fehlenden Mod-, Referenz- oder Spieldateien und nicht verfügbaren GIANTS-Werkzeugen für erforderliche Prüfungen.

<!-- END MANAGED: fs25 -->

## FS25_GE_Scripts

- `README.md` ist Englisch und `README.de.md` Deutsch, im Stamm und im Toolkit.
- [Öffentliche Skills](.agents/skills/) nach Aufgabe lesen. Für MPT-Laufzeittests gilt [GE-Validierung](.agents/skills/modplaceabletoolkit-ge-validation/SKILL.md). Für PowerShell-Archive gilt [Archivprüfung](.agents/skills/fs25-powershell-archive-safety/SKILL.md).
- Lokale Verweise zum Pflichtprofil sind die [stumme Vorlage](Resources/FS25TestProfile) und die [Prüfanleitung](PowerShell/docs/HelperSkripts.md#stummes-fs25-testprofil).

## Verbindliche Testkarte für das ModPlaceableToolkit

- Für jeden Testlauf des ModPlaceableToolkits mit Karte immer eine frische Kopie der lokalen Vorlage `../MPT_TestMap/FS25_MPTTestMap` verwenden. Die Pfade gelten ab Repository-Stamm. Die Vorlage selbst nie zum Testen öffnen oder verändern. Keine andere Karte als Testbasis vorbereiten.
- Mit `../MPT_TestMap/New-MPTTestMap.ps1` die isolierte Kopie erstellen. Das Skript gibt den Szenenpfad zurück. Mit `-OpenEditor` oder per Doppelklick auf `../MPT_TestMap/Start.cmd` direkt im GIANTS Editor öffnen. Für Tests ohne vorgegebene Placeables `-Empty` verwenden.
- Zusätzliche Testfälle nur in der Kopie einrichten. Vor Schreibtests prüfen, dass die aktive `placeables.xml` zur Kopie gehört. Für zusammenhängende Speicher- und Neuladetests dieselbe Kopie behalten.
- Für FS25-Spieltests die Kartenkopie in den Modordner des oben vorgeschriebenen isolierten Testprofils übernehmen. Fehlt die Vorlage oder der Helfer, die fehlende Voraussetzung melden.

## Toolkit-Version und Paket

- Für das ModPlaceableToolkit gilt der zweisprachige Standard in `Lua/ModPlaceableToolkit/CHANGELOG.md` mit manueller Prüfung des GitHub-Entwurfs vor Veröffentlichung.
- Beim ModPlaceableToolkit entspricht der Git-Tag `vX.Y.Z` der Prefab-Version `X.Y.Z.0` in `prefabDesc.xml`. Für ModHub dasselbe ZIP aus dem GitHub-Release oder dessen Workflow-Artefakt verwenden.

## Verbindliche ModPlaceableToolkit-Abnahme

Vor Tag und Release-Entwurf den [vollständigen Release-Ablauf](.agents/skills/modplaceabletoolkit-release/SKILL.md) lesen und durchführen. Dokumentationsabgleich, Paketprüfung samt SHA-256, zweimaliger Menüstart vor der Testsuite, vollständige Suite in frischem GE ohne Fehler oder übersprungene Fälle und manuelle Bedienung sind Pflicht. Bei Änderungen an gespeicherten Spieldaten zusätzlich im isolierten Spielprofil prüfen. Bei fehlenden Nachweisen, Datenverlust, offenen Dokumentationsmängeln oder mittleren bzw. hohen Befunden keine Freigabe. Ein Tag-Push startet den Workflow. Ein Testauftrag umfasst weder Tag noch Veröffentlichung.
