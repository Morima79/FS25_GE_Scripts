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
- Vorhandene Sprachfassungen und Verweise gemeinsam pflegen. Markdown auf Deutsch in Schweizer Schreibweise verfassen, sofern die vorhandene Sprachfassung nichts anderes vorgibt.
- Commit, Push, Tag und Veröffentlichung nur im beauftragten Umfang ausführen.
  «Committen und pushen» umfasst beides; reine Implementierungsaufträge nicht.
  Eine beauftragte Veröffentlichung umfasst die dafür nötigen Release-Schritte.
- Vor einem Commit den vollständigen betroffenen Diff prüfen, nur passende Dateien
  stagen und `git diff --cached --check` ausführen. Keine privaten Dateien mitstagen.
  Kodierung und Zeilenenden der geänderten Textdateien prüfen und CRLF bevorzugen, sofern keine andere
  Repository-Regel gilt.
- Push und Tag-Push getrennt nachprüfen. Remote-Commit bzw. Remote-Tag muss auf den
  beabsichtigten Stand zeigen. Bestehende veröffentlichte Historie nicht wegen
  einer abweichenden Commit-Sprache umschreiben.
- Arbeitsbereiche verwenden Git-Repositories, typischerweise mit GitHub als Remote-Plattform.
- Vor Änderungen den Repository-Status mit `git status --short` prüfen.
- Für Umbenennungen oder Verschiebungen getrackter Dateien `git mv` verwenden.
- Getrackte Dateien nicht unnötig löschen und neu anlegen, wenn eine direkte Änderung oder ein Rename möglich ist.
- Keine zusätzlichen Sicherungskopien wie `.bak`, `.old` oder `.copy` erstellen.
- Nach Änderungen erneut `git status --short` prüfen und nur erwartete Änderungen akzeptieren.
- Pull Requests und Branch-Löschungen nur mit ausdrücklicher Freigabe ausführen.
- Secrets, Tokens, persönliche Pfade, lokale Einstellungen, Logs, Cache-Dateien und generierte temporäre Artefakte nicht committen.
- Vor einem vorgeschlagenen Commit prüfen, ob `.gitignore` und Repository-Status plausibel sind.

## Arbeitsweise und Markdown

- Sicherheits-, Versionskontroll- und Repository-Schutzregeln beachten. Bei fachlich unklaren oder nicht belegbaren Änderungen nicht spekulieren. Offene Punkte klar benennen oder in Markdown mit `<!-- TODO: ... -->` markieren.
- Bei Dokumentationsarbeiten die Markdown-Regeln unter `docs/Markdown-Regeln.md` im Repository lesen und anwenden. Bestehende projektspezifische Vorgaben für Dateinamen, Screenshots, generierte Dateien und Veröffentlichung beachten. Für SKILL.md gilt das Codex-Frontmatter.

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

<!-- BEGIN MANAGED: fs25 -->

## Auftrag und Arbeitsbereich

- Aktuelle konkrete Benutzeranweisungen haben im Rahmen übergeordneter Vorgaben Vorrang vor Projektkonventionen. Frühere Freigaben gelten nur für den damaligen Auftrag. Bei unklaren folgenreichen Entscheidungen zuerst klären und unabhängige Arbeiten fortsetzen.
- Den Benutzer mit Du ansprechen. Vor Änderungen pro Repository `git status --short`, betroffene READMEs, Dokumentation und vergleichbare Implementierungen prüfen. Fremde Änderungen erhalten. Bei Konflikten die betroffene Arbeit anhalten.
- Beobachtbares Verhalten, Spielkompatibilität, Dateiformate und Struktur schützen. Alte oder unnötig komplizierte Implementierungen müssen nicht erhalten bleiben, wenn das geforderte Verhalten bestehen bleibt.
- Keine VB.NET-spezifischen Regeln oder Annahmen verwenden.
- Keine Inhalte, APIs, XML-Attribute, Spielmechaniken oder GIANTS-Konventionen erfinden.
- Temporäre Daten und Testausgaben in einem eigenen geprüften lokalen Ordner ausserhalb von Repository und OneDrive halten. Persönliche Profile, Spielstände und Vorlagen schützen. Nur eigene Testdaten aufräumen.
- Lizenz und Urheberhinweise erhalten. Herkunft und Nutzungsrechte fremder Inhalte prüfen. Lizenzänderungen nur auf ausdrücklichen Auftrag. Keine privaten Testdaten oder fremden Assets in öffentliche Skills oder Pakete übernehmen.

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

Vor Änderungen zuerst vorhandene Repository-Regeln, README-Dateien, Dokumentation und vergleichbare Mod-Komponenten prüfen.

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

## Skills

- Passende Skills anhand ihrer Beschreibung auswählen. Bei fehlender automatischer Erkennung die jeweilige SKILL.md direkt lesen. Skripte und relative Befehle im angegebenen Quell-Repository prüfen. Skills erteilen keine Freigabe für Installation, Commit oder Veröffentlichung.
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

- Auch neue Dateien und den vollständigen Diff prüfen. Windows-Pfade auf beiden Seiten auflösen und unabhängig von Gross-/Kleinschreibung vergleichen.
- Statische Befunde, tatsächlich bediente Tests und offene Realtests getrennt ausweisen. Widersprechende Nutzerbefunde offen halten.

## Verbindliche Vorgabe für alle FS25-Spieltests

