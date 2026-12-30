# PowerShell-Skripte

Die PowerShell-Skripte sind nach ihrem Einsatzzweck gegliedert:

- `Commands`: Aufrufskripte für externe Werkzeuge und Abläufe.
- `Helpers`: Hilfsskripte zum Konvertieren, Entpacken und Paketieren.
- `Run`: Aufrufskripte für lokale Abläufe. `StartExtractMaps.ps1` übernimmt die drei Parameter des folgenden Beispiels.
- `Tests`: Prüfskripte für Repository- und Quellcodekontrollen.

Parameter, Aufrufbeispiele und Prüfverhalten der einzelnen Werkzeuge stehen in der [PowerShell-Helferdokumentation](docs/HelperSkripts.md). Die Aufrufe dort gehen vom Repository-Stamm aus.

Die vier Archivhelfer laden das benachbarte Modul
[FS25Archive.psm1](Helpers/FS25Archive.psm1) selbst. Das Modul bündelt das Lesen
von Archiv-XML, die Pfadprüfung beim Entpacken, das Schreiben von ZIPs und
Prüfsummen sowie den atomaren Dateiaustausch.

Der Pakethelfer für das ModPlaceableToolkit übernimmt die Morima79 Softwarelizenz 1.0 samt FS25-Ergänzung auf Englisch und Deutsch sowie den [früheren Lizenztext](../docs/Notices/PreviousTerms.txt) unter `docs/Notices/` in das ZIP. Der GitHub-Workflow erzeugt ein gemeinsames ZIP mit SHA-256-Prüfsumme für GitHub und ModHub. Die `prefabDesc.xml` verwendet `X.Y.Z.0`. Ein Push des zugehörigen Tags `vX.Y.Z` erzeugt den GitHub-Release-Entwurf mit ZIP und Prüfsumme. Ein manueller Lauf stellt dieselben Dateien als Workflow-Artefakt bereit. Für ModHub das bereits gebaute ZIP herunterladen und unverändert hochladen.
