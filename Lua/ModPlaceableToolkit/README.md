# ModPlaceableToolkit

[Deutsch](README.de.md)

**[Download ModPlaceableToolkit – latest release (ZIP)](https://github.com/Morima79/FS25_GE_Scripts/releases/latest/download/FS25_GEScript_ModPlaceableToolkit_prefab.zip)**

**Version reset on 31 December 2026.** This release reuses version 1.0.0 and includes the functionality of the previous 1.0.2 release. Use the current release’s SHA-256 file to distinguish the two editions of 1.0.0.

ModPlaceableToolkit extends the GIANTS Placeable Toolkit for Farming Simulator 25. It brings standard placeables, preplaced objects, fences and rice fields into one workspace and saves supported changes to your map's `placeables.xml`.

## Language

At startup the toolkit uses the editor language for controls, dialogs, catalog labels, progress, status messages and errors. German and English are available. Unsupported languages and missing translations fall back to English. Restart the toolkit after changing the editor language. Technical identifiers and XML values remain unchanged. Game and mod names still come from their original sources.

## Features

- Turn on **Comments** next to the object count to see XML comments. Use [**Groups… → Action → Order**](docs/user/en/UserInterface.md#reorder-objects-and-comments) to move placeables and comments within or between sections. [Create, edit or delete comments](docs/user/en/UserInterface.md#edit-comments) in the same preview before saving.
- Enable [**XML groups**](docs/user/en/UserInterface.md#xml-groups) beside Sources to fold marked sections of `placeables.xml` in the tree. The toolkit remembers the setting per map.
- Use **Groups…** beside the source filter or **Advanced → Edit groups** to create, rename, split, resize or dissolve sections. Resize the preview and select the start and end directly from the list of all sources in XML order.
- Load and position base-game, map and mod placeables as temporary previews.
- Add mod placeables and create referenced or imported preplaced objects.
- Import eligible placeables from a savegame.
- Edit placeable metadata and custom images, keep drafts across selections and save them separately or with other changes.
- Edit both overrides in Placeable details, including on fence and rice field roots. “Not set” removes the attribute. “No (false)” saves an explicit false value.
- Edit fence sections and gates, snap points to valid panel lengths when dragging or inserting gates, check husbandry anchors and align point heights to the terrain on save.
- Check gate clearance and optionally level terrain under gates or objects with defined leveling areas.
- Copy model coordinates for a fence point or both gate ends from the Fence tab. In short windows, switch between Editing and Coordinates.
- Validate map data, unique IDs and mod dependencies.
- Save XML changes with backups, conflict checks and verification.

## Installation

1. Install Farming Simulator 25 and GIANTS Editor 10. The toolkit was tested in GIANTS Editor 10.0.14.
2. Extract the release ZIP into a `ModPlaceableToolkit` folder inside the editor's scripts directory. Keep `ModPlaceableToolkit.lua` alongside the `MPTModules` and `l10n` directories.
3. Restart GIANTS Editor, open your map and launch **Mod Placeable Toolkit** from the Scripts menu.
4. Choose the parent folder of your mod ZIPs or unpacked mods. The detected FS25 mods folder is the default. Use **Add Mod Placeable** to select a ZIP anywhere or an XML inside an unpacked mod. The toolkit copies external ZIPs into the selected folder before loading the preview. Keep your map under version control or make a backup before editing.

Before saving a map for distribution, use **Clear All Previews** and then **Validate Data**.

## Settings

All editor versions for the same Windows user share `%LOCALAPPDATA%\ModPlaceableToolkit\modPlaceableToolkit.xml`. On first launch, if the shared file is missing, the toolkit copies the settings from the current editor version and leaves the original intact. Start the updated toolkit once before upgrading GE. If you have already upgraded and only the previous editor folder contains your profiles, copy its `modPlaceableToolkit.xml` into the shared folder before first launch.

## Documentation

Both guides use English screenshots. Each page links to the corresponding German chapter.

- [Getting started](docs/user/en/GettingStarted.md)
- [User interface](docs/user/en/UserInterface.md)
- [Workflows](docs/user/en/Workflows.md)
- [Troubleshooting](docs/user/en/Troubleshooting.md)
- [Changelog](CHANGELOG.md)

## License

The Morima79 Software License 1.0 includes the FS25 supplement ([English](../../LICENSE), [German](../../LICENSE.de.md)). You may publish maps and mods created with the tools under the conditions in the supplement. Redistributing the tools themselves generally requires prior permission. Third-party terms remain unaffected. The prefab ZIP includes both language versions.
