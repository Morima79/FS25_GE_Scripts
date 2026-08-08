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
