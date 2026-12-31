# Add a mod placeable

[Deutsch](../../Workflows/AddModPlaceable.md) · [Getting started](../GettingStarted.md) · [Workflows](../Workflows.md)

## Requirements

Wait for automatic loading to finish. Set **Mods Folder** to the shared parent of your mods. Importing a ZIP requires a writable destination and a filename matching the mod name without its extension. You can also select XML files under `<Mods Folder>/<mod name>/`, including subfolders.

## Add the object

1. Choose **Placeables → Add Mod Placeable**.
2. Select a ZIP anywhere or an XML inside an unpacked mod. For a ZIP with several readable placeables, choose one of the store items listed in `modDesc.xml`. With one item the toolkit skips this list.
3. If the definition has a resolvable `husbandry.fence`, choose **Standard fence**, **Start/end pieces** or **Without fence**. Cancelling or closing stops placement. A ZIP already installed remains in the mods folder.
4. Wait for creation and selection. Check the tree and `ModPlaceableToolkit_Temporary` in the Scenegraph. The XML filename serves as a fallback label.

![Garden well from a mod selected in the tree and in the viewport](../../images/12AddedModPlaceable.jpg)

## ZIP import

After selection the toolkit copies the archive into **Mods Folder** and loads the definition and preview from there. The source remains intact. Cancelling in the item list copies nothing.

- An identical ZIP is reused. If the first copy fails and an unknown file exists at the destination, inspect it before retrying. The toolkit leaves it in place.
- If the source changes during selection, the toolkit stops before replacing the installed mod. Select the file again.
- Replacing a different ZIP requires confirmation and affects every map using this folder. **No** ends the import.
- An unpacked folder of the same name can hide a ZIP. Select its XML or resolve the conflict.
- GE may cache open archives. If the replacement definition cannot be read, the toolkit attempts to restore the previous ZIP. Read the message, restart GE and retry before opening that mod.

## What changes

The toolkit backs up `placeables.xml`, creates an entry with a unique `uniqueId`, updates `modDesc.xml` dependencies if needed and selects the preview. For a barn, it writes the chosen fence in the same XML transaction and loads its embedded preview.

A fence definition creates a fence at the camera/terrain spawn point. The first segment uses the first regular `panel#length` in the fence XML. Its length depends on the model and can differ from `2 m`.

## Position and save

Move and rotate the preview in GE. Choose **Save Selected Changes** or **Save All Changes** for several objects. Check the status bar, console and Git diff.

## Configuration limits

Direct placement uses the XML defaults except for the husbandry fence choice. To keep a configuration chosen in game, place it there and [import the savegame](ImportSavegamePlaceables.md).

## Verify the result

Check the new ID, `filename`, `modName`, position, rotation, required dependency and XML backup in the configured folder.
