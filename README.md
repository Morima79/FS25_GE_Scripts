# FS25 GE Scripts

[Deutsch](README.de.md)

Tools for building and maintaining Farming Simulator 25 maps in GIANTS Editor.

## ModPlaceableToolkit for GIANTS Editor 10

**[Download ModPlaceableToolkit – latest release (ZIP)](https://github.com/Morima79/FS25_GE_Scripts/releases/latest/download/FS25_GEScript_ModPlaceableToolkit_prefab.zip)**

Use [ModPlaceableToolkit](Lua/ModPlaceableToolkit/README.md) to edit placeables and fences directly on your map.

- **Position placeables** – Load temporary previews from the base game, your map, ZIP mods or extracted mods and align them in the editor.
- **Import from a savegame** – Bring supported placeables into your map with the configurations you chose in the game.
- **Embed objects in the map** – Add base-game or map placeables to the map I3D as preplaced objects.
- **Edit fences and gates** – Create fence sections, move fence points and insert gates. You can also adjust animal pen fences.
- **Edit XML groups** – Reorder placeables and XML comments within or between sections. Create, edit and delete comments in the same preview.
- **Check and save map data** – Validate unique IDs and mod dependencies. When saving `placeables.xml`, the toolkit checks for conflicts, creates a backup and verifies the result.

[Installation](Lua/ModPlaceableToolkit/README.md#installation) · [Getting started (German)](Lua/ModPlaceableToolkit/docs/user/GettingStarted.md) · [Workflows (German)](Lua/ModPlaceableToolkit/docs/user/Workflows.md)

![ModPlaceableToolkit in GIANTS Editor with the preview of a newly added silo selected on the map](Lua/ModPlaceableToolkit/docs/user/images/12AddedModPlaceable.jpg)

## More tools and guides

| Area | Tools |
| --- | --- |
| Extract mods and map dependencies, convert textures, and build ZIP packages | [PowerShell tools](PowerShell/README.md) |
| Test FS25 with audio disabled and a separate mods folder | [Silent test profile](PowerShell/docs/HelperSkripts.md#stummes-fs25-testprofil) |
| Keep map projects in version control | [GitHub setup guide](docs/Instructions/FS25_Map_zu_GitHub_hinzufuegen.md) |

## License

The Morima79 Software License 1.0 includes the FS25 supplement ([English](LICENSE), [German](LICENSE.de.md)). You may publish maps and mods created with the tools under the conditions in the supplement. Redistributing the tools themselves generally requires prior permission. [Earlier MIT rights](LICENSE-MIT.txt) and third-party terms remain unaffected.