- Für jeden Spieltest mit `PowerShell/Helpers/New-FS25TestProfile.ps1 -Path` aus FS25_GE_Scripts eine frische, isolierte Kopie der stummen Vorlage `Resources/FS25TestProfile` in einem eigenen temporären Ordner ausserhalb des Repositorys und von OneDrive erstellen.
- FS25 ausschliesslich mit `-profile "<absoluter Pfad zur Profilkopie>"` starten. Nur die benötigten Testkarten und Mods in den Modordner der Kopie legen. Das persönliche Spielprofil, seine Spielstände und die Vorlage unverändert lassen.
- Die Audioausgabe während des gesamten Tests deaktiviert lassen. Alle Lautstärken einschliesslich Menümusik und Hintergrundlautstärke müssen auf null bleiben. Radio und Streams bleiben ausgeschaltet.
- Nach dem Start in der `log.txt` der Kopie den Modordner und die stumme Audioausgabe gemäss `PowerShell/docs/HelperSkripts.md` (Abschnitt «Stummes FS25-Testprofil») aus FS25_GE_Scripts kontrollieren.

## Testsitzungen beenden

- Nach jedem Test die dafür gestarteten Instanzen von GIANTS Editor und Farming Simulator 25 regulär schliessen und prüfen, dass sie beendet sind. Vor einem anschliessenden Spieltest den GE schliessen. Bereits laufende Sitzungen des Benutzers unberührt lassen.

## Freigabe

- Vorhandenes Changelog für fachliche Änderungen unter `[Unreleased]` pflegen. Keines nur für interne Notizen anlegen. Bei Releases vom letzten veröffentlichten Stand ausgehen, Tags separat prüfen und Versionen lückenlos vergeben. Fehlgeschlagene Kandidaten unter derselben Nummer korrigieren. Gepushte Kandidaten-Tags nur mit ausdrücklicher Freigabe ändern. Veröffentlichte Versionen nie überschreiben.
- Bei fehlenden Pflichtprüfungen, unsicherer Datenlage oder ungeklärten Risiken den betroffenen Schritt stoppen und den Befund dokumentieren. Keine Freigabe ohne die erforderlichen Nachweise.

## Stop-Bedingungen

Den betroffenen Schritt stoppen und den aktuellen Stand dokumentieren, wenn eine der folgenden Bedingungen zutrifft. Unabhängige Arbeiten im beauftragten Umfang fortsetzen.

- Eine fachliche Entscheidung fehlt und das Spielverhalten müsste erraten werden.
- Notwendige Mod-, Referenz- oder Spieldateien fehlen.
- Die zuverlässige Prüfung erfordert nicht verfügbare GIANTS-Werkzeuge.
- Es besteht ein Sicherheitsrisiko oder der Verdacht auf Secrets.
- Unerwartete Repository-Änderungen lassen sich dem Auftrag nicht eindeutig zuordnen.
- Der Auftrag ist vollständig umgesetzt.

<!-- END MANAGED: fs25 -->

## FS25_GE_Scripts

- `README.md` ist Englisch und `README.de.md` Deutsch, im Stamm und im Toolkit. Bei Dokumentationsarbeiten die [Markdown-Regeln](docs/Markdown-Regeln.md) anwenden. Skill-Frontmatter folgt dem Codex-Format.
- [Öffentliche Skills](.agents/skills/) nach Aufgabe lesen. Für MPT-Laufzeittests gilt [GE-Validierung](.agents/skills/modplaceabletoolkit-ge-validation/SKILL.md). Für PowerShell-Archive gilt [Archivprüfung](.agents/skills/fs25-powershell-archive-safety/SKILL.md).
- Für Spieltests die [stumme Vorlage](Resources/FS25TestProfile) gemäss [Prüfanleitung](PowerShell/docs/HelperSkripts.md#stummes-fs25-testprofil) verwenden.

## Verbindliche Testkarte für das ModPlaceableToolkit

- Für jeden Testlauf des ModPlaceableToolkits mit Karte immer eine frische Kopie der lokalen Vorlage `../MPT_TestMap/FS25_MPTTestMap` verwenden. Die Pfade gelten ab Repository-Stamm. Die Vorlage selbst nie zum Testen öffnen oder verändern. Keine andere Karte als Testbasis vorbereiten.
- Mit `../MPT_TestMap/New-MPTTestMap.ps1` die isolierte Kopie erstellen. Das Skript gibt den Szenenpfad zurück. Mit `-OpenEditor` oder per Doppelklick auf `../MPT_TestMap/Start.cmd` direkt im GIANTS Editor öffnen. Für Tests ohne vorgegebene Placeables `-Empty` verwenden.
- Zusätzliche Testfälle nur in der Kopie einrichten. Vor Schreibtests prüfen, dass die aktive `placeables.xml` zur Kopie gehört. Für zusammenhängende Speicher- und Neuladetests dieselbe Kopie behalten.
- Für FS25-Spieltests die Kartenkopie in den Modordner des oben vorgeschriebenen isolierten Testprofils übernehmen. Fehlt die Vorlage oder der Helfer, die fehlende Voraussetzung melden.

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

## Verbindliche ModPlaceableToolkit-Abnahme

Vor Tag und Release-Entwurf den [vollständigen Release-Ablauf](.agents/skills/modplaceabletoolkit-release/SKILL.md) lesen und durchführen. Dokumentationsabgleich, Paketprüfung samt SHA-256, zweimaliger Menüstart vor der Testsuite, vollständige Suite in frischem GE ohne Fehler oder übersprungene Fälle und manuelle Bedienung sind Pflicht. Bei Änderungen an gespeicherten Spieldaten zusätzlich im isolierten Spielprofil prüfen. Bei fehlenden Nachweisen, Datenverlust, offenen Dokumentationsmängeln oder mittleren bzw. hohen Befunden keine Freigabe. Ein Tag-Push startet den Workflow. Ein Testauftrag umfasst weder Tag noch Veröffentlichung.
