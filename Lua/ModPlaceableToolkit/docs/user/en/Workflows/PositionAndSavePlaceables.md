# Position and save placeables

[Deutsch](../../Workflows/PositionAndSavePlaceables.md) · [Getting started](../GettingStarted.md) · [Workflows](../Workflows.md)

## Choose the right save command

| Object | Where its position and rotation are stored |
|---|---|
| Regular temporary preview | Map `placeables.xml` via the toolkit |
| Regular fence or section | Map `placeables.xml` via the toolkit |
| Permanent preplaced object | Map I3D via **Save** in GE |

## Move one object

1. Select the placeable in the tree or select its associated Scenegraph node.
2. Move or rotate it with the editor tools and check its position in 3D.
3. Choose **Save Selected Changes**.
4. Read the status bar and GE console. The toolkit backs up XML before a change and skips unnecessary rewrites.

![Selected South pump preview with the GE transform gizmo and Save Selected Changes](../../images/07PositionPlaceable.jpg)

## Save several changes together

**Save All Changes** collects detected placeable, metadata and fence point edits in one transaction. Use it before **Reload XML Data**, **Clear All Previews**, closing the toolkit, reviewing a Git diff or starting a test.

## Preplaced objects

Save the map in GE to keep transforms. Their XML position and rotation stay unchanged. You can still synchronise supported metadata through [Placeable details](../UserInterface.md#placeable-details). Choose **Not set** to remove `boughtWithFarmlandOverwrite` or `canBeDeletedOverwrite`. Choosing **No (false)** explicitly writes false.

## Fences

Fence points, gates, sections and regular fence roots refresh automatically when movement stops. Use **Update Fence Preview** to check or recover the geometry. It only refreshes the preview. Choose **Save Selected Changes** or **Save All Changes** to write coordinates.

The toolkit resets scaling and X/Z tilt on fences and gates. Translation and Y rotation remain where the structure permits them.

## Verify the result

Check the reported number of changes, the backup if XML changed and the Git diff. Save the I3D for preplaced objects. Choose **Reload XML Data** to confirm that positions persist.
