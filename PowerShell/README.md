# PowerShell-Skripte

Die PowerShell-Skripte sind nach ihrem Einsatzzweck gegliedert:

- `Commands`: Aufrufskripte für externe Werkzeuge und Abläufe.
- `Helpers`: Hilfsskripte zum Konvertieren, Entpacken und Paketieren.
- `Run`: Skripts, die die Hilfsskripte ausführen um sie zu verwenden.
- `Tests`: Prüfskripte für Repository- und Quellcodekontrollen.

Alle Skripte werden aus dem Repository-Stamm mit ihrem vollständigen relativen
Pfad aufgerufen, zum Beispiel:

```powershell
& '.\PowerShell\Helpers\Expand-FS25MapWithDependencies.ps1' `
  -MapZipFilePath 'D:\FS25\mods\FS25_MyMap.zip' `
  -DependencyFolderPath 'D:\FS25\mods' `
  -OutputFolderPath 'D:\FS25\modsExtracted'
```

Die beiden Pakethelfer `New-FS25ModPackage.ps1` und
`New-ModPlaceableToolkitPrefab.ps1` erstellen ZIP und optionale SHA-256-Datei
zuerst vollständig unter eindeutigen temporären Namen. Ein mit `-Force` zu
ersetzendes Paket wird erst nach erfolgreichem Aufbau und erfolgreicher
Verifikation atomar ausgetauscht. Scheitert das Lesen, Packen oder Prüfen,
bleiben vorhandenes ZIP und vorhandene Prüfsumme unverändert.
