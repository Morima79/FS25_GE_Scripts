# T99 – Benutzerkommentare bearbeiten

**28.12.2026 · In GE 10.0.14 und FS25 1.26.0.0 abgenommen.** Voraussetzung ist das [gemeinsame Modell aus T98](PlaceableReordering.de.md#kommentar-knoten). T99 ergänzt die Änderungsvorschau im Gruppendialog um drei Aktionen für freie Kommentare direkt unter `<placeables>`. Die Gruppenmarken bleiben dem Gruppeneditor aus T97 vorbehalten.

## Bedienung

| Aktion | Verhalten im Entwurf |
|---|---|
| Neuer Kommentar | Vor oder nach der markierten Zeile im selben Abschnitt einfügen. Ohne Zeile einen Abschnitt wählen und an dessen Ende einfügen. Das funktioniert auch bei leeren Abschnitten und einer leeren Liste. |
| Bearbeiten | Den vollständigen Kommentartext ohne XML-Begrenzer öffnen. Die Kurzfassung aus dem Baum niemals als Ausgangstext verwenden. |
| Löschen | Nur den gewählten Kommentar mit Abschnitt und Text zur Bestätigung anzeigen. Nach Zustimmung die Löschung in der Vorschau kennzeichnen. |

Die Auswahl im Baum bestimmt die Startzeile im Dialog. Die Vorschau zeigt Abschnitt, Position und alten sowie neuen Text. Eine gelöschte Zeile bleibt bis zum Übernehmen als Änderung erkennbar und kann wiederhergestellt werden. Sie zählt nicht als Ziel für weitere Verschiebungen. Neu angelegte Kommentare lassen sich sofort verschieben. Zurücksetzen und Abbrechen verwerfen den Entwurf. «In Vorschau übernehmen» aktualisiert den Entwurf. Erst «Speichern» schreibt die gesamte Änderung mit einem Backup. Alle Texte und Fehlermeldungen auf Deutsch und Englisch bereitstellen.

## Validierung und Speicherung

1. Für neuen oder geänderten Text leere Eingaben, ausschliesslich Leerraum, `--`, ein abschliessendes `-` und unzulässige XML-Zeichen ablehnen. Die Markenerkennung aus T98 auch für Eingaben mit führendem Leerraum verwenden. Reservierte `g:`-Kommentare mit Hinweis auf die Gruppenbearbeitung zurückweisen. Keine automatische Textkorrektur.
2. In GE prüfen, wie mehrzeiliger Text, Umlaute, Leerraum, `&` und `<` nach dem Speichern erneut eingelesen werden. Bei nicht verlustfrei darstellbarem Text die Übernahme mit Begründung sperren und den Entwurf erhalten. Unveränderte Kommentare unabhängig von der Eingabeprüfung bytegleich bewahren.
3. Dieselben Schlüssel, Einfügepositionen und XML-Grenzen wie in T98 verwenden. Neue Zeilen erhalten einen eigenen Schlüssel für die Dauer des Entwurfs. Nur der gezielt bearbeitete Kommentar darf seinen Inhalt ändern. Die Prüfung gegen den Entwurf unterscheidet Einfügen, Textänderung, Verschieben und Löschen. Gleiche Texte sind kein Identitätsnachweis.
4. Die gemeinsame Transaktion aus T98 für Vorschau, Dateivergleich, Backup, Prüfung und Rücksicherung nutzen. Bei reiner Kommentarbearbeitung müssen alle Placeables, Gruppenmarken und sonstigen XML-Inhalte unverändert bleiben. Bei kombinierten Entwürfen zusätzlich die in T98 geplante Reihenfolge prüfen. Keine Änderung und kein Backup, wenn der Entwurf wieder der Ausgangsdatei entspricht.
5. Nach Übernahme die betroffene Zeile wieder auswählen. Nach dem Löschen die nächste verfügbare Zeile im Abschnitt markieren oder die Auswahl aufheben. Filter, Sichtbarkeit und Aufklappzustand erhalten.

## Umsetzung

Die [Bedienung](../user/UserInterface.md#kommentare-bearbeiten) ist Teil der Aktion «Reihenfolge». `MPTGroupEditor` verwendet für die Texteingabe und die schreibgeschützte Löschbestätigung dasselbe Fenster. Beide zeigen den Abschnitt und den vollständigen Text.

`MPTPlaceableGroups` erkennt Gruppenmarken für das Lesen und die Eingabe mit derselben Funktion. Die Eingabeprüfung akzeptiert gültige UTF-8-Zeichen gemäss XML 1.0. GE liest Zeilenumbrüche innerhalb von Kommentaren als LF ein. Wagenrückläufe in neuen Eingaben werden deshalb abgewiesen. Für bestehende Dateien gilt weiterhin der bytegenaue Vergleich vor der Bearbeitung.

`MPTPlaceableOrder` vergibt für neue Kommentare temporäre Schlüssel. Vorgemerkte Löschungen bleiben in der Vorschau und werden bei der Berechnung der Zielpositionen übersprungen. Die Zuordnung nach dem Speichern erfolgt über die neue XML-Folge. Ändert sich die Anzahl der Zeilen, prüft das Modell vor dem Einfügen oder Entfernen, ob es den ursprünglichen Inhalt des Wurzelelements exakt reproduzieren kann. Unbekannte direkte Kindknoten blockieren in diesem Fall die Änderung. Die gemeinsame Transaktion vergleicht die neu gelesenen Texte, die vollständigen Objektblöcke und die gesamte Datei mit dem Entwurf.

Die [Abnahme](ManualTestChecklist.md#t99--benutzerkommentare-bearbeiten) umfasst beide Sprachen, kombinierte Änderungen mit T98, Fehlerfälle und die Testkarriere.
