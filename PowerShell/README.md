# PowerShell-Skripte

Die PowerShell-Skripte sind nach ihrem Einsatzzweck gegliedert:

- `Commands`: Aufrufskripte für externe Werkzeuge und Abläufe.
- `Helpers`: Hilfsskripte zum Konvertieren, Entpacken und Paketieren.
- `Run`: Aufrufskripte für lokale Abläufe. `StartExtractMaps.ps1` übernimmt die drei Parameter des folgenden Beispiels.
- `Tests`: Prüfskripte für Repository- und Quellcodekontrollen.

Alle Skripte werden aus dem Repository-Stamm mit ihrem vollständigen relativen
Pfad aufgerufen, zum Beispiel:

```powershell
& '.\PowerShell\Helpers\Expand-FS25MapWithDependencies.ps1' `
  -MapZipFilePath 'D:\FS25\mods\FS25_MyMap.zip' `
  -DependencyFolderPath 'D:\FS25\mods' `
  -OutputFolderPath 'D:\FS25\modsExtracted'
```

Die vier Archivhelfer laden das benachbarte Modul
[FS25Archive.psm1](Helpers/FS25Archive.psm1) selbst. Das Modul bündelt das Lesen
von Archiv-XML, die Pfadprüfung beim Entpacken, das Schreiben von ZIPs und
Prüfsummen sowie den atomaren Dateiaustausch.

Die beiden Pakethelfer `New-FS25ModPackage.ps1` und
`New-ModPlaceableToolkitPrefab.ps1` erstellen ZIP und optionale SHA-256-Datei
zuerst vollständig unter eindeutigen temporären Namen. Ein mit `-Force` zu
ersetzendes Paket wird erst nach erfolgreichem Aufbau und erfolgreicher
Verifikation atomar ausgetauscht. Scheitert das Lesen, Packen oder Prüfen,
bleiben vorhandenes ZIP und vorhandene Prüfsumme unverändert.

Der Pakethelfer für das ModPlaceableToolkit übernimmt die MIT-Lizenz aus dem Repository in das ZIP. Der GitHub-Workflow erzeugt ein gemeinsames ZIP mit SHA-256-Prüfsumme für GitHub und ModHub. Die `prefabDesc.xml` verwendet `X.Y.Z.0`. Ein Push des zugehörigen Tags `vX.Y.Z` erzeugt den GitHub-Release-Entwurf mit ZIP und Prüfsumme. Ein manueller Lauf stellt dieselben Dateien als Workflow-Artefakt bereit. Für ModHub das bereits gebaute ZIP herunterladen und unverändert hochladen.
