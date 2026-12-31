# Getting started with ModPlaceableToolkit

[Deutsch](../GettingStarted.md) · [Workflows](Workflows.md)

ModPlaceableToolkit extends the GIANTS Placeable Toolkit for Farming Simulator 25. Load your map’s placeables in GIANTS Editor (GE), position them in 3D and save their changes to `placeables.xml`.

## Requirements and installation

You need FS25, GIANTS Editor 10 and an editable map with a valid `modDesc.xml`. The toolkit was tested with GE 10.0.14. Back up your map before editing.

1. Extract the release ZIP into a folder named `ModPlaceableToolkit` in the editor’s scripts directory. If installing from source, copy the entire toolkit folder.
2. Check that `ModPlaceableToolkit.lua`, `MPTModules` and `l10n` are directly inside that folder.
3. Restart GE, open your map I3D and choose **Scripts → Mod Placeable Toolkit**. Depending on your installation the command may be in a submenu.
4. Wait for the preview loading report in the status bar. Check **Map placeables XML** before changing anything.

![Placeables tab with XML groups, comments and a selected farm shed](../images/01ToolkitOverview.jpg)

## Check the paths on first use

| Field | What to check |
|---|---|
| **Map placeables XML** | GE reads the configuration from the open map’s `modDesc.xml`. Use **Browse XML** for a different configuration of this map. Use [Import Savegame](Workflows/ImportSavegamePlaceables.md) for a saved game. |
| **Mods Folder** | Use **Select Mod Folder** to point to the parent of ZIPs and unpacked mods, for example `D:/FS25/Mods/` containing `FS25_MachineBarn.zip` or `FS25_MachineBarn/`. Your choice takes precedence over automatic detection of `Documents/My Games/FarmingSimulator2025/mods/`. Select redirected folders manually if necessary. |
| **Backup folder** | Choose **Backup Folder** to change where backups go. By default the toolkit puts them beside the active XML. |

GE versions share per-map settings in `%LOCALAPPDATA%\ModPlaceableToolkit\modPlaceableToolkit.xml`. If this file is missing, the toolkit copies settings from the current editor folder. Run the updated toolkit once before upgrading GE. Look for previews under `ModPlaceableToolkit_Temporary` in the Scenegraph.

### Open a standalone working copy

Use **Browse XML** and select the file or type a full Windows path such as `D:\Drafts\Farm objects.xml`. If the copy has no `modDesc.xml` of its own, confirm the switch for this session. Saving writes directly to that copy and leaves the open map’s dependencies alone. Closing the toolkit removes the copy’s previews. The next session uses the previous map XML again.

If another `modDesc.xml` owns the file, open its map instead. For a saved game choose **Import Savegame**.

## Position and save your first placeable

1. Select a loaded regular preview in the tree. **Jump to** frames it in the viewport.
2. Move or rotate it using GE’s transform tools. Check the result in 3D.
3. Click **Save Selected Changes**. Check the status bar, the XML entry and the backup.
4. Choose **Clear All Previews** when finished. If prompted, decide whether to save or discard pending changes. Save the map I3D in GE if you changed permanent nodes.

![Selected pump and transform gizmo in the viewport](../images/07PositionPlaceable.jpg)

## Next steps

See the [interface guide](UserInterface.md), [position and save multiple objects](Workflows/PositionAndSavePlaceables.md), [add a mod](Workflows/AddModPlaceable.md), [edit fences](Workflows/EditFences.md) or [troubleshoot a problem](Troubleshooting.md).
