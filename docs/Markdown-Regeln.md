# Markdown-Dokumentation

## Arbeitsumfang

- Bei einer ausdrücklich genannten Markdown-Datei standardmässig nur diese Datei bearbeiten.
- Direkt verlinkte lokale Bilder dürfen angepasst oder umbenannt werden, wenn dies verlangt oder sachlich notwendig ist.
- Mehrere Dateien, Dokumentationsordner oder Querverweise nur bearbeiten, wenn der Auftrag diesen Umfang einschliesst.
- Keine fachlichen Inhalte erfinden.

## Sprache und Struktur

- Für deutschsprachige Dokumentation Schweizer Hochdeutsch verwenden.
- Rechtschreibung, Grammatik und Satzstellung korrigieren, ohne die fachliche Aussage zu verändern.
- Genau einen H1-Titel verwenden, sofern der Haupttitel eindeutig bestimmbar ist.
- Weitere Überschriften logisch unterordnen und Ebenensprünge korrigieren.
- Codeblöcke, Inline-Code, technische Namen, Pfade und Dateinamen nur bei eindeutigem Fehler ändern.
- Markdown-Struktur und Tabellen erhalten, sofern keine konkrete Korrektur nötig ist.

## YAML-Frontmatter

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

## Bilder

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

## Tabellen

- Gültige Markdown-Standardsyntax sicherstellen.
- Kopfzeile, Trennzeile und Spaltenanzahl konsistent halten.
- Technische Werte, Parameter, Pfade und Code in Tabellen nicht verändern.
- Bei unklarer Spaltenzuordnung keine Inhalte verschieben, sondern einen TODO-Kommentar setzen.

### Tabellen und Spaltenbreiten (Pandoc-Verhalten)

Pandoc generiert beim Export nach HTML automatisch `<colgroup>`-Elemente mit festen Spaltenbreiten, basierend auf der Markdown-Definition der Tabelle.

#### Steuerung der Spaltenbreiten im Markdown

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

#### Empfehlung

- Nutze visuell angepasste Trenner (mehr `-` für breitere Spalten).
- Lass das automatische `<colgroup>` von Pandoc bestehen.
- In Kombination mit `table-layout: auto` wird so ein sauberes Layout erreicht.

Dieses Verhalten ist PDF- und Word-kompatibel.
