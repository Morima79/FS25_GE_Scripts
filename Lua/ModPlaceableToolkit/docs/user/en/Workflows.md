# ModPlaceableToolkit workflows

[Deutsch](../Workflows.md) · [Getting started](GettingStarted.md)

Choose a task below. The [interface guide](UserInterface.md) explains individual controls.

## Choose a workflow

| Goal | Instructions |
|---|---|
| Use a ZIP or unpacked mod on the map | [Add a mod placeable](Workflows/AddModPlaceable.md) |
| Create a permanent Scenegraph object from base-game or map files | [Add a preplaced placeable](Workflows/AddPreplacedPlaceable.md) |
| Move existing objects or fences | [Position and save placeables](Workflows/PositionAndSavePlaceables.md) |
| Keep an in-game configuration | [Import from a savegame](Workflows/ImportSavegamePlaceables.md) |
| Transfer an existing object into the map I3D | [Convert a placeable](Workflows/ConvertPlaceable.md) |
| Create or modify regular and husbandry fences | [Edit fences](Workflows/EditFences.md) |
| Check XML, Scenegraph nodes and dependencies | [Validate and repair data](Workflows/ValidateAndRepairData.md) |
| Remove a complete object | [Delete a placeable](Workflows/DeletePlaceable.md) |
| Clear previews and check your map | [Prepare for release](Workflows/PrepareMapRelease.md) |

## Before you edit

Wait for automatic loading to finish and the progress window to close. Check the active `placeables.xml` against your map’s `modDesc.xml` before writing. Keep the project under version control even though the toolkit backs up XML before changes.

**Save Selected Changes** and **Save All Changes** write XML. Save the map I3D in GE to keep changes to permanent nodes, including deletions. Read the status bar and console for results. Confirmation prompts and errors appear in dialogs.

Adding an object directly skips the in-game configuration screen. Import from a savegame if you need choices made in the game.

## Suggested order for a new map

1. Set up the toolkit and check that the previews load.
2. Run **Validate Data** and resolve missing IDs and inconsistencies.
3. Add, import or convert objects.
4. Position objects and fences and save their changes.
5. Save the map in GE.
6. Run the [release checks](Workflows/PrepareMapRelease.md) before testing or publishing.

For unexpected results, see [Troubleshooting](Troubleshooting.md).
